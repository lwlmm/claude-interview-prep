#!/bin/bash

# 测试网络访问脚本
# 用于验证 Docker 服务是否暴露在局域网中

echo "=========================================="
echo "Docker 服务网络访问测试"
echo "=========================================="
echo ""

# 获取本机 IP
LOCAL_IP=$(networksetup -getinfo "Wi-Fi" 2>/dev/null | grep -i "IP address" | awk '{print $3}')
if [ -z "$LOCAL_IP" ]; then
    LOCAL_IP=$(ifconfig en0 2>/dev/null | grep "inet " | awk '{print $2}')
fi

if [ -z "$LOCAL_IP" ]; then
    LOCAL_IP=$(ipconfig getifaddr en0 2>/dev/null)
fi

if [ -z "$LOCAL_IP" ]; then
    echo "⚠️  无法自动获取本机 IP 地址"
    echo "请手动输入 IP 地址（回车跳过）:"
    read LOCAL_IP
fi

if [ ! -z "$LOCAL_IP" ]; then
    echo "✅ 本机 IP 地址: $LOCAL_IP"
else
    echo "⚠️  无法获取 IP 地址，只能测试本机访问"
fi

echo ""
echo "=========================================="
echo "1. 检查 Docker 容器状态"
echo "=========================================="
docker compose ps

echo ""
echo "=========================================="
echo "2. 检查端口监听情况"
echo "=========================================="

# 定义端口和服务
PORTS=(8501 8888 9870 8088 4040 9864 8042)
SERVICES=("Spark SQL Web UI" "Jupyter Notebook" "HDFS Web UI" "YARN Web UI" "Spark UI" "DataNode UI" "NodeManager UI")

for i in ${!PORTS[@]}; do
    port=${PORTS[$i]}
    service=${SERVICES[$i]}

    echo ""
    echo "--- $service (端口 $port) ---"

    # 检查是否在监听
    if lsof -i :$port 2>/dev/null | grep -q LISTEN; then
        echo "✅ 端口 $port 正在监听"

        # 检查绑定地址
        bind_info=$(lsof -i :$port 2>/dev/null | grep LISTEN)
        bind_addr=$(echo "$bind_info" | awk '{print $9}' | head -1 | cut -d: -f1,2)

        if echo "$bind_info" | grep -q "\*:" || echo "$bind_info" | grep -q "0.0.0.0:"; then
            echo "🌐 绑定到所有网络接口 (局域网可访问)"
        elif echo "$bind_info" | grep -q "127.0.0.1:"; then
            echo "⚠️  仅绑定到 localhost (仅限本机访问)"
        else
            echo "ℹ️   绑定地址: $bind_addr"
        fi

        # 获取进程信息
        pid=$(echo "$bind_info" | awk '{print $2}' | head -1)
        if [ ! -z "$pid" ] && [ "$pid" != "PID" ]; then
            comm=$(ps -p $pid -o comm= 2>/dev/null || echo "Unknown")
            echo "ℹ️   进程: $comm (PID: $pid)"
        fi
    else
        echo "❌ 端口 $port 未在监听"
    fi
done

echo ""
echo "=========================================="
echo "3. 测试本机访问"
echo "=========================================="

test_local_access() {
    local port=$1
    local service=$2
    local timeout=3

    if curl -s --max-time $timeout http://localhost:$port > /dev/null; then
        echo "✅ $service (localhost:$port) - 可访问"
        return 0
    else
        echo "❌ $service (localhost:$port) - 无法访问"
        return 1
    fi
}

test_local_access 8501 "Spark SQL Web UI"
test_local_access 8888 "Jupyter Notebook"
test_local_access 9870 "HDFS Web UI"
test_local_access 8088 "YARN Web UI"

echo ""
echo "=========================================="
echo "4. 测试局域网访问"
echo "=========================================="

if [ ! -z "$LOCAL_IP" ]; then
    test_lan_access() {
        local port=$1
        local service=$2
        local timeout=3

        echo ""
        echo "--- 测试 $service ---"
        echo "尝试访问: http://$LOCAL_IP:$port"

        if curl -s --max-time $timeout http://$LOCAL_IP:$port > /dev/null; then
            echo "✅ 局域网访问正常: http://$LOCAL_IP:$port"
            return 0
        else
            echo "❌ 局域网访问失败: http://$LOCAL_IP:$port"
            echo ""
            echo "排查建议:"
            echo "  1. 检查防火墙设置: 系统设置 → 网络 → 防火墙"
            echo "  2. 确保 Docker Desktop 的网络设置正确"
            echo "  3. 尝试临时关闭防火墙测试:"
            echo "     sudo /usr/libexec/ApplicationFirewall/socketfilterfw --setglobalstate off"
            return 1
        fi
    }

    test_lan_access 8501 "Spark SQL Web UI"
    test_lan_access 8888 "Jupyter Notebook"
    test_lan_access 9870 "HDFS Web UI"
    test_lan_access 8088 "YARN Web UI"
else
    echo "⚠️  无法获取 IP 地址，跳过局域网测试"
    echo "请手动检查本机 IP 地址并测试访问"
fi

echo ""
echo "=========================================="
echo "5. 总结建议"
echo "=========================================="

echo ""
if [ ! -z "$LOCAL_IP" ]; then
    echo "局域网访问地址："
    echo "  Spark SQL Web UI: http://$LOCAL_IP:8501"
    echo "  Jupyter Notebook: http://$LOCAL_IP:8888"
    echo "  HDFS Web UI: http://$LOCAL_IP:9870"
    echo "  YARN Web UI: http://$LOCAL_IP:8088"
    echo ""
fi

echo "如果局域网无法访问，请执行以下操作："
echo ""
echo "1. 检查 macOS 防火墙设置："
echo "   系统设置 → 网络 → 防火墙 → 选项"
echo "   确保 Docker 和相关端口未被阻止"
echo ""
echo "2. 检查 Docker Desktop 网络设置："
echo "   打开 Docker Desktop → 设置 → 高级"
echo "   确保 'Allow the default Docker socket to be used' 已启用"
echo ""
echo "3. 如果使用 VPN 或代理，可能会影响网络访问"
echo "   尝试断开 VPN 后重新测试"
echo ""
echo "4. 临时关闭防火墙测试（测试后记得重新开启）："
echo "   sudo /usr/libexec/ApplicationFirewall/socketfilterfw --setglobalstate off"
echo ""
