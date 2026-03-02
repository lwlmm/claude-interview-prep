#!/bin/bash

case "$1" in
    start)
        echo "启动 PySpark 服务..."
        docker compose up -d
        sleep 10
        docker compose ps
        echo ""
        echo "访问地址:"
        echo "  Jupyter: http://localhost:8888"
        echo "  Spark UI: http://localhost:4040"
        ;;
    
    stop)
        echo "停止 PySpark 服务..."
        docker compose stop
        echo "✅ 容器已停止"
        ;;
    
    restart)
        echo "重启 PySpark 服务..."
        docker compose restart
        sleep 5
        docker compose ps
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
