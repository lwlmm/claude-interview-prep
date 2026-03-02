#!/bin/bash

# 快速修复执行脚本
# Docker Desktop启动后执行

echo "============================================================"
echo "Spark Session 快速修复执行脚本"
echo "============================================================"
echo

# 检查Docker
if ! command -v docker &> /dev/null; then
    echo "✗ Docker未启动"
    echo "  请启动Docker Desktop后再运行此脚本"
    exit 1
fi

echo "✓ Docker已启动"
echo

# 步骤1: 重启YARN容器
echo "[步骤1/3] 重启YARN容器..."
echo "----------------------------------------------------"
./RESTART_YARN_CONTAINERS.sh

if [ $? -ne 0 ]; then
    echo "✗ YARN容器重启失败"
    exit 1
fi

echo
echo "[步骤2/3] 等待服务稳定..."
echo "----------------------------------------------------"
echo "等待30秒..."
sleep 30

echo
echo "[步骤3/3] 创建Spark Session..."
echo "----------------------------------------------------"
./create_session_curl.sh

echo
echo "============================================================"
echo "修复完成！"
echo "============================================================"
echo
echo "如果Session创建成功，可以访问:"
echo "  Web UI: http://localhost:8501"
echo "  YARN UI: http://localhost:8088"
echo
echo "如果仍然失败，请查看:"
echo "  - FIX_YARN_RESOURCEMANAGER.md  (详细修复指南)"
echo "  - ERROR_ANALYSIS_INSTRUCTIONS.md  (错误分析)"
echo
