# 手动创建Spark Session - 快速指南

由于前端Web UI出现问题，你可以直接使用以下方法创建Spark Session：

## 方法1: 使用Python脚本（推荐）

### 在spark-sql-ui容器内执行

当Docker Desktop启动后，执行：

```bash
# 1. 启动Docker Desktop后，先重启服务
./service_manager.sh restart

# 2. 等待1分钟让服务就绪
sleep 60

# 3. 进入spark-sql-ui容器执行脚本
docker exec -it spark-sql-ui sh -c "
  export PYTHONPATH=\"/usr/local/spark/python:/usr/local/spark/python/lib/py4j-0.10.9.7-src.zip\"
  python3 /app/create_spark_session_direct.py
"
```

### 或者手动测试

```bash
# 进入容器
docker exec -it spark-sql-ui bash

# 在容器内执行
export PYTHONPATH="${SPARK_HOME}/python:${SPARK_HOME}/python/lib/py4j-0.10.9.7-src.zip"
python3 /app/create_spark_session_direct.py
```

**预期输出**: 将进入交互式Python shell，变量`spark`可用。可以执行：
```python
spark.sql("SHOW DATABASES").show()
```

---

## 方法2: 使用curl命令调用API

### 前提条件
需要安装`jq`工具来解析JSON（Mac系统：`brew install jq`）

### 执行步骤

```bash
# 1. 启动Docker Desktop后，先重启服务
./service_manager.sh restart

# 2. 等待1分钟让服务就绪
sleep 60

# 3. 检查服务状态
./service_manager.sh status

# 4. 如果状态正常，执行curl脚本
cd /Users/mattyu/local_analysis
./create_session_curl.sh
```

### 或者手动发送curl请求

```bash
# 启动Docker Desktop后执行
curl -X POST http://localhost:8501/api/spark/create \
  -H "Content-Type: application/json" \
  -d '{
    "config": {
      "spark.app.name": "Manual Session",
      "spark.master": "yarn",
      "spark.hadoop.fs.defaultFS": "hdfs://namenode:9000",
      "spark.hadoop.yarn.resourcemanager.address": "resourcemanager:8032",
      "spark.hadoop.hive.metastore.warehouse.dir": "hdfs://namenode:9000/user/hive/warehouse",
      "spark.driver.memory": "512m",
      "spark.executor.memory": "512m"
    }
  }'
```

**预期响应**:
```json
{
  "success": true,
  "session_id": "uuid...",
  "config": { ... }
}
```

---

## 方法3: 快速验证Session是否已创建

如果页面卡在创建过程中，可以先检查Session状态：

```bash
# 检查是否有活动的Session
curl http://localhost:8501/api/spark/status

# 应该返回：
# {"active": false} 或 {"active": true, ...}
```

如果有活动的Session，可以直接使用：
```bash
# 查询数据
curl -X POST http://localhost:8501/api/sql/execute \
  -H "Content-Type: application/json" \
  -d '{"sql": "SHOW DATABASES"}'
```

---

## 故障排查

### 问题1: curl: (7) Failed to connect to localhost port 8501
**原因**: spark-sql-ui容器没有启动

**解决**:
```bash
# 启动服务
./service_manager.sh restart

# 等待后检查状态
sleep 30
docker compose ps
```

### 问题2: {"success": false, "error": "..."}
**原因**: 配置错误或YARN/HDFS连接失败

**解决**: 查看详细错误日志
```bash
# 查看spark-sql-ui日志
docker logs spark-sql-ui --tail 100
```

### 问题3: Timeout或长时间无响应
**原因**: YARN资源不足或网络问题

**解决**: 降低资源配置
```bash
# 编辑脚本，进一步降低内存
vi create_spark_session_direct.py
# 修改为:
# .config("spark.driver.memory", "256m")
# .config("spark.executor.memory", "256m")
```

---

## 验证Spark Session创建成功

一旦Session创建成功，可以执行以下测试：

### 在交互式Python shell中（方法1）:
```python
# 显示数据库
spark.sql("SHOW DATABASES").show()

# 使用e_commerce数据库
spark.sql("USE e_commerce")

# 查询订单数据
spark.sql("SELECT COUNT(*) as order_count FROM orders").show()

# 查询前10条记录
spark.sql("SELECT * FROM orders LIMIT 10").show()
```

### 使用curl调用API（方法2）:
```bash
# 创建表
curl -X POST http://localhost:8501/api/sql/execute \
  -H "Content-Type: application/json" \
  -d '{"sql": "CREATE TABLE test AS SELECT 1 as id, \"test\" as name"}'

# 查询数据
curl -X POST http://localhost:8501/api/sql/execute \
  -H "Content-Type: application/json" \
  -d '{"sql": "SELECT * FROM test"}'
```

---

## 重要提示

1. **必须启动Docker Desktop**: 这些方法都需要Docker服务运行
2. **等待时间**: 重启服务后，需要等待30-60秒让所有组件就绪
3. **网络问题**: 如果YARN连接失败，检查容器网络
4. **资源限制**: 如果内存不足，进一步降低executor和driver内存
5. **持久化数据**: 表数据将存储在HDFS的 `/user/hive/warehouse` 路径

---

## 下一步计划

当前修复进展：
- ✅ 移除local模式，固定使用YARN
- ✅ 降低内存配置（512m）
- ✅ 修复warehouse目录指向HDFS
- ✅ 添加完整的错误处理和日志
- ✅ 创建手动创建Session的脚本
- ⏳ Docker Desktop启动后验证修复效果
- ⏳ 验证数据持久化到HDFS

一旦Docker Desktop启动，执行：`./service_manager.sh restart`，然后使用本指南中的方法创建Session。
