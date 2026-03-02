# YARN ResourceManager 问题修复指南

## 🔍 问题诊断

从日志分析发现：

**主要问题**：**YARN ResourceManager容器未运行**
```
[诊断4] 检查YARN ResourceManager状态
----------------------------------------------------
✗ ResourceManager容器未运行
```

**次要问题**：
- Spark尝试连接YARN时出现地址解析错误：`resourcemanager/<unresolved>:8032`
- spark-sql-ui容器处于"unhealthy"状态

## 🎯 根本原因

YARN ResourceManager容器没有运行，导致：
1. Spark无法连接到YARN集群
2. 无法创建Spark Session
3. Spark SQL Web UI无法工作

---

## ✅ 修复方案

### 方案1: 自动重启YARN容器（推荐）

打开终端，执行：

```bash
cd /Users/mattyu/local_analysis
./RESTART_YARN_CONTAINERS.sh
```

这个脚本会：
- ✓ 检查ResourceManager和NodeManager容器状态
- ✓ 启动已停止的容器
- ✓ 等待30秒让YARN服务就绪
- ✓ 测试Spark是否能连接到YARN

**预期输出**：
```
✓ ResourceManager已在运行
✓ NodeManager已在运行
✓ YARN Web UI 可访问 (http://localhost:8088)
✓ Connected to YARN. Master: yarn
✅ YARN连接测试成功！
```

---

### 方案2: 手动重新创建YARN容器

如果容器不存在，需要重新创建：

```bash
# 1. 启动ResourceManager
docker compose up -d resourcemanager

# 2. 等待10秒
sleep 10

# 3. 启动NodeManager
docker compose up -d nodemanager

# 4. 等待30秒让服务就绪
sleep 30

# 5. 检查状态
docker compose ps
```

**应该看到**：
```
NAME                STATUS
namenode            Up (healthy)
datanode            Up (healthy)
resourcemanager     Up (healthy)    ← 需要这个
nodemanager         Up (healthy)    ← 需要这个
pyspark-notebook    Up (healthy)
spark-sql-ui        Up              ← 可能显示unhealthy
```

---

### 方案3: 强制重启所有服务

如果上述方法都失败：

```bash
# 1. 停止所有服务
./service_manager.sh down

# 2. 清理可能的YARN状态问题（谨慎操作）
# docker volume ls | grep hadoop
# docker volume rm <volumes>

# 3. 重新启动所有服务
./service_manager.sh start

# 4. 等待90秒（比正常时间长）
sleep 90

# 5. 检查状态
./service_manager.sh status
```

---

## 🔍 验证YARN是否正常工作

### 检查1: 查看容器状态

```bash
docker compose ps
```

**应该看到**：
```
NAME                STATUS              PORTS
namenode            Up (healthy)        0.0.0.0:9870->9870/tcp
resourcemanager     Up (healthy)        0.0.0.0:8088->8088/tcp  ← 需要这个
nodemanager         Up (healthy)        0.0.0.0:8042->8042/tcp  ← 需要这个
spark-sql-ui        Up                  0.0.0.0:8501->8501/tcp
pyspark-notebook    Up (healthy)        0.0.0.0:8888->8888/tcp
```

### 检查2: 访问YARN Web UI

打开浏览器访问：http://localhost:8088

**应该看到**：
- YARN ResourceManager界面
- 集群概览
- NodeManager列表

### 检查3: 检查ResourceManager日志

```bash
# 查看最后50行日志
docker logs resourcemanager --tail 50

# 如果出现错误，查看完整日志
docker logs resourcemanager
```

**正常日志示例**：
```
INFO org.apache.hadoop.yarn.server.resourcemanager.ResourceManager: Transitioned to active state
INFO org.apache.hadoop.yarn.server.resourcemanager.ResourceManager: Started successfully
```

### 检查4: 测试网络连接

```bash
# 从spark-sql-ui容器ping ResourceManager
docker exec spark-sql-ui ping -c 3 resourcemanager

# 检查端口是否可达
docker exec spark-sql-ui nc -zv resourcemanager 8032
```

**应该看到**：
```
64 bytes from resourcemanager: seq=0 ttl=64 time=0.123 ms  ← ping成功
Connection to resourcemanager 8032 port [tcp/*] succeeded!  ← 端口可达
```

### 检查5: 测试Spark连接YARN

```bash
docker exec spark-sql-ui sh -c '
  export PYTHONPATH="${SPARK_HOME}/python:${SPARK_HOME}/python/lib/py4j-0.10.9.7-src.zip"
  python3 << EOF
from pyspark.sql import SparkSession
try:
    spark = SparkSession.builder \
        .appName("Test") \
        .master("yarn") \
        .getOrCreate()
    print(f"✓ Success! Master: {spark.sparkContext.master}")
    spark.stop()
except Exception as e:
    print(f"✗ Failed: {e}")
    import sys
    sys.exit(1)
EOF
'
```

**应该看到**：
```
✓ Success! Master: yarn
```

