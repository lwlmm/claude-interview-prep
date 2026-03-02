#!/bin/bash

# 错误诊断脚本
# 收集所有相关的错误信息

echo "============================================================"
echo "Spark Session 错误诊断工具"
echo "============================================================"
echo ""

# 创建日志目录
mkdir -p /Users/mattyu/local_analysis/error_logs
LOG_FILE="/Users/mattyu/local_analysis/error_logs/diagnosis_$(date +%Y%m%d_%H%M%S).log"

echo "诊断时间: $(date)" | tee "$LOG_FILE"
echo "============================================================" | tee -a "$LOG_FILE"

# 诊断1: 检查Docker状态
echo "" | tee -a "$LOG_FILE"
echo "[诊断1] 检查Docker状态" | tee -a "$LOG_FILE"
echo "----------------------------------------------------" | tee -a "$LOG_FILE"
if command -v docker &> /dev/null; then
    echo "✓ Docker命令可用" | tee -a "$LOG_FILE"
    docker version 2>&1 | tee -a "$LOG_FILE"

    echo "" | tee -a "$LOG_FILE"
    echo "正在运行的容器:" | tee -a "$LOG_FILE"
    docker ps 2>&1 | tee -a "$LOG_FILE"

    # 检查spark-sql-ui容器
    if docker ps | grep -q spark-sql-ui; then
        echo "" | tee -a "$LOG_FILE"
        echo "[诊断1.1] spark-sql-ui容器详情" | tee -a "$LOG_FILE"
        docker inspect spark-sql-ui 2>&1 | tee -a "$LOG_FILE"
    fi
else
    echo "✗ Docker命令不可用，请启动Docker Desktop" | tee -a "$LOG_FILE"
fi

# 诊断2: 检查Python脚本
echo "" | tee -a "$LOG_FILE"
echo "[诊断2] 检查Python脚本" | tee -a "$LOG_FILE"
echo "----------------------------------------------------" | tee -a "$LOG_FILE"
if [ -f "/Users/mattyu/local_analysis/create_spark_session_direct.py" ]; then
    echo "✓ create_spark_session_direct.py 存在" | tee -a "$LOG_FILE"
    ls -lh /Users/mattyu/local_analysis/create_spark_session_direct.py | tee -a "$LOG_FILE"

    # 检查Python语法
    if command -v python3 &> /dev/null; then
        echo "" | tee -a "$LOG_FILE"
        echo "检查Python语法:" | tee -a "$LOG_FILE"
        python3 -m py_compile /Users/mattyu/local_analysis/create_spark_session_direct.py 2>&1 | tee -a "$LOG_FILE"
        if [ $? -eq 0 ]; then
            echo "✓ Python语法正确" | tee -a "$LOG_FILE"
        fi
    fi
else
    echo "✗ create_spark_session_direct.py 不存在" | tee -a "$LOG_FILE"
fi

# 诊断3: 检查容器日志（如果Docker可用）
if command -v docker &> /dev/null && docker ps | grep -q spark-sql-ui; then
    echo "" | tee -a "$LOG_FILE"
    echo "[诊断3] spark-sql-ui容器日志（最近50行）" | tee -a "$LOG_FILE"
    echo "----------------------------------------------------" | tee -a "$LOG_FILE"
    docker logs spark-sql-ui --tail 50 2>&1 | tee -a "$LOG_FILE"

    # 检查特定错误模式
    echo "" | tee -a "$LOG_FILE"
    echo "[诊断3.1] 查找错误信息" | tee -a "$LOG_FILE"
    docker logs spark-sql-ui 2>&1 | grep -i "error\|exception\|fail" | tail -20 | tee -a "$LOG_FILE"
fi

# 诊断4: 检查YARN ResourceManager
echo "" | tee -a "$LOG_FILE"
echo "[诊断4] 检查YARN ResourceManager状态" | tee -a "$LOG_FILE"
echo "----------------------------------------------------" | tee -a "$LOG_FILE"
if docker ps | grep -q resourcemanager; then
    echo "✓ ResourceManager容器正在运行" | tee -a "$LOG_FILE"

    # 检查ResourceManager日志
    echo "" | tee -a "$LOG_FILE"
    echo "ResourceManager日志（最近30行，含错误）" | tee -a "$LOG_FILE"
    docker logs resourcemanager --tail 30 2>&1 | grep -E "(ERROR|Exception|Spark)" | tee -a "$LOG_FILE"
