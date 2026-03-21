#!/bin/bash

case "$1" in
    start)
        echo "启动 PySpark 服务..."
        echo ""
        echo "第一阶段：启动 Hadoop 核心服务 (NameNode, DataNode)..."
        docker compose up -d namenode datanode

        echo ""
        echo "等待 Hadoop 服务就绪 (60秒，确保 SafeMode 解除)..."
        sleep 30

        # 检查并强制退出 SafeMode
        echo ""
        echo "检查 SafeMode 状态..."
        docker exec namenode hdfs dfsadmin -safemode get

        echo ""
        echo "强制退出 SafeMode..."
        docker exec namenode hdfs dfsadmin -safemode leave

        echo ""
        echo "等待剩余 30 秒让服务完全稳定..."
        sleep 30

        echo ""
        echo "第二阶段：启动剩余服务 (NodeManager, PySpark, Spark SQL UI)..."
        docker compose up -d resourcemanager
        
        sleep 3
        docker compose up -d nodemanager

        sleep 3
        docker compose up -d pyspark-notebook spark-sql-ui

        echo ""
        echo "等待所有服务启动 (10秒)..."
        sleep 7

        echo ""
        echo "服务状态如下："
        docker compose ps
        echo ""
        # 获取局域网 IP
        LOCAL_IP=$(networksetup -getinfo "Wi-Fi" 2>/dev/null | grep -i "IP address" | awk '{print $3}')
        if [ -z "$LOCAL_IP" ]; then
            LOCAL_IP=$(ifconfig en0 2>/dev/null | grep "inet " | awk '{print $2}')
        fi

        echo "访问地址:"
        echo "  ===== 本机访问 ====="
        echo "  Spark SQL Web UI: http://localhost:8501"
        echo "  Jupyter Notebook: http://localhost:8888"
        echo "  HDFS UI: http://localhost:9870"
        echo "  YARN UI: http://localhost:8088"
        echo "  Spark UI: http://localhost:4040 (Spark Session 启动后可用)"
        if [ ! -z "$LOCAL_IP" ]; then
            echo ""
            echo "  ===== 局域网访问（IP: $LOCAL_IP）====="
            echo "  Spark SQL Web UI: http://$LOCAL_IP:8501"
            echo "  Jupyter Notebook: http://$LOCAL_IP:8888"
            echo "  HDFS UI: http://$LOCAL_IP:9870"
            echo "  YARN UI: http://$LOCAL_IP:8088"
            echo "  Spark UI: http://$LOCAL_IP:4040 (Spark Session 启动后可用)"
        fi
        ;;
    
    stop)
        echo "停止 PySpark 服务..."
        echo ""
        echo "第一阶段：停止依赖服务 (Spark SQL UI, PySpark, NodeManager)..."
        docker compose stop spark-sql-ui pyspark-notebook nodemanager

        echo ""
        echo "等待 5 秒让依赖服务清理资源..."
        sleep 5

        echo ""
        echo "第二阶段：停止 Hadoop 核心服务 (ResourceManager, DataNode, NameNode)..."
        docker compose stop resourcemanager datanode namenode

        echo "✅ 所有容器已停止"
        ;;
    
    restart)
        echo "重启 PySpark 服务..."
        echo ""

        # 先停止所有服务（使用 stop 命令确保正确顺序）
        echo "第一步：停止所有服务..."
        $0 stop

        echo ""
        echo "等待 5 秒确保所有容器已完全停止..."
        sleep 5

        # 再启动所有服务（使用 start 命令确保正确顺序）
        echo ""
        echo "第二步：启动所有服务..."
        $0 start
        ;;
    
    status)
        echo "检查服务状态..."
        docker compose ps
        ;;
    
    logs)
        echo "查看实时日志..."
        docker compose logs -f
        ;;
    
    down)
        echo "停止并移除容器（数据会保留）..."
        docker compose down
        echo "✅ 容器已移除，数据保存在本地目录"
        ;;
    
    persist)
        echo "数据持久化状态:"
        echo ""
        echo "1. 数据文件:"
        ls -lh /Users/mattyu/local_analysis/data/
        echo ""
        echo "2. Hive Warehouse:"
        if [ -d "/Users/mattyu/local_analysis/warehouse" ]; then
            du -sh /Users/mattyu/local_analysis/warehouse
        else
            echo "   - 暂无数据"
        fi
        echo ""
        echo "3. Metastore:"
        if [ -d "/Users/mattyu/local_analysis/metastore/metastore_db" ]; then
            du -sh /Users/mattyu/local_analysis/metastore/
        else
            echo "   - 暂无元数据"
        fi
        ;;
    
    *)
        echo "使用方法: $0 {start|stop|restart|status|logs|down|persist}"
        echo ""
        echo "命令说明:"
        echo "  start   - 启动服务"
        echo "  stop    - 停止服务（保留容器）"
        echo "  restart - 重启服务"
        echo "  status  - 查看状态"
        echo "  logs    - 查看日志"
        echo "  down    - 停止并移除容器（数据保留）"
        echo "  persist - 查看数据持久化状态"
        ;;
esac