---

## 🐛 常见问题及解决方案

### 问题1: ResourceManager启动后立即退出

**症状**：
```
docker logs resourcemanager | tail -20
# 显示 ExitCode 1 或异常错误
```

**可能原因**：
1. HDFS NameNode未就绪
2. 端口冲突
3. 磁盘空间不足
4. YARN状态目录损坏

**解决方案**：
```bash
# 1. 检查NameNode
docker logs namenode --tail 20

# 2. 检查端口
lsof -i :8088

# 3. 检查磁盘空间
docker exec resourcemanager df -h

# 4. 清理YARN状态（在ResourceManager容器内）
docker exec resourcemanager rm -rf /yarn/state/*

# 5. 重启ResourceManager
docker restart resourcemanager
```

### 问题2: Address change detected警告

**症状**：
```
WARN Client: Address change detected. Old: resourcemanager/172.18.0.5:8032 New: resourcemanager/<unresolved>:8032
```

**原因**：
- ResourceManager的IP地址发生变化
- DNS解析问题

**通常不需要处理**，如果YARN正常工作，这个警告可以忽略。

如果问题严重：
```bash
# 重启Spark Session
docker restart spark-sql-ui
```

### 问题3: spark-sql-ui显示unhealthy

**症状**：
```
STATUS: Up (unhealthy)
```

**原因**：
- Healthcheck脚本期望Jupyter服务，但我们的容器运行的是Flask应用

**解决方案**：
这个状态可以忽略，只要：
```bash
# Web UI可访问
curl -s http://localhost:8501 | head -5

# API正常工作
curl http://localhost:8501/api/spark/status
```

### 问题4: ContainerExited错误

**症状**：
```
service "resourcemanager" didn't complete successfully: exit 1
```

**解决方案**：
```bash
# 1. 检查退出原因
docker logs resourcemanager

# 2. 删除并重新创建
docker rm resourcemanager
docker compose up -d resourcemanager

# 3. 或者完全清理
docker compose down
docker compose up -d
```

---

## 🔧 预防性措施

### 1. 添加容器重启策略

编辑 `docker-compose.yml`：

```yaml
resourcemanager:
  image: bde2020/hadoop-resourcemanager:2.0.0-hadoop3.2.1-java8
  container_name: resourcemanager
  restart: unless-stopped  # 添加这一行
  ports:
    - "8088:8088"
  environment:
    - SERVICE_PRECONDITION=namenode:9870
  env_file:
    - ./hadoop.env

nodemanager:
  image: bde2020/hadoop-nodemanager:2.0.0-hadoop3.2.1-java8
  container_name: nodemanager
  restart: unless-stopped  # 添加这一行
  ports:
    - "8042:8042"
  environment:
    - SERVICE_PRECONDITION=resourcemanager:8088
  env_file:
    - ./hadoop.env
```

然后重新创建容器：
```bash
docker compose up -d --force-recreate resourcemanager nodemanager
```

### 2. 创建监控脚本

创建 `monitor_yarn.sh`:

```bash
#!/bin/bash
# 监控YARN状态

while true; do
    if ! docker ps | grep -q resourcemanager; then
        echo "$(date): ResourceManager stopped! Restarting..."
        ./RESTART_YARN_CONTAINERS.sh
    fi
    sleep 60
done
```

---

## 📊 验证清单

修复完成后，请确认：

- [ ] ResourceManager容器状态为Up (healthy)
- [ ] NodeManager容器状态为Up (healthy)
- [ ] 可以访问 http://localhost:8088
- [ ] 可以ping通resourcemanager容器
- [ ] Spark可以连接到YARN（master=yarn）
- [ ] Web UI可以创建Spark Session
- [ ] 可以执行SQL查询

---

## 🆘 如果仍然失败

如果所有方法都无效，请提供：

1. **完整的诊断日志**：
   ```bash
   ./DIAGNOSE_ERRORS.sh > full_diagnosis.log 2>&1
   ```

2. **ResourceManager详细日志**：
   ```bash
   docker logs resourcemanager > rm_logs.log 2>&1
   ```

3. **docker-compose配置**：
   ```bash
   cat docker-compose.yml | grep -A 30 "resourcemanager:"
   ```

我会根据这些信息提供进一步的修复方案！

---

## 📝 总结

**问题**：YARN ResourceManager容器未运行

**修复步骤**：
1. 启动Docker Desktop
2. 执行 `./RESTART_YARN_CONTAINERS.sh`
3. 等待服务完全启动
4. 验证YARN正常工作
5. 创建Spark Session

**关键命令**：
- 启动YARN: `./RESTART_YARN_CONTAINERS.sh`
- 检查状态: `docker compose ps`
- 查看日志: `docker logs resourcemanager --tail 50`
- 测试连接: `curl http://localhost:8088`

---

**现在启动Docker Desktop，然后执行 `./RESTART_YARN_CONTAINERS.sh` 来修复YARN问题！**
