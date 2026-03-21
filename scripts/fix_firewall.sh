#!/bin/bash

# macOS 防火墙配置脚本
# 此脚本需要管理员权限 (sudo)

echo "====================================================="
echo "Docker 服务防火墙配置"
echo "====================================================="
echo ""

# 检查是否在 macOS 上
if [[ "$OSTYPE" != "darwin"* ]]; then
    echo "⚠️  此脚本仅适用于 macOS"
    exit 1
fi

# 检查是否有 sudo 权限
if [ "$EUID" -ne 0 ]; then
    echo "🔐 此脚本需要管理员权限"
    echo ""
    echo "请使用以下命令运行:"
    echo "sudo ./fix_firewall.sh"
    echo ""
    echo "或者查看 fix_firewall_manual.sh 进行手动配置"
    exit 1
fi

echo "检查防火墙状态..."
echo ""

# 获取当前防火墙状态
firewall_state=$(/usr/libexec/ApplicationFirewall/socketfilterfw --getglobalstate)
echo "当前防火墙状态: $firewall_state"
echo ""

# Docker 应用路径
DOCKER_APP="/Applications/Docker.app"
if [ -d "$DOCKER_APP" ]; then
    echo "✅ Docker Desktop 已安装: $DOCKER_APP"
else
    echo "⚠️  未找到 Docker Desktop"
    echo "请确保 Docker Desktop 已正确安装"
    exit 1
fi

echo ""
echo "====================================================="
echo "Docker 防火墙配置"
echo "====================================================="
echo ""

# 将 Docker 添加到防火墙允许列表
echo "将 Docker Desktop 添加到防火墙允许列表..."
/usr/libexec/ApplicationFirewall/socketfilterfw --setglobalstate off
/usr/libexec/ApplicationFirewall/socketfilterfw --add "$DOCKER_APP/Contents/MacOS/com.docker.supervisor"
/usr/libexec/ApplicationFirewall/socketfilterfw --unblockapp "$DOCKER_APP/Contents/MacOS/com.docker.supervisor"

/usr/libexec/ApplicationFirewall/socketfilterfw --add "$DOCKER_APP/Contents/MacOS/com.docker.backend"
/usr/libexec/ApplicationFirewall/socketfilterfw --unblockapp "$DOCKER_APP/Contents/MacOS/com.docker.backend"

/usr/libexec/ApplicationFirewall/socketfilterfw --add "$DOCKER_APP/Contents/MacOS/Docker Desktop.app"
/usr/libexec/ApplicationFirewall/socketfilterfw --unblockapp "$DOCKER_APP/Contents/MacOS/Docker Desktop.app"

echo ""
echo "配置完成的应用:"
echo "  ✅ com.docker.supervisor"
echo "  ✅ com.docker.backend"
echo "  ✅ Docker Desktop.app"

echo ""
echo "重新启用防火墙..."
/usr/libexec/ApplicationFirewall/socketfilterfw --setglobalstate on

echo ""
echo "====================================================="
echo "防火墙配置完成！"
echo "====================================================="
echo ""
echo "现在请尝试以下操作:"
echo ""
echo "1. 重启 Docker Desktop:"
echo "   - 点击菜单栏 Docker 图标"
echo "   - 选择 'Restart...'"
echo ""
echo "2. 运行测试脚本:"
echo "   ./test_network_access.sh"
echo ""
echo "3. 从其他设备访问:"
echo "   Spark SQL Web UI: http://$LOCAL_IP:8501"
echo "   Jupyter Notebook: http://$LOCAL_IP:8888"
echo ""
echo "如果仍然无法访问，请尝试:"
echo "  - 临时关闭防火墙测试: sudo /usr/libexec/ApplicationFirewall/socketfilterfw --setglobalstate off"
echo "  - 查看 detailed_guide.md 获取更多排查步骤"
echo ""
