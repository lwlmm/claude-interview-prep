#!/bin/bash
#!/bin/bash
"""
快速修复 NameNode SafeMode 问题
当 ResourceManager 因 SafeMode 无法启动时使用
"""

echo "=========================================="
echo "Hadoop SafeMode 快速修复脚本"
echo "=========================================="
echo ""

# 检查 NameNode 是否处于 SafeMode
echo "1. 检查 NameNode SafeMode 状态..."
docker exec namenode hdfs dfsadmin -safemode get

echo ""
echo "2. 强制退出 SafeMode..."
docker exec namenode hdfs dfsadmin -safemode leave

echo ""
echo "3. 再次检查 SafeMode 状态..."
docker exec namenode hdfs dfsadmin -safemode get

echo ""
echo "4. 检查 YARN ResourceManager 状态..."
docker compose ps resourcemanager

echo ""
echo "5. 如果 ResourceManager 已退出，重新启动它..."
docker compose restart resourcemanager

echo ""
echo "=========================================="
echo "修复完成！等待10秒让服务恢复..."
echo "=========================================="
sleep 10

# 显示最终状态
echo ""
echo "最终服务状态："
docker compose ps

echo ""
echo "访问 YARN UI: http://localhost:8088"
echo "访问 HDFS UI: http://localhost:9870"
