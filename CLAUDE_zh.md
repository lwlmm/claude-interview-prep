# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## 项目概述 (Project Overview)

这是一个为数据工程师设计的 PySpark 数据分析面试练习平台。它提供基于 Docker 的环境，包含 Jupyter Notebook、支持 Hive 的 PySpark、完整的 Hadoop 集群，以及全新的 Spark SQL Web UI，用于练习常见的面试题目。

This is a PySpark data analysis interview practice platform designed for data engineers. It provides a Docker-based environment with Jupyter Notebook, PySpark with Hive support, a complete Hadoop cluster, and a brand new Spark SQL Web UI for practicing common interview questions.

## 关键命令

### 启动环境
```bash
# 生成模拟数据（如果尚不存在）
python data_generator.py

# 启动 Jupyter 的 PySpark 容器
docker-compose up -d

# 查看日志
docker-compose logs -f

# 停止环境
docker-compose down
```

### 访问服务
- **Spark SQL Web UI**: http://localhost:8501 (主要操作界面)
- **Jupyter Notebook**: http://localhost:8888 (复杂分析)
- **Spark UI**: http://localhost:4040 (运行 Spark 任务时)
- **HDFS NameNode UI**: http://localhost:9870 (Hadoop 文件系统)
- **YARN UI**: http://localhost:8088 (集群资源管理)
- **Spark History Server**: http://localhost:18080 (历史任务)

### 辅助脚本
```bash
# 使用辅助脚本管理服务
./service_manager.sh start    # 启动服务
./service_manager.sh stop     # 优雅停止服务
./service_manager.sh restart  # 重启服务
./service_manager.sh status   # 检查服务状态
./service_manager.sh logs     # 查看日志
./service_manager.sh persist  # 检查数据持久化状态
./service_manager.sh down     # 停止并移除容器（数据保留）

# 如果无法访问 Docker Hub，请使用代理脚本
./pull_with_proxy.sh          # 通过代理拉取镜像 (http://192.168.8.11:7890)
```

## 架构与设计

### Docker 容器栈
- **Hadoop NameNode**: `bde2020/hadoop-namenode` (HDFS NameNode)
- **Hadoop DataNode**: `bde2020/hadoop-datanode` (HDFS DataNode)
- **YARN ResourceManager**: `bde2020/hadoop-resourcemanager` (YARN RM)
- **YARN NodeManager**: `bde2020/hadoop-nodemanager` (YARN NM)
- **Spark History Server**: `bde2020/spark-history-server` (Spark History)
- **PySpark Notebook**: `jupyter/pyspark-notebook:latest` (Spark 3.5 + Hive + Jupyter)
- **Spark SQL UI**: Custom Flask app (Spark Session 管理 + SQL 查询)

### Data Persistence Strategy (数据持久化策略)
所有关键数据通过卷挂载持久化到本地目录：
- `./data/` → `/data` 和 `/home/jovyan/data/` (CSV 数据和 HDFS 数据)
- `./warehouse/` → `/home/jovyan/warehouse/` (Hive 表数据)
- `./metastore/` → `/home/jovyan/metastore/` (Derby metastore)
- `./notebooks/` → `/home/jovyan/work/` (Jupyter 笔记本)
- `./spark-events/` → `/spark-events` (Spark 事件日志)
- `./hadoop/` → Hadoop HDFS 数据目录

这确保了 Hive 表、HDFS 数据和 Spark 历史记录在容器重启后仍然存在。

### 数据持久化策略
所有关键数据通过卷挂载持久化到本地目录：
- `./data/` → `/home/jovyan/data/` （CSV 源数据）
- `./warehouse/` → `/home/jovyan/warehouse/` （Hive 表数据）
- `./metastore/` → `/home/jovyan/metastore/` （Derby metastore）
- `./notebooks/` → `/home/jovyan/work/` （Jupyter 笔记本）

这确保了 Hive 表和分区在容器重启后仍然存在。

### Docker 注册表配置
项目默认使用 Docker Hub (`jupyter/pyspark-notebook:latest`)。如果遇到网络连接问题：

**选项 1：使用代理访问 Docker Hub**
```bash
# 运行代理脚本（配置为 http://192.168.8.11:7890）
./pull_with_proxy.sh

# 然后正常启动服务
docker-compose up -d
```

**选项 2：切换到阿里云注册表**
编辑 `docker-compose.yml` 第 5 行：
```yaml
# 修改前:
image: jupyter/pyspark-notebook:latest

# 修改后:
image: registry.cn-hangzhou.aliyuncs.com/jupyter/pyspark-notebook:latest
```

**重要**: 切换注册表时，确保镜像版本兼容并相应更新 Claude Code 设置。

### 生成的数据集
运行 `data_generator.py` 会在 `./data/` 中创建三个 CSV 文件：
1. **orders.csv**: 100,000 行电商订单数据（2024年1月-3月）
2. **user_behavior.csv**: 1,000,000 行用户行为数据
3. **products.csv**: 1,000 行商品目录数据

每个 CSV 包含中文字段名和真实的电商值（金额、类别、状态）。

### Spark SQL Web UI 功能特性

**多语句 SQL 执行** (v2.2.1+):
- 支持在编辑器中输入多条 SQL 语句，用分号(;)分隔
- 系统会自动识别并**顺序执行**每条语句
- 每条语句生成独立的结果标签页
- 单条语句失败不影响后续语句执行
- 实时显示执行进度 (1/n, 2/n, ...)