else
    echo "✗ ResourceManager容器未运行" | tee -a "$LOG_FILE"
fi

# 诊断5: 检查HDFS
echo "" | tee -a "$LOG_FILE"
echo "[诊断5] 检查HDFS NameNode状态" | tee -a "$LOG_FILE"
echo "----------------------------------------------------" | tee -a "$LOG_FILE"
if docker ps | grep -q namenode; then
    echo "✓ NameNode容器正在运行" | tee -a "$LOG_FILE"

    # 检查HDFS端口
    echo "" | tee -a "$LOG_FILE"
    docker exec namenode netstat -nlt | grep 9000 | tee -a "$LOG_FILE"
else
    echo "✗ NameNode容器未运行" | tee -a "$LOG_FILE"
fi

# 诊断6: 检查配置文件
echo "" | tee -a "$LOG_FILE"
echo "[诊断6] 检查Spark配置文件" | tee -a "$LOG_FILE"
echo "----------------------------------------------------" | tee -a "$LOG_FILE"
echo "spark_sql_ui.py中DEFAULT_SPARK_CONFIG配置:" | tee -a "$LOG_FILE"
grep -A 35 "DEFAULT_SPARK_CONFIG = {" /Users/mattyu/local_analysis/spark_sql_ui.py | tee -a "$LOG_FILE"
echo "" | tee -a "$LOG_FILE"
echo "warehouse配置检查:" | tee -a "$LOG_FILE"
grep "warehouse.dir" /Users/mattyu/local_analysis/spark_sql_ui.py | tee -a "$LOG_FILE"

# 诊断7: 尝试在容器内执行Python脚本（如果Docker可用）
if command -v docker &> /dev/null && docker ps | grep -q spark-sql-ui; then
    echo "" | tee -a "$LOG_FILE"
    echo "[诊断7] 尝试在spark-sql-ui容器内执行Python脚本" | tee -a "$LOG_FILE"
    echo "----------------------------------------------------" | tee -a "$LOG_FILE"

    echo "测试1: 检查Python环境" | tee -a "$LOG_FILE"
    docker exec -w /app spark-sql-ui python3 --version 2>&1 | tee -a "$LOG_FILE"

    echo "" | tee -a "$LOG_FILE"
    echo "测试2: 导入pyspark" | tee -a "$LOG_FILE"
    docker exec -w /app spark-sql-ui sh -c "PYTHONPATH=\"/usr/local/spark/python:/usr/local/spark/python/lib/py4j-0.10.9.7-src.zip\" python3 -c 'from pyspark.sql import SparkSession; print(\"✓ PySpark import successful\")'" 2>&1 | tee -a "$LOG_FILE"

    echo "" | tee -a "$LOG_FILE"
    echo "测试3: 查看Hadoop配置" | tee -a "$LOG_FILE"
    docker exec spark-sql-ui sh -c "echo \"HADOOP_CONF_DIR:\" && echo \$HADOOP_CONF_DIR && echo \"core-site.xml:\" && ls -la /opt/hadoop/etc/hadoop/core-site.xml" 2>&1 | tee -a "$LOG_FILE"

    # 运行创建Session的脚本并捕获输出
    echo "" | tee -a "$LOG_FILE"
    echo "测试4: 执行create_spark_session_direct.py" | tee -a "$LOG_FILE"
    timestamp=$(date +%s)
    timeout 60s bash -c '
      docker exec -w /app spark-sql-ui sh -c "
        export PYTHONPATH=\"/usr/local/spark/python:/usr/local/spark/python/lib/py4j-0.10.9.7-src.zip\"
        timeout 30s python3 create_spark_session_direct.py << EOF
