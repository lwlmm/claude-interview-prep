# Spark SQL Web UI YARN 连接问题 - 完整诊断与修复记录

## 📌 问题概述

**现象**: 容器内的 HDFS 有数据且 Hive 表已建好，通过命令行 `spark-sql` 可以正确查询数据，但通过前端 Spark SQL Web UI 运行的 SQL 无法获取数据。

**根本原因**: Spark SQL UI 容器缺少 `HADOOP_CONF_DIR` 环境变量，导致 Spark 无法正确初始化 YARN 客户端，即使配置了 `spark.master=yarn`，Spark session 也无法真正连接到 YARN 集群和共享的 Hive metastore。

---

## ✅ 已完成的修复

### 修复 1: 添加环境变量到 docker-compose.yml
**文件**: `docker-compose.yml`
**位置**: `services.spark-sql-ui.environment`

```yaml
environment:
  # 原有的...
  # 新增/修改：
  HADOOP_CONF_DIR: /opt/hadoop/etc/hadoop
  YARN_CONF_DIR: /opt/hadoop/etc/hadoop
  HADOOP_HOME: /opt/hadoop
```

**作用**: 在容器运行时设置 Hadoop 配置路径，让 Spark 能找到 YARN 和 HDFS 配置。

---

### 修复 2: 在 Dockerfile 中设置环境变量
**文件**: `Dockerfile.spark-sql-ui`
**位置**: root 用户部分，在切换到 jovyan 之前

```dockerfile
# 设置 Hadoop 环境变量（从这里开始添加）
ENV HADOOP_CONF_DIR=/opt/hadoop/etc/hadoop
ENV YARN_CONF_DIR=/opt/hadoop/etc/hadoop
ENV HADOOP_HOME=/opt/hadoop

# 切换到 jovyan 用户
USER jovyan
```

**作用**: 确保环境变量在镜像构建时就设置好，避免运行时环境变量缺失。

---

### 修复 3: 优化 Spark 配置
**文件**: `spark_sql_ui.py`
**位置**: `DEFAULT_SPARK_CONFIG` 字典

```python
DEFAULT_SPARK_CONFIG = {
    'spark.app.name': 'Spark SQL UI',
    'spark.master': 'yarn',
    'spark.deploy.mode': 'client',  # 新增
    'spark.sql.catalogImplementation': 'hive',

    # YARN 配置
    'spark.hadoop.yarn.resourcemanager.hostname': 'resourcemanager',
    'spark.hadoop.yarn.resourcemanager.address': 'resourcemanager:8032',
    'spark.hadoop.yarn.resourcemanager.scheduler.address': 'resourcemanager:8030',

    # HDFS 配置
    'spark.hadoop.fs.defaultFS': 'hdfs://namenode:9000',

    # Hive 和 Metastore 配置（统一使用 spark.hadoop 前缀）
    'spark.hadoop.hive.metastore.warehouse.dir': '/home/jovyan/warehouse',
    'spark.sql.warehouse.dir': '/home/jovyan/warehouse',
    'spark.hadoop.javax.jdo.option.ConnectionURL': 'jdbc:derby:;databaseName=/home/jovyan/metastore/metastore_db;create=true',
    'spark.hadoop.javax.jdo.option.ConnectionDriverName': 'org.apache.derby.jdbc.EmbeddedDriver',
    'spark.hadoop.hive.metastore.schema.verification': 'false',
    'spark.hadoop.datanucleus.schema.autoCreateAll': 'true',

    # 注释掉 eventLog（需要 spark-logs 目录）
    # 'spark.eventLog.enabled': 'true',
    # 'spark.eventLog.dir': 'hdfs://namenode:9000/spark-logs',

    # Resource 配置...
}
```

**作用**: 统一配置格式，添加必要的 YARN 连接参数，暂时禁用 eventLog 避免 HDFS 目录问题。

---

## 🔍 当前状态检查清单

### 服务状态
```bash
# 检查所有容器状态
./service_manager.sh status

# 应该看到：
# - resourcemanager: Up (healthy)
# - spark-sql-ui: Up (healthy)
# - namenode: Up (healthy)
# - datanode: Up (healthy)
```

### 环境变量验证
```bash
# 检查 spark-sql-ui 容器中的环境变量
docker exec spark-sql-ui env | grep -E '(HADOOP|YARN|CONF)'

# 应该输出：
# HADOOP_CONF_DIR=/opt/hadoop/etc/hadoop
# YARN_CONF_DIR=/opt/hadoop/etc/hadoop
# HADOOP_HOME=/opt/hadoop
```