**使用示例**:
```sql
SHOW DATABASES;
USE e_commerce;
SHOW TABLES;
SELECT COUNT(*) FROM orders;
SELECT * FROM orders LIMIT 10;
```

### 关键 Spark 配置
- `spark.sql.catalogImplementation=hive` - 启用 Hive 支持
- `javax.jdo.option.ConnectionURL=jdbc:derby:;databaseName=/home/jovyan/metastore/metastore_db;create=true` - Derby 连接字符串
- `hive.metastore.schema.verification=false` - 自动创建 metastore 模式
- `datanucleus.schema.autoCreateAll=true` - 自动创建所需表

## 开发指南

### 添加新示例
在 Jupyter notebook 中创建新示例时：
1. 遵循现有结构：Hive DDL → 数据加载 → Spark SQL 查询 → 性能优化
2. 使用预生成的数据集以确保可重现性
3. 在相关处同时包含 Spark SQL 和 PySpark DataFrame API 示例
4. 对于复杂查询，使用 CTE (WITH 子句) 提高可读性
5. 讨论性能时，使用 `.explain()` 展示执行计划

### 数据生成器修改
数据生成器使用固定的随机种子以确保可重现性。关键参数：
- `NUM_ORDERS = 100_000`
- `NUM_USER_BEHAVIORS = 1_000_000`
- `NUM_PRODUCTS = 1000`
- `NUM_USERS = 10_000`
- 日期范围: 2024-01-01 到 2024-03-31

修改生成器时，保持分区列 (`dt`) 格式为 `YYYY-MM-DD` 以匹配 Hive 分区期望。

### 代码库中常见的面试模式
笔记本示例涵盖这些高频面试主题：
- **窗口函数**: ROW_NUMBER、RANK、LAG/LEAD、NTILE 用于用户排名和环比分析
- **复杂聚合**: 多级 GROUP BY 与多个聚合函数
- **CTE**: 使用 WITH 子句进行逐步查询构建
- **UDF**: Python UDF 用于自定义业务逻辑（用户级别分类）
- **性能优化**: 缓存/持久化、广播连接、分区裁剪
- **日期操作**: DATEDIFF、日期运算用于留存和同期群分析

## 常见问题与解决方案

### Spark UI 无法访问 (HTTP 502)
Spark UI 仅在创建 SparkSession 且作业运行时才会启动。要访问它：
1. 在 Jupyter 中运行创建 SparkSession 的 Spark 代码
2. 执行 Spark 操作（例如 `df.show()`、`spark.sql("SELECT 1").collect()`）
3. Spark UI 在 http://localhost:4040 可用
4. 只要 Spark 上下文处于活动状态，UI 就保持可访问

### NameError: name 'spark' is not defined
尝试在初始化前使用 `spark` 时会发生此错误。始终先运行以下代码：
```python
from pyspark.sql import SparkSession

spark = SparkSession.builder \
    .appName("Practice") \
    .enableHiveSupport() \
    .getOrCreate()
```

### Derby 数据库连接错误
如果看到 "Failed to start database" 错误：
- 检查 metastore 目录权限：`chmod 777 metastore/`
- 如果问题仍然存在，停止容器并删除 metastore：`rm -rf metastore/*`
- 重启容器：`docker-compose up -d`
- Metastore 将自动重新创建

## 验证清单

进行更改后，请验证：
1. 容器成功启动：`docker-compose up -d`（日志中无错误）
2. 可通过 localhost:8888 访问 Jupyter
3. 可以无错误创建 SparkSession
4. 可以创建 Hive 数据库：`spark.sql("CREATE DATABASE test")`
5. 可以从 `/home/jovyan/data/` 读取生成的 CSV 文件
6. 可以创建分区表并插入数据
7. 表在容器重启后仍然存在（检查 `./metastore/metastore_db/`）
8. Spark SQL 窗口函数无错误执行
9. UDF 注册正常工作
10. 运行 Spark 代码后可访问 Spark UI

## 🔧 服务管理命令

### 使用服务管理脚本（推荐）

项目提供了便捷的服务管理脚本，无需记住复杂的 Docker 命令：

```bash
# 启动所有服务（自动检查端口、创建数据目录）
./service_manager.sh start

# 停止服务（保留数据和容器配置）
./service_manager.sh stop

# 重启所有服务
./service_manager.sh restart

# 重启特定服务（如 spark-sql-ui）
docker-compose restart spark-sql-ui

# 查看服务状态
docker-compose ps

# 查看实时日志
docker-compose logs -f spark-sql-ui

# 停止并移除容器（数据会保留在本地目录）
./service_manager.sh down
```

### 原生 Docker Compose 命令（备用）

如果不使用管理脚本，也可以使用原生 Docker Compose 命令：

```bash
# 启动服务
docker-compose up -d

# 查看日志
docker-compose logs -f

# 停止服务并保持容器
docker-compose stop

# 停止服务并移除容器
docker-compose down

# 重启特定服务
docker-compose restart spark-sql-ui

# 重启所有服务
docker-compose restart

# 进入容器调试
docker exec -it pyspark-interview-prep bash

# 停止并清理所有数据（谨慎使用！）
docker-compose down -v
rm -rf data warehouse metastore notebooks
```
