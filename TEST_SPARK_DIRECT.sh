#!/bin/bash

# 直接测试Spark Session创建
# 在spark-sql-ui容器内执行

echo "============================================================"
echo "Spark Session 直接测试"
echo "时间: $(date)"
echo "============================================================"
echo ""

# 检查Docker是否可用
if ! command -v docker &> /dev/null; then
    echo "✗ Docker命令不可用"
    echo "  请启动Docker Desktop并重试"
    exit 1
fi

# 检查spark-sql-ui容器是否在运行
if ! docker ps | grep -q spark-sql-ui; then
    echo "✗ spark-sql-ui容器未运行"
    echo "  请执行: ./service_manager.sh start"
    exit 1
fi

echo "✓ Docker和spark-sql-ui容器检查通过"
echo ""

# 在容器内执行Python代码
echo "[测试1/3] 测试PySpark导入..."
docker exec -w /app spark-sql-ui sh -c '
  export PYTHONPATH="/usr/local/spark/python:/usr/local/spark/python/lib/py4j-0.10.9.7-src.zip"
  python3 -c "from pyspark.sql import SparkSession; print(\"/usr/local/spark/python\", \"success\")"
' 2>&1

if [ $? -ne 0 ]; then
    echo "✗ PySpark导入失败"
    exit 1
fi

echo ""
echo "[测试2/3] 测试Hadoop配置..."
docker exec spark-sql-ui sh -c '
  echo "HADOOP_CONF_DIR: $HADOOP_CONF_DIR"
  if [ -f "$HADOOP_CONF_DIR/core-site.xml" ]; then
    echo "✓ core-site.xml exists"
    cat $HADOOP_CONF_DIR/core-site.xml | grep -o "namenode:9000"
  else
    echo "✗ core-site.xml not found"
    exit 1
  fi
' 2>&1

echo ""
echo "[测试3/3] 测试SparkSession创建（30秒超时）..."
TEST_OUTPUT=$(mktemp)
timeout 30s docker exec -w /app spark-sql-ui sh -c '
  export PYTHONPATH="/usr/local/spark/python:/usr/local/spark/python/lib/py4j-0.10.9.7-src.zip"
  python3 << "EOFEOF"
import sys
import time
from pyspark.sql import SparkSession

print("="*60)
print("创建SparkSession...")
print("="*60)

try:
    start = time.time()

    spark = SparkSession.builder \
        .appName("Test Direct Session") \
        .master("yarn") \
        .config("spark.driver.memory", "256m") \
        .config("spark.executor.memory", "256m") \
        .config("spark.sql.catalogImplementation", "hive") \
        .config("spark.hadoop.fs.defaultFS", "hdfs://namenode:9000") \
        .config("spark.hadoop.yarn.resourcemanager.address", "resourcemanager:8032") \
        .enableHiveSupport() \
        .getOrCreate()

    end = time.time()

    print(f"\n✓ SparkSession创建成功！耗时: {end-start:.2f}秒")
    print(f"  Master: {spark.sparkContext.master}")
    print(f"  App Name: {spark.sparkContext.appName}")

    # 测试查询
    print("\n测试查询:")
    df = spark.sql("SELECT 1 as test")
    df.show()

    spark.stop()
    print("\n✓ SparkSession已关闭")
    print("="*60)

except Exception as e:
    print(f"\n✗ 创建失败: {str(e)}")
    import traceback
    print("\n详细错误:")
    traceback.print_exc()
    sys.exit(1)
EOFEOF
' > "$TEST_OUTPUT" 2>&1 &

# 等待并显示实时输出
PYTHON_PID=$!
WAIT_TIME=0
while [ $WAIT_TIME -lt 35 ]; do
    if [ -s "$TEST_OUTPUT" ]; then
        cat "$TEST_OUTPUT"
        break
    fi
    sleep 1
    WAIT_TIME=$((WAIT_TIME + 1))
    if [ $((WAIT_TIME % 5)) -eq 0 ]; then
        echo "等待中... ${WAIT_TIME}秒"
    fi
done

# 如果超时，终止进程
if kill -0 $PYTHON_PID 2>/dev/null; then
    echo "\n✗ 测试超时（35秒）"
    kill $PYTHON_PID 2>/dev/null
    echo "请检查YARN和HDFS是否正常工作"
fi

rm -f "$TEST_OUTPUT"

echo ""
echo "============================================================"
echo "测试完成"
echo "============================================================"
echo ""
echo "如果测试成功，说明Spark可以正常工作"
echo "如果测试失败，请查看上面的错误信息"
echo ""
echo "常见问题和解决方案:"
echo "  1. YARN连接失败: 检查resourcemanager容器状态和端口"
echo "  2. HDFS连接失败: 检查namenode容器状态和端口"
echo "  3. 内存不足: 降低executor和driver内存到256m或128m"
echo "  4. 网络问题: 检查容器间网络连通性"
echo ""
