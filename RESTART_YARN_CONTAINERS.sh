#!/bin/bash

# 手动重启YARN容器脚本
# Docker Desktop运行后执行

echo "============================================================"
echo "YARN容器重启工具"
echo "============================================================"
echo

# 检查Docker是否运行
if ! command -v docker &> /dev/null; then
    echo "✗ Docker命令不可用"
    echo "  请启动Docker Desktop并重试"
    exit 1
fi

echo "✓ Docker运行正常"
echo

# 检查当前容器状态
echo "[1/4] 检查当前容器状态..."
echo "----------------------------------------------------"
docker ps -a | grep -E "(CONTAINER|resourcemanager|nodemanager)"
echo

# 如果resourcemanager停止，启动它
if docker ps -a | grep -q resourcemanager; then
    if ! docker ps | grep -q resourcemanager; then
        echo "[2/4] 启动ResourceManager容器..."
        echo "----------------------------------------------------"
        docker start resourcemanager
        echo
    else
        echo "[2/4] ResourceManager已在运行"
        echo
    fi
else
    echo "✗ ResourceManager容器不存在，需要重新创建"
    echo "  请运行: docker compose up -d resourcemanager"
    exit 1
fi

# 如果nodemanager停止，启动它
if docker ps -a | grep -q nodemanager; then
    if ! docker ps | grep -q nodemanager; then
        echo "[3/4] 启动NodeManager容器..."
        echo "----------------------------------------------------"
        docker start nodemanager
        echo
    else
        echo "[3/4] NodeManager已在运行"
        echo
    fi
else
    echo "✗ NodeManager容器不存在，需要重新创建"
    echo "  请运行: docker compose up -d nodemanager"
    exit 1
fi

# 等待容器启动
echo "[4/4] 等待YARN容器就绪..."
echo "----------------------------------------------------"
echo "等待30秒让YARN服务完全启动..."
sleep 30

# 检查容器健康状态
echo
echo "检查容器状态:"
echo "----------------------------------------------------"
docker ps | grep -E "(resourcemanager|nodemanager)"
echo

# 检查YARN Web UI
echo "检查YARN Web UI:"
echo "----------------------------------------------------"
if curl -s http://localhost:8088/cluster > /dev/null 2>&1; then
    echo "✓ YARN Web UI 可访问 (http://localhost:8088)"
else
    echo "✗ YARN Web UI 无法访问"
fi
echo

# 测试Spark连接到YARN
echo "测试Spark连接到YARN:"
echo "----------------------------------------------------"
TEST_OUTPUT=$(docker exec spark-sql-ui sh -c
  'export PYTHONPATH="${SPARK_HOME}/python:${SPARK_HOME}/python/lib/py4j-0.10.9.7-src.zip"
  timeout 15s python3 << EOF
from pyspark.sql import SparkSession
try:
    spark = SparkSession.builder \
        .appName("TestYARNConnection") \
        .master("yarn") \
        .config("spark.driver.memory", "256m") \
        .config("spark.executor.memory", "256m") \
        .getOrCreate()
    print(f"✓ Connected to YARN. Master: {spark.sparkContext.master}")
    spark.stop()
except Exception as e:
    print(f"✗ Failed: {str(e)}")
    import sys
    sys.exit(1)
EOF
' 2>&1)

echo "$TEST_OUTPUT"
echo

echo "============================================================"
echo "YARN容器重启完成"
echo "============================================================"
echo

# 如果测试失败，提供详细建议
if echo "$TEST_OUTPUT" | grep -q "✗ Failed"; then
    echo "❌ YARN连接测试失败"
    echo
    echo "请检查:"
    echo "  1. ResourceManager日志: docker logs resourcemanager --tail 50"
    echo "  2. 网络连接: docker exec spark-sql-ui ping -c 3 resourcemanager"
    echo "  3. 端口: docker exec spark-sql-ui nc -zv resourcemanager 8032"
    echo
    echo "如果问题持续，可能需要:"
    echo "  - 清理YARN状态: docker exec resourcemanager rm -rf /yarn/state/*"
    echo "  - 或完全重启: docker compose restart resourcemanager nodemanager"
else
    echo "✅ YARN连接测试成功！"
    echo "  现在可以尝试创建Spark Session了"
fi

echo
