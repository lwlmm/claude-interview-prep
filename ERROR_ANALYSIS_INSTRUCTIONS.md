# 错误分析和日志收集指南

## 📋 快速诊断（仅需2分钟）

### 方法1: 运行诊断脚本（推荐）

打开终端，执行以下命令：

```bash
cd /Users/mattyu/local_analysis
./DIAGNOSE_ERRORS.sh 2>&1 | tee error_output.log
```

**这个脚本会**：
- ✓ 检查Docker状态
- ✓ 检查容器是否运行
- ✓ 收集所有容器日志
- ✓ 分析错误信息
- ✓ 生成完整的诊断报告

**结果保存在**：`/Users/mattyu/local_analysis/error_logs/diagnosis_*.log`

运行完成后，把日志文件内容发给我即可！

---

### 方法2: 运行直接测试

如果Docker已启动，执行：

```bash
cd /Users/mattyu/local_analysis
./TEST_SPARK_DIRECT.sh 2>&1 | tee test_output.log
```

**这个脚本会**：
- ✓ 检查PySpark是否能导入
- ✓ 检查Hadoop配置
- ✓ 直接尝试创建SparkSession
- ✓ 显示详细的错误信息

**观察重点**：
- 是否有`SparkSession创建成功`消息
- 如果出现错误，错误信息是什么
- 超时时通常意味着YARN或HDFS有问题

---

## 🔍 手动收集错误信息

如果脚本无法运行，可以手动收集以下信息：

### 1. Docker和容器状态

```bash
# 检查Docker是否运行
docker version

# 检查容器状态
docker compose ps

# 如果容器未运行，启动它们
./service_manager.sh start

# 等待30秒后再次检查
docker compose ps
```

### 2. 查看容器日志

```bash
# spark-sql-ui日志（这是Web UI和API的后端）
docker logs spark-sql-ui --tail 100

# 查看启动时的错误（可能是前几行）
docker logs spark-sql-ui | head -50

# 查看最近错误
docker logs spark-sql-ui 2>&1 | grep -i error | tail -20
```

### 3. 查看YARN ResourceManager日志

```bash
# ResourceManager日志
docker logs resourcemanager --tail 100

# 查看最近错误
docker logs resourcemanager 2>&1 | grep -i error | tail -20
```

### 4. 查看HDFS NameNode日志

```bash
# NameNode日志
docker logs namenode --tail 100

# 查看最近错误
docker logs namenode 2>&1 | grep -i error | tail -20
```

### 5. 测试容器间网络

```bash
# 从spark-sql-ui容器ping其他容器
docker exec spark-sql-ui ping -c 3 resourcemanager
docker exec spark-sql-ui ping -c 3 namenode

# 检查端口
docker exec spark-sql-ui nc -zv resourcemanager 8032
docker exec spark-sql-ui nc -zv namenode 9000
```

---

## 🐛 常见问题及错误模式

### 问题1: Docker未启动

**错误信息**：
```
command not found: docker
```

**解决方案**：
1. 打开Docker Desktop应用
2. 等待鲸鱼图标停止动画（完全启动）
3. 在终端执行 `docker version` 验证

---

### 问题2: 容器未运行

**错误信息**：
```
Error response from daemon: No such container: spark-sql-ui
```

**解决方案**：
```bash
./service_manager.sh restart

# 或者手动
docker compose up -d
```

---

### 问题3: YARN连接失败

**错误信息**：
```
Exception: YARN resource manager is not reachable
```

或

```
ERROR YarnScheduler:30 - YARN application has already ended! It might have been killed or failed.
```

**解决方案**：
```bash
# 检查ResourceManager是否运行
docker logs resourcemanager

# 检查网络连接
docker exec spark-sql-ui curl http://resourcemanager:8088
```

---

### 问题4: HDFS连接失败

**错误信息**：
```
Exception: Call From <container> to namenode:9000 failed on connection exception
```

**解决方案**：
```bash
# 检查NameNode是否运行
docker logs namenode

# 检查HDFS端口
docker exec namenode netstat -nlt | grep 9000

# 检查HDFS健康状态
docker exec namenode hdfs dfsadmin -report
```

---

### 问题5: 内存不足

**错误信息**：
```
ERROR: INSUFFICIENT_MEMORY: Insufficient memory for the Java Runtime Environment
```

或

```
Error: Could not create the Java Virtual Machine.
Error: A fatal exception has occurred. Program will exit.
```

**解决方案**：
进一步降低内存配置到256m或128m

---

### 问题6: Derby Metastore锁定

**错误信息**：
```
ERROR: Another instance of Derby may have already booted the database
```

**解决方案**：
```bash
# 停止所有容器
./service_manager.sh stop

# 删除metastore锁定文件
rm -rf ./metastore/metastore_db/*.lck

# 重新启动
./service_manager.sh start
```

---

### 问题7: 端口冲突

**错误信息**：
```
Error: Bind for 0.0.0.0:8501 failed: port is already allocated
```

**解决方案**：
检查端口占用并停止相关进程：
```bash
# MacOS
lsof -i :8501
lsof -i :8888
lsof -i :8088
lsof -i :9870

# 停止占用端口的进程
kill -9 <PID>
```

---

## 📊 如何向我报告错误

请提供以下信息：

### 1. 错误摘要
```
- 操作系统: MacOS xx.x
- Docker版本: xx.x.x
- 错误发生时间: xx:xx:xx
- 执行的操作: 创建Spark Session
- 预计结果: Session创建成功
- 实际结果: 错误/无响应/超时
```

### 2. 完整日志文件
直接上传以下任一文件：
- `./DIAGNOSE_ERRORS.sh` 生成的日志
- `./TEST_SPARK_DIRECT.sh` 的输出
- 手动收集的容器日志

### 3. 关键错误片段
如果日志很大，请提供：
```
1. 第一个错误出现的位置（约10-20行）
2. 错误堆栈跟踪（如果有）
3. 错误前后的相关信息
```

### 4. 截图（如果需要）
- Docker Desktop的Dashboard截图
- 浏览器Console/Network标签截图
- 终端错误输出截图

---

## 🎯 快速测试清单

在提交问题前，请确认：

- [ ] Docker Desktop已启动并运行
- [ ] 所有容器状态为Up（`docker compose ps`）
- [ ] 没有端口冲突（`lsof -i :8501`）
- [ ] 已等待至少60秒让服务完全启动
- [ ] 如果是手动测试，已设置PYTHONPATH环境变量
- [ ] 已查看相关容器日志（spark-sql-ui, resourcemanager, namenode）

---

## 🔧 紧急恢复步骤

如果所有方法都失败，可以尝试：

```bash
# 1. 完全清理环境
./service_manager.sh down

# 2. 删除所有数据（谨慎操作！）
rm -rf ./warehouse/* ./metastore/*

# 3. 重新创建数据目录
mkdir -p ./warehouse ./metastore ./data ./notebooks

# 4. 重新生成CSV数据（如果需要）
python3 data_generator.py

# 5. 重新启动服务
./service_manager.sh start

# 6. 等待更长时间
sleep 90

# 7. 再次尝试
./create_session_curl.sh
```

**警告**：这会删除所有已有的Hive表数据，但会保留CSV源文件。

---

## 📞 获取帮助

收集了错误信息后：

1. 直接粘贴日志内容给我
2. 或者告诉我诊断脚本的输出
3. 提供关键错误信息和环境详情

我会根据错误信息提供具体的修复方案！