spark.sql(\"SHOW DATABASES\").show()
spark.stop()
exit()
EOF
      " 2>&1
    ' > /tmp/spark_test_${timestamp}.log &

    # 等待并检查输出
    sleep 35s
    echo "脚本输出:" | tee -a "$LOG_FILE"
    cat /tmp/spark_test_${timestamp}.log | tee -a "$LOG_FILE"
fi

# 诊断8: 检查系统资源
echo "" | tee -a "$LOG_FILE"
echo "[诊断8] 系统资源检查" | tee -a "$LOG_FILE"
echo "----------------------------------------------------" | tee -a "$LOG_FILE"
if command -v docker &> /dev/null && docker stats --no-stream 2>&1 | grep -q "spark-sql-ui"; then
    echo "spark-sql-ui容器资源使用:" | tee -a "$LOG_FILE"
    docker stats --no-stream spark-sql-ui 2>&1 | tee -a "$LOG_FILE"
fi

# 诊断9: 检查ResourceManager是否真的没有运行
echo "" | tee -a "$LOG_FILE"
echo "[诊断9] ResourceManager详细检查" | tee -a "$LOG_FILE"
echo "----------------------------------------------------" | tee -a "$LOG_FILE"
if command -v docker &> /dev/null; then
    echo "所有容器状态:" | tee -a "$LOG_FILE"
    docker ps -a 2>&1 | tee -a "$LOG_FILE"

    echo "" | tee -a "$LOG_FILE"
    echo "查找resourcemanager容器:" | tee -a "$LOG_FILE"
    docker ps -a | grep -i resourcemanager | tee -a "$LOG_FILE"

    # 检查是否存在但已停止的resourcemanager
    if docker ps -a | grep -i resourcemanager | grep -q Exited; then
        echo "" | tee -a "$LOG_FILE"
        echo "⚠️  发现已停止的resourcemanager容器:" | tee -a "$LOG_FILE"
        docker ps -a | grep -i resourcemanager | tee -a "$LOG_FILE"

        # 获取容器ID
        CONTAINER_ID=$(docker ps -a | grep -i resourcemanager | grep Exited | awk '{print $1}' | head -1)
        if [ -n "$CONTAINER_ID" ]; then
            echo "" | tee -a "$LOG_FILE"
            echo "停止原因:" | tee -a "$LOG_FILE"
            docker logs "$CONTAINER_ID" 2>&1 | tail -20 | tee -a "$LOG_FILE"
        fi
    fi
fi

# 诊断10: 检查YARN相关容器
echo "" | tee -a "$LOG_FILE"
echo "[诊断10] 检查所有YARN相关容器" | tee -a "$LOG_FILE"
echo "----------------------------------------------------" | tee -a "$LOG_FILE"
if command -v docker &> /dev/null; then
    echo "YARN容器状态:" | tee -a "$LOG_FILE"
    docker ps -a 2>&1 | grep -E "(resourcemanager|nodemanager)" | tee -a "$LOG_FILE"
fi

# 诊断11: 生成摘要
echo "" | tee -a "$LOG_FILE"
echo "============================================================" | tee -a "$LOG_FILE"
echo "诊断摘要" | tee -a "$LOG_FILE"
echo "============================================================" | tee -a "$LOG_FILE"
echo "诊断日志已保存到: $LOG_FILE" | tee -a "$LOG_FILE"
echo "" | tee -a "$LOG_FILE"
echo "关键检查项:" | tee -a "$LOG_FILE"
echo "  1. Docker是否运行？" | tee -a "$LOG_FILE"
echo "  2. 所有容器（namenode, resourcemanager, spark-sql-ui）是否都在运行？" | tee -a "$LOG_FILE"
echo "  3. YARN ResourceManager是否有错误？" | tee -a "$LOG_FILE"
echo "  4. Spark UI容器是否能连接到YARN和HDFS？" | tee -a "$LOG_FILE"
echo "  5. Python脚本是否有语法错误？" | tee -a "$LOG_FILE"
echo "  6. 是否有足够的系统资源？" | tee -a "$LOG_FILE"
echo "" | tee -a "$LOG_FILE"

echo ""
echo "============================================================"
echo "诊断完成！"
echo ""
echo "请检查日志文件: $LOG_FILE"
echo ""
echo "关键错误搜索命令:"
echo "  grep -i 'error' $LOG_FILE | head -20"
echo "  grep -i 'exception' $LOG_FILE | head -20"
echo ""
echo "如果遇到特定错误，请提供:"
echo "  1. 完整日志文件内容"
echo "  2. 错误发生时的具体操作"
echo "  3. 系统环境信息（MacOS版本，Docker版本等）"
echo "============================================================"