### YARN 集群访问
```bash
# 测试容器能否访问 YARN
docker exec spark-sql-ui curl -s http://resourcemanager:8088/cluster | grep -i "ResourceManager"

# 应该返回 YARN ResourceManager 页面内容
```

### Spark Session 测试
```bash
# 在 spark-sql-ui 容器中测试 Spark Session
docker exec -w /app -e PYTHONPATH="/usr/local/spark/python:/usr/local/spark/python/lib/py4j-0.10.9.7-src.zip" spark-sql-ui python3 -c "
from pyspark.sql import SparkSession
spark = SparkSession.builder.appName('Test').config('spark.master','yarn').getOrCreate()
print('✓ Spark Master:', spark.sparkContext.master)  # 应该输出: yarn
spark.stop()
"
```

### Web UI API 测试
```bash
# 创建 Spark Session
export no_proxy=localhost,127.0.0.1
curl -X POST http://localhost:8501/api/spark/create \
  -H "Content-Type: application/json" \
  -d '{"config":{}}' | python3 -m json.tool

# 应该返回 success: true 和 session_id
```

---

## 🎯 关键代码文件详解

### 1. docker-compose.yml
**路径**: `/Users/mattyu/local_analysis/docker-compose.yml`
**关键部分**:
- **Lines 102-143**: spark-sql-ui 服务配置
- **Lines 109-124**: 环境变量配置（HADOOP_CONF_DIR 等）
- **Lines 131-135**: Hadoop 配置文件挂载

**检查要点**: ✅ 已修复 - 确保 HADOOP_CONF_DIR, YARN_CONF_DIR, HADOOP_HOME 已设置

---

### 2. Dockerfile.spark-sql-ui
**路径**: `/Users/mattyu/local_analysis/Dockerfile.spark-sql-ui`
**关键部分**:
- **Lines 13-16**: ENV 指令设置 Hadoop 环境变量
- **Line 32**: CMD 启动命令，设置 PYTHONPATH

**检查要点**: ✅ 已修复 - 确保 ENV 指令在 USER jovyan 之前

---

### 3. spark_sql_ui.py
**路径**: `/Users/mattyu/local_analysis/spark_sql_ui.py`
**关键部分**:
- **Lines 22-48**: DEFAULT_SPARK_CONFIG 配置字典
- **Lines 24**: spark.master = 'yarn'
- **Lines 28-30**: YARN resourcemanager 配置
- **Lines 33-42**: Hive metastore 配置

**检查要点**: ✅ 已修复 - 配置使用 spark.hadoop.* 前缀，deploy.mode=client 已添加

---

### 4. hadoop-config/ 目录
**路径**: `/Users/mattyu/local_analysis/hadoop-config/`
**关键文件**:
- **core-site.xml**: HDFS 配置 (fs.defaultFS)
- **yarn-site.xml**: YARN 配置 (resourcemanager.address)
- **hdfs-site.xml**: HDFS 详细配置
- **mapred-site.xml**: MapReduce 配置

**检查要点**: ✅ 配置文件存在且正确挂载到容器

---

### 5. spark_sql_ui.py (Session 管理)
**路径**: `/Users/mattyu/local_analysis/spark_sql_ui.py`
**关键部分**:
- **Lines 51-57**: SessionManager 类
- **Lines 175-191**: create_spark_session 函数
- **Lines 270-280**: SparkSession 创建逻辑

 **检查要点**  : 确保创建 SparkSession 时使用 DEFAULT_SPARK_CONFIG

---

### 6. 数据持久化目录
**路径**:
- `./warehouse/` → 容器: `/home/jovyan/warehouse`
- `./metastore/` → 容器: `/home/jovyan/metastore`
- `./data/` → 容器: `/data`

**检查要点**: ✅ 确保目录存在且有正确权限

---

## 🐛 仍可能存在的问题

### 问题 1: Metastore 不共享
**症状**: Web UI 看不到 e_commerce 数据库，但命令行可以看到
**原因**: metastore 路径不一致或 Derby 数据库锁定

**检查方法**:
```bash
# 在两个容器中都检查
docker exec pyspark-interview-prep ls -la /home/jovyan/metastore/
docker exec spark-sql-ui ls -la /home/jovyan/metastore/

# 应该看到相同的 metastore_db 目录
```

**解决方案**:
如果路径不同，检查 docker-compose.yml 中的 volumes 挂载是否一致。

---

### 问题 2: HDFS 权限问题
**症状**: 可以创建 Spark Session，但查询时报 HDFS 权限错误
**原因**: HDFS 中的 warehouse 目录权限不正确

