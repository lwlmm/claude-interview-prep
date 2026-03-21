# 局域网访问配置指南

## 当前网络配置

你的局域网 IP 地址是：**192.168.8.53**

## 服务端口列表

所有服务已经配置为监听所有网络接口（0.0.0.0），理论上局域网内其他设备应该可以直接访问。

| 服务 | 端口 | 本机访问 | 局域网访问 |
|------|------|----------|------------|
| Spark SQL Web UI | 8501 | http://localhost:8501 | http://192.168.8.53:8501 |
| Jupyter Notebook | 8888 | http://localhost:8888 | http://192.168.8.53:8888 |
| HDFS Web UI | 9870 | http://localhost:9870 | http://192.168.8.53:9870 |
| YARN Web UI | 8088 | http://localhost:8088 | http://192.168.8.53:8088 |
| Spark UI | 4040 | http://localhost:4040 | http://192.168.8.53:4040 |
| DataNode UI | 9864 | http://localhost:9864 | http://192.168.8.53:9864 |
| NodeManager UI | 8042 | http://localhost:8042 | http://192.168.8.53:8042 |

## 访问说明

### 在局域网其他设备上访问

1. 确保你的 Mac 和其他设备连接在同一网络下
2. 在浏览器中直接使用局域网地址访问，例如：
   - Spark SQL Web UI: `http://192.168.8.53:8501`
   - Jupyter Notebook: `http://192.168.8.53:8888`
   - HDFS UI: `http://192.168.8.53:9870`

### 验证连接

从局域网中的其他计算机，可以使用 ping 命令测试连通性：

```bash
ping 192.168.8.53
```

使用 telnet 或 nc 测试端口是否开放：

```bash
# 测试 Spark SQL Web UI 端口
telnet 192.168.8.53 8501

# 或者使用 nc
nc -zv 192.168.8.53 8501
nc -zv 192.168.8.53 8888
nc -zv 192.168.8.53 9870
nc -zv 192.168.8.53 8088
```

## 常见问题排查

### 问题1：无法访问，连接被拒绝

**可能原因**：macOS 防火墙阻止了端口

**解决方案**：

1. 打开 macOS 防火墙设置：
   - 系统设置 → 网络 → 防火墙
   - 或者使用命令行：
     ```bash
     sudo /usr/libexec/ApplicationFirewall/socketfilterfw --getglobalstate
     ```

2. 如果防火墙开启，可以：
   - 临时关闭防火墙（不推荐，仅测试使用）：
     ```bash
     sudo /usr/libexec/ApplicationFirewall/socketfilterfw --setglobalstate off
     ```
   - 或者添加特定端口规则（需要具体操作）
   - 或者在 Docker Desktop 中配置端口转发

### 问题2：只能在 Mac 本机访问，局域网其他设备无法访问

**可能原因**：Docker 端口绑定问题

**解决方案**：

检查 Docker 端口绑定：

```bash
# 查看端口监听情况
lsof -i -P | grep -E "(8501|8888|9870|8088|4040)"

# 应该显示类似：
# Docker    12345   user   18u  IPv4 0x1234567890abcdef      0t0  TCP *:8501 (LISTEN)
# Docker    12345   user   19u  IPv4 0x1234567890abcdef      0t0  TCP *:8888 (LISTEN)
# ...
```

如果显示 `*:8501` 说明已经绑定到所有接口，如果是 `localhost:8501` 或 `127.0.0.1:8501` 说明只绑定了本地。

### 问题3：IP 地址发生变化

**解决方案**：

每次重启或重新连接网络后，IP 地址可能会变化。可以运行以下命令查看当前 IP：

```bash
# 查看 Wi-Fi IP
networksetup -getinfo "Wi-Fi" | grep -i "IP address"

# 或者使用 ifconfig
ifconfig en0 | grep "inet "
```

然后替换访问地址中的 IP 即可。

### 问题4：使用域名访问（可选）

如果不想使用 IP 地址，可以修改局域网中设备的 hosts 文件：

在 Windows 上：
- 文件路径：`C:\Windows\System32\drivers\etc\hosts`
- 添加一行：`192.168.8.53  spark-local`

在 Linux/Mac 上：
- 文件路径：`/etc/hosts`
- 添加一行：`192.168.8.53  spark-local`

然后就可以通过 `http://spark-local:8501` 等方式访问。

## 安全建议

⚠️ **重要安全提示**：

1. **仅在受信任的局域网中使用**：这些端口暴露后，局域网中的任何人都可以访问你的数据
2. **不要使用公共 Wi-Fi**：避免在咖啡馆、机场等公共网络中暴露这些服务
3. **考虑使用 VPN**：如果需要远程访问，建议使用 VPN 而不是直接暴露端口
4. **Jupyter Notebook 无密码保护**：当前配置中 Jupyter 没有设置密码，任何人都可以执行代码

如果需要添加密码保护，修改 `docker-compose.yml` 中的 Jupyter 配置：

```yaml
command: start-notebook.sh --NotebookApp.token='your-secure-token' --NotebookApp.password='sha1:...'
```

## 测试脚本

保存以下脚本为 `test_network_access.sh`：

```bash
#!/bin/bash

# 获取本机 IP
LOCAL_IP=$(networksetup -getinfo "Wi-Fi" 2>/dev/null | grep -i "IP address" | awk '{print $3}')
if [ -z "$LOCAL_IP" ]; then
    LOCAL_IP=$(ifconfig en0 2>/dev/null | grep "inet " | awk '{print $2}')
fi

if [ -z "$LOCAL_IP" ]; then
    echo "无法获取本机 IP 地址"
    exit 1
fi

echo "本机 IP 地址: $LOCAL_IP"
echo ""
echo "测试端口是否在监听..."
echo ""

# 测试端口
PORTS=(8501 8888 9870 8088 4040 9864 8042)
SERVICES=("Spark SQL Web UI" "Jupyter Notebook" "HDFS Web UI" "YARN Web UI" "Spark UI" "DataNode UI" "NodeManager UI")

for i in ${!PORTS[@]}; do
    port=${PORTS[$i]}
    service=${SERVICES[$i]}

    # 检查是否在监听
    if lsof -i :$port | grep -q LISTEN; then
        echo "✅ $service (端口 $port): 正在监听"
        # 检查绑定地址
        bind=$(lsof -i :$port | grep LISTEN | awk '{print $9}' | head -1)
        echo "   绑定地址: $bind"
    else
        echo "❌ $service (端口 $port): 未在监听"
    fi
done

echo ""
echo "尝试访问本机服务..."
curl -s http://localhost:8501 > /dev/null && echo "✅ 本机 8501 端口可访问" || echo "❌ 本机 8501 端口无法访问"
curl -s http://localhost:8888 > /dev/null && echo "✅ 本机 8888 端口可访问" || echo "❌ 本机 8888 端口无法访问"
```

然后执行：

```bash
chmod +x test_network_access.sh
./test_network_access.sh
```
