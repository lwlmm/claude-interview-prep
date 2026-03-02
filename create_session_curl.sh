#!/bin/bash
# 使用curl直接调用API创建Spark Session

API_URL="http://localhost:8501/api/spark/create"

echo "============================================================"
echo "直接调用API创建Spark Session"
echo "============================================================"
echo

# 准备配置数据
CONFIG=$(cat << 'EOF'
{
  "config": {
    "spark.app.name": "Direct API Session",
    "spark.master": "yarn",
    "spark.hadoop.fs.defaultFS": "hdfs://namenode:9000",
    "spark.hadoop.yarn.resourcemanager.address": "resourcemanager:8032",
    "spark.hadoop.hive.metastore.warehouse.dir": "hdfs://namenode:9000/user/hive/warehouse",
    "spark.sql.warehouse.dir": "hdfs://namenode:9000/user/hive/warehouse",
    "spark.hadoop.javax.jdo.option.ConnectionURL": "jdbc:derby:;databaseName=/home/jovyan/metastore/metastore_db;create=true",
    "spark.driver.memory": "512m",
    "spark.executor.memory": "512m"
  }
}
EOF
)

echo "请求配置:"
echo "$CONFIG" | jq '.' 2>/dev/null || echo "$CONFIG"
echo
echo "正在发送请求..."
echo

# 发送POST请求创建Session
RESPONSE=$(curl -s -X POST "$API_URL" \
  -H "Content-Type: application/json" \
  -H "Accept: application/json" \
  -d "$CONFIG")

# 检查curl是否成功
if [ $? -ne 0 ]; then
    echo "✗ curl 请求失败，请检查:"
    echo "  1. spark-sql-ui 容器是否正在运行"
    echo "  2. 网络连接是否正常"
    echo "  3. 端口 8501 是否暴露"
    exit 1
fi

echo "响应内容:"
echo "$RESPONSE" | jq '.' 2>/dev/null || echo "$RESPONSE"
echo

# 解析响应
SUCCESS=$(echo "$RESPONSE" | jq -r '.success' 2>/dev/null)

if [ "$SUCCESS" = "true" ]; then
    echo "✓ Spark Session 创建成功！"
    SESSION_ID=$(echo "$RESPONSE" | jq -r '.session_id' 2>/dev/null)
    if [ "$SESSION_ID" != "null" ]; then
        echo "  Session ID: $SESSION_ID"
        echo
        echo "现在可以执行SQL查询了:"
        echo "  curl -X POST http://localhost:8501/api/sql/execute \\"
        echo "       -H 'Content-Type: application/json' \\"
        echo "       -d '{\"sql\": \"SHOW DATABASES\"}'"
    fi
else
    echo "✗ 创建失败"
    ERROR=$(echo "$RESPONSE" | jq -r '.error' 2>/dev/null)
    if [ "$ERROR" != "null" ] && [ -n "$ERROR" ]; then
        echo "错误信息: $ERROR"
    fi
    exit 1
fi

echo