**检查方法**:
```bash
# 在 pyspark-interview-prep 容器中
docker exec pyspark-interview-prep hadoop fs -ls /user/hive/warehouse
```

**解决方案**:
```bash
docker exec pyspark-interview-prep hadoop fs -chmod -R 755 /user/hive/warehouse
docker exec pyspark-interview-prep hadoop fs -chown -R jovyan /user/hive/warehouse
```

---

### 问题 3: Spark UI 容器无法连接 YARN
**症状**: Spark Session 创建失败，报错连接不到 ResourceManager
**原因**: 网络问题或 YARN 配置错误

**检查方法**:
```bash
# 检查容器能否 ping resourcemanager
docker exec spark-sql-ui ping -c 3 resourcemanager

# 检查容器能否访问 YARN 端口
docker exec spark-sql-ui nc -zv resourcemanager 8032
```

**解决方案**:
检查 docker-compose.yml 中的 depends_on 和网络配置。

---

### 问题 4: Python 环境问题
**症状**: Web UI 中无法导入 pyspark
**原因**: PYTHONPATH 未正确设置

**检查方法**:
```bash
docker exec spark-sql-ui sh -c 'PYTHONPATH="${SPARK_HOME}/python:${SPARK_HOME}/python/lib/py4j-0.10.9.7-src.zip" python3 -c "from pyspark.sql import SparkSession; print("OK")"'
```

**解决方案**:
确保 Dockerfile 中的 CMD 命令设置了 PYTHONPATH。

---

## 🚀 高级调试方法

### 查看 Spark SQL UI 容器日志
```bash
docker logs spark-sql-ui --tail 100
```

### 查看 ResourceManager 日志
```bash
docker logs resourcemanager --tail 100
```

### 进入 spark-sql-ui 容器交互式调试
```bash
docker exec -it spark-sql-ui bash

# 在容器内测试
export PYTHONPATH="${SPARK_HOME}/python:${SPARK_HOME}/python/lib/py4j-0.10.9.7-src.zip"
python3 -c "
from pyspark.sql import SparkSession
spark = SparkSession.builder.appName('Debug').config('spark.master','yarn').getOrCreate()
print('Master:', spark.sparkContext.master)
spark.sql('SHOW DATABASES').show()
spark.stop()
"
```

### 查看 Hive metastore 数据库
```bash
# 检查 metastore 数据库是否存在
docker exec spark-sql-ui ls -la /home/jovyan/metastore/metastore_db/

# 如果有 derby 工具，可以连接查看
# docker exec spark-sql-ui java -cp /usr/local/spark/jars/derby-*.jar org.apache.derby.tools.ij
```

---

## 📝 验证数据一致性

### 命令行查询（基准）
```bash
docker exec pyspark-interview-prep spark-sql --database e_commerce -e "SELECT COUNT(*) FROM orders"
# 期望输出: 100001
```

### Web UI 查询
1. 访问 http://localhost:8501
2. 创建 Spark Session
3. 执行: `USE e_commerce`
4. 执行: `SELECT COUNT(*) FROM orders`
5. 期望输出: 100001（与命令行一致）

### 如果结果不一致
- 检查 metastore 是否共享（两个容器是否使用同一个 metastore 目录）
- 检查 HDFS 数据是否可访问（权限、网络）
- 检查 Spark session 是否真的使用 YARN 模式（spark.sparkContext.master 应该返回 'yarn'）

---

## 🎉 成功标准

当以下所有检查都通过时，说明问题已完全解决：

1. ✅ **环境变量**: `docker exec spark-sql-ui env | grep HADOOP_CONF_DIR` 有输出
2. ✅ **YARN 访问**: `docker exec spark-sql-ui curl -s http://resourcemanager:8088` 返回内容
3. ✅ **Spark Session**: Web UI 可以成功创建 Spark Session（success: true）
4. ✅ **YARN 模式**: Spark Master 显示为 'yarn' 而不是 'local[*]'
5. ✅ **数据访问**: Web UI 可以查询到 e_commerce 数据库和表
6. ✅ **结果一致**: Web UI 查询结果与命令行 spark-sql 结果一致

---

## 📚 相关文档

- `SPARK_YARN_FIX.md` - YARN 问题修复尝试记录
- `DEV_LOG.md` - 开发日志，包含 v2.2.0 版本的修复记录
- `CLAUDE.md` - 项目整体架构和使用说明
- `hive_ddl_examples.sql` - Hive DDL 示例
- `hive_load_commands.sql` - 数据加载命令

---

**最后更新**: 2026-03-02
**状态**: ✅ HADOOP_CONF_DIR 问题已修复，待验证完整数据访问流程
