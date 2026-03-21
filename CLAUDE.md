# CLAUDE.md - PySpark 数据分析面试练习平台

## 📋 项目概述

这是一个基于 Docker 的 PySpark 数据分析面试准备平台，专为数据工程师设计。平台集成了完整的 Hadoop 生态（HDFS + YARN）、Spark 3.5、Hive 支持、Jupyter Notebook 和 Spark SQL Web UI，提供模拟电商数据集和常见面试题练习。

**核心特性：**
- 完整的 Hadoop + Spark 集群环境
- 图形化 SQL 查询界面（Spark SQL Web UI）
- 交互式 Jupyter Notebook
- 自动化数据生成和加载
- 面试题示例和最佳实践
- 完整的数据持久化方案

---

## 🏗️ 系统架构

### 1. Hadoop 集群层（存储与调度）

#### 1.1 NameNode (HDFS 主节点)
- **服务名称**: `namenode`
- **容器名称**: `namenode`
- **镜像**: `bde2020/hadoop-namenode:2.0.0-hadoop3.2.1-java8`
- **端口**: `9870` (Web UI)
- **功能**: HDFS 命名空间管理、文件元数据存储、DataNode 管理
- **数据持久化**: `./hadoop/dfs/name/`
- **访问地址**: http://localhost:9870
- **环境依赖**: 无（服务起点）

#### 1.2 DataNode (HDFS 数据节点)
- **服务名称**: `datanode`
- **容器名称**: `datanode`
- **镜像**: `bde2020/hadoop-datanode:2.0.0-hadoop3.2.1-java8`
- **端口**: `9864` (DataNode UI)
- **功能**: 实际数据块存储、心跳检测、数据复制
- **数据持久化**: `./hadoop/dfs/data/`
- **环境依赖**: `namenode:9870`

#### 1.3 ResourceManager (YARN 资源管理器)
- **服务名称**: `resourcemanager`
- **容器名称**: `resourcemanager`
- **镜像**: `bde2020/hadoop-resourcemanager:2.0.0-hadoop3.2.1-java8`
- **端口**: `8088` (YARN UI)
- **功能**: 集群资源调度、作业队列管理、ApplicationMaster 生命周期管理
- **网络配置**: `172.18.0.2`（固定 IP，避免 hostname 解析问题）
- **环境依赖**: `namenode:9870`
- **访问地址**: http://localhost:8088
- **已知问题**: 会触发 NameNode SafeMode，影响 YARN 稳定性

#### 1.4 NodeManager (YARN 节点管理器)
- **服务名称**: `nodemanager`
- **容器名称**: `nodemanager`
- **镜像**: `bde2020/hadoop-nodemanager:2.0.0-hadoop3.2.1-java8`
- **端口**: `8042` (NodeManager UI)
- **功能**: 单个节点资源管理、Container 生命周期管理、日志收集
- **环境依赖**: `resourcemanager:8088`

### 2. Spark 计算层

#### 2.1 PySpark Jupyter (交互式开发环境)
- **服务名称**: `pyspark-notebook`
- **容器名称**: `pyspark-interview-prep`
- **镜像**: `jupyter/pyspark-notebook:latest` (Spark 3.5 + Hive)
- **端口**: `8888` (Jupyter), `4040` (Spark UI)
- **功能特征**:
  - 交互式 Notebook 开发环境
  - 支持 PySpark API 和 Spark SQL
  - 预装常见数据科学库（pandas, numpy, matplotlib 等）
  - 支持 Hive 元数据操作
  - 可访问 HDFS 文件系统
- **数据持久化**:
  - `./notebooks/` → `/home/jovyan/work/` (Jupyter 工作目录)
  - `./data/` → `/home/jovyan/data/` (源数据)
  - `./warehouse/` → `/home/jovyan/warehouse/` (Hive 数据)
  - `./metastore/` → `/home/jovyan/metastore/` (元数据)
  - `./hadoop.env` → `/opt/hadoop/etc/hadoop/hadoop-env.sh`
- **关键配置**:
  ```yaml
  SPARK_OPTS:
    - spark.sql.catalogImplementation=hive
    - spark.hadoop.hive.metastore.warehouse.dir=hdfs://namenode:9000/user/hive/warehouse
    - spark.hadoop.fs.defaultFS=hdfs://namenode:9000
    - spark.hadoop.yarn.resourcemanager.address=resourcemanager:8032
  ```
- **使用场景**: 复杂数据处理、机器学习、可视化、UDF 开发

#### 2.2 Spark SQL Web UI (图形化查询界面)
- **服务名称**: `spark-sql-ui`
- **容器名称**: `spark-sql-ui`
- **Dockerfile**: `Dockerfile.spark-sql-ui`
- **端口**: `8501` (Web UI)
- **功能特征**:
  - 浏览器内可视化管理 Spark Session
  - Ad-hoc SQL 查询和结果展示
  - 实时表浏览器和 Schema 查看
  - 查询历史记录管理
  - 一键访问各类监控 UI
- **数据持久化**:
  - `./spark_sql_ui.py` → `/app/spark_sql_ui.py`
  - `./templates/` → `/app/templates`
  - 共享 metastore、warehouse 数据
- **关键配置**:
  - 默认使用 YARN 模式（`spark.master=yarn`）
  - 固定 ResourceManager 地址 `172.18.0.2`
  - Hive Metastore 共享配置
- **使用场景**: 快速 SQL 查询、会话管理、简单数据分析

#### 2.3 Spark UI (作业监控)
- **服务**: 嵌入在 Spark Driver 中
- **端口**: `4040` (Web UI)
- **访问条件**: SparkSession 启动且运行至少一个 Action
- **功能**: Stage/Task 监控、执行计划、数据倾斜检查、性能分析
- **访问地址**: http://localhost:4040

### 3. 数据管理层

#### 3.1 Hive Metastore (元数据服务)
- **实现**: Apache Derby (嵌入式数据库)
- **位置**: `./metastore/metastore_db/` (本地持久化)
- **共享性**: Jupyter 和 Web UI 通过相同路径访问
- **功能**:
  - 存储表结构、分区信息
  - 管理表生命周期（CREATE/DROP/ALTER）
  - 权限和访问控制
  - Schema 版本管理
- **关键配置**:
  ```properties
  javax.jdo.option.ConnectionURL=jdbc:derby:;databaseName=/home/jovyan/metastore/metastore_db;create=true
  hive.metastore.schema.verification=false
  datanucleus.schema.autoCreateAll=true
  ```

#### 3.2 HDFS (分布式文件系统)
- **Name**: `hdfs://namenode:9000`
- **数据目录**: `./hadoop/`
  - `dfs/name/` - NameNode 元数据
  - `dfs/data/` - DataNode 数据块
- **功能**:
  - 分布式存储 CSV 源数据
  - 存储 Hive warehouse 数据（ORC 格式）
  - 数据冗余和容错
- **访问方式**:
  - Web UI: http://localhost:9870
  - 命令行: `hdfs dfs -ls /`
  - Spark/PySpark: `spark.read.parquet("hdfs://namenode:9000/path")`

#### 3.3 Local Warehouse (本地数据仓库)
- **位置**: `./warehouse/` (本地持久化)
- **映射路径**: `/home/jovyan/warehouse/`
- **用途**: 备用存储位置，本地文件系统访问
- **建议**: 使用 HDFS 作为主存储位置

### 4. 数据生成与处理层

#### 4.1 Data Generator (数据生成器)
- **文件**: `data_generator.py`
- **输出目录**: `./data/`
  - `orders.csv` (100,000 条订单数据)
  - `user_behavior.csv` (1,000,000 条行为数据)
  - `products.csv` (1,000 条商品数据)
- **数据特征**:
  - 时间范围: 2024-01-01 至 2024-03-31
  - 用户数量: 10,000 (user_id: 1-10000)
  - 分区列: `dt` (YYYY-MM-DD 格式)
- **配置参数**:
  ```python
  NUM_ORDERS = 100_000
  NUM_USER_BEHAVIORS = 1_000_000
  NUM_PRODUCTS = 1000
  NUM_USERS = 10_000
  ```

#### 4.2 Hive DDL Templates (建表模板)
- **文件**: `hive_ddl_examples.sql`
- **功能**:
  - TEXTFILE 格式建表语句（直接映射 CSV）
  - ORC 格式优化表（压缩、索引）
  - 分区表设计（按天分区）
  - 常用分析视图（daily_orders、user_behavior、categories）
- **使用方式**: 在 Spark SQL Web UI 或 Jupyter 中直接执行

#### 4.3 Data Load Scripts (数据加载脚本)
- **文件**: `hive_load_commands.sql`
- **提供三种加载方式**:
  1. **LOAD DATA LOCAL INPATH** - 直接加载本地文件
  2. **CREATE TABLE USING CSV** - 直接读取 CSV
  3. **分区表加载** - 创建临时视图并写入分区表（推荐）
- **最佳实践**: 使用分区表 + ORC 格式 + MSCK REPAIR

### 5. 前端与界面层

#### 5.1 Web UI Templates (HTML 模板)
- **目录**: `./templates/`
- **文件列表**:
  - `index.html` - 主仪表板，显示所有服务链接
  - `spark_session.html` - Spark Session 创建/管理页面
  - `sql_query_v2.html` - SQL 查询界面（代码编辑器、表浏览器、结果展示）
  - `error.html` - 错误提示页面
- **技术栈**: HTML5, Bootstrap, jQuery, CodeMirror (SQL 编辑器)
- **功能特征**:
  - 实时 Spark Session 状态
  - 语法高亮和 SQL 格式化
  - 表浏览器树形结构
  - 分页结果展示（限制 1000 行）

#### 5.2 Static Assets (静态资源)
- **位置**: 嵌入在 templates 中（CDN 方式加载）
- **Bootstrap**: UI 框架
- **CodeMirror**: SQL 代码编辑器
- **Font Awesome**: 图标库
- **jQuery**: DOM 操作和 Ajax

### 6. 服务管理工具

#### 6.1 Service Manager (服务管理脚本)
- **文件**: `service_manager.sh`
- **命令**: `start|stop|restart|status|logs|down|persist`
- **功能**:
  - 一键启动/停止所有服务
  - 查看实时日志
  - 检查数据持久化状态
  - 端口占用检查
  - 自动创建数据目录
- **推荐用法**: `./service_manager.sh start` (开发环境首选)

#### 6.2 Docker Proxy (镜像代理)
- **文件**: `pull_with_proxy.sh`
- **功能**: 通过代理拉取 Docker Hub 镜像
- **代理地址**: `http://192.168.8.11:7890`
- **使用场景**: Docker Hub 网络不通时备用

#### 6.3 YARN Container Restart (故障恢复)
- **文件**: `RESTART_YARN_CONTAINERS.sh`
- **功能**: 强制重启 YARN 和 NameNode 容器
- **用途**: 解决 ResourceManager 退出问题和 SafeMode 循环

---

## 🚀 从零开始启动指南

### 服务启动顺序说明

本项目的容器有明确的启动依赖关系，需要按正确顺序启动以避免端口和资源冲突：

**启动顺序：**
1. **Hadoop 核心服务**（先启动）
   - namenode（端口 9870）
   - datanode（端口 9864）
   - resourcemanager（端口 8088）

2. **等待30秒**（让 Hadoop 服务完全就绪）

3. **依赖服务**（后启动）
   - nodemanager
   - pyspark-interview-prep（端口 8888/4040）
   - spark-sql-ui（端口 8501）

**为何需要分阶段启动：**
- Hadoop 的 NameNode 需要初始化 HDFS
- ResourceManager 会触发 SafeMode，需要时间来稳定
- Spark 容器需要等待 YARN 和 HDFS 就绪才能正常连接
- 避免端口占用的竞争条件

### 步骤 1: 环境准备（新电脑）

#### 1.1 安装 Docker Desktop

**macOS:**
```bash
# 使用 Homebrew
brew install --cask docker

# 或下载安装包
# https://www.docker.com/products/docker-desktop
```

**Linux (Ubuntu):**
```bash
# 更新包索引
sudo apt-get update

# 安装依赖
sudo apt-get install \
    apt-transport-https \
    ca-certificates \
    curl \
    gnupg \
    lsof

# 添加 Docker 官方 GPG 密钥
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg

# 设置稳定版仓库
echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/ubuntu \
  $(lsb_release -cs) stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

# 安装 Docker Engine
sudo apt-get update
sudo apt-get install docker-ce docker-ce-cli containerd.io docker-compose-plugin

# 启动 Docker
sudo systemctl start docker
sudo systemctl enable docker

# 验证安装
docker --version
docker compose version
```

**Windows:**
- 下载 Docker Desktop for Windows
- 启用 WSL 2 后端
- 安装完成后验证：`docker --version`

#### 1.2 验证系统资源

```bash
# 检查可用内存（至少 8GB 推荐）
free -h  # Linux
# 或使用活动监视器（macOS）

# 检查 Docker Desktop 资源设置
# Settings → Resources → Memory: 至少 8GB
```

#### 1.3 克隆项目代码

```bash
# 创建项目目录
mkdir -p ~/projects
cd ~/projects

# 克隆项目（如果是从 Git 仓库）
git clone <repository-url> pyspark-interview-prep
cd pyspark-interview-prep

# 如果已有项目文件，直接解压到该目录
```

#### 1.4 检查项目文件完整性

```bash
# 进入项目根目录
cd pyspark-interview-prep

# 验证关键文件存在
ls -lh docker-compose.yml data_generator.py service_manager.sh spark_sql_ui.py

# 验证目录结构
for dir in data warehouse metastore notebooks hadoop hadoop-config; do
    mkdir -p $dir
done

# 设置脚本权限
chmod +x *.sh
```

---

### 步骤 2: 一键启动所有服务

#### 2.1 使用服务管理脚本（推荐）

```bash
# 启动所有服务（自动检查端口、创建数据目录）
./service_manager.sh start

# 预期输出：
# 启动 PySpark 服务...
# Container namenode  Starting...
# Container datanode  Starting...
# Container resourcemanager  Starting...
# Container nodemanager  Starting...
# Container pyspark-interview-prep  Starting...
# Container spark-sql-ui  Starting...
# NAME                IMAGE                          STATUS         PORTS
# namenode            bde2020/hadoop-namenode        Up 10 seconds  0.0.0.0:9870->9870
# datanode            bde2020/hadoop-datanode        Up 10 seconds  0.0.0.0:9864->9864
# resourcemanager     bde2020/hadoop-resourcemanager Up 10 seconds  0.0.0.0:8088->8088
# nodemanager         bde2020/hadoop-nodemanager     Up 10 seconds  0.0.0.0:8042->8042
# pyspark-interview-prep jupyter/pyspark-notebook    Up 5 seconds   0.0.0.0:8888->8888, 0.0.0.0:4040->4040
# spark-sql-ui        local-build-image              Up 5 seconds   0.0.0.0:8501->8501
#
# 访问地址:
#   Jupyter: http://localhost:8888
#   Spark UI: http://localhost:4040
#   Spark SQL Web UI: http://localhost:8501
#   HDFS UI: http://localhost:9870
#   YARN UI: http://localhost:8088
```

**常见问题处理：**

```bash
# 如果端口被占用，查找并关闭占用进程
lsof -i :8888  # Jupyter
lsof -i :8501  # Spark SQL Web UI
lsof -i :9870  # HDFS
lsof -i :8088  # YARN

# 或使用不同的端口（修改 docker-compose.yml）
# ports:
#   - "8889:8888"  # 外部:内部

# 如果镜像下载失败，使用代理
./pull_with_proxy.sh
./service_manager.sh start

# 如果容器启动失败，查看日志
./service_manager.sh logs
# 或查看特定服务日志
docker-compose logs -f namenode
docker-compose logs -f resourcemanager
```

#### 2.2 等待服务就绪

通常需要 1-2 分钟让所有服务完全启动：

```bash
# 监控容器状态
docker-compose ps

# 持续监控日志直到稳定
./service_manager.sh logs

# 预期达到的 READY 状态
# namenode         Up (healthy)   9870/tcp
# datanode         Up (healthy)   9864/tcp
# resourcemanager  Up             8088/tcp
# nodemanager      Up             8042/tcp
# pyspark-interview-prep Up       8888/tcp, 4040/tcp
# spark-sql-ui     Up             8501/tcp
```

---

### 步骤 3: 生成模拟数据

#### 3.1 生成 CSV 数据文件

```bash
# 在项目根目录运行数据生成器
python data_generator.py

# 预期输出：
# 开始生成模拟数据...
# ==================================================
# 生成 100000 条订单数据...
# 订单数据已保存到 ./data/orders.csv
#
# 生成 1000000 条用户行为数据...
# 用户行为数据已保存到 ./data/user_behavior.csv
#
# 生成 1000 条商品数据...
# 商品数据已保存到 ./data/products.csv
#
# ==================================================
# 数据生成完成！
# 数据文件保存在 /Users/mattyu/projects/pyspark-interview-prep/data 目录下
#
# 文件清单：
#   - orders.csv: 8.45 MB
#   - user_behavior.csv: 34.21 MB
#   - products.csv: 45.12 KB
```

**验证生成的文件：**

```bash
# 检查文件是否存在和大小
ls -lh data/
# -rw-r--r--  1 user  staff   8.5M Mar  2 15:30 orders.csv
# -rw-r--r--  1 user  staff  34.2M Mar  2 15:30 user_behavior.csv
# -rw-r--r--  1 user  staff    45K Mar  2 15:30 products.csv

# 预览数据内容
head -3 data/orders.csv
# order_id,user_id,amount,status,create_time,dt
# ORD20240000000000,1234,234.56,已支付,2024-01-01 08:23:45,2024-01-01
# ORD20240000000001,5678,156.78,已完成,2024-01-01 09:15:32,2024-01-01

# 统计总行数
wc -l data/*.csv
#   100001 data/orders.csv
#  1000001 data/user_behavior.csv
#     1001 data/products.csv
```

**注意**: CSV 包含表头，实际数据行数 = 总行数 - 1

#### 3.2 检查数据挂载到容器

```bash
# 进入 Jupyter 容器
docker exec -it pyspark-interview-prep bash

# 在容器内部检查数据
ls -lh /home/jovyan/data/
# 应该看到相同的数据文件

# 退出容器
exit
```

---

### 步骤 4: 将数据同步到 HDFS

#### 4.1 使用 HDFS 命令行上传数据

```bash
# 进入 NameNode 容器
docker exec -it namenode bash

# 创建 HDFS 目录（如果需要）
hdfs dfs -mkdir -p /data
hdfs dfs -mkdir -p /user/hive/warehouse

# 上传 CSV 文件到 HDFS
hdfs dfs -put /data/orders.csv /data/
hdfs dfs -put /data/user_behavior.csv /data/
hdfs dfs -put /data/products.csv /data/

# 验证上传结果
hdfs dfs -ls -h /data/
# -rw-r--r--   3 root supergroup    8.5M 2024-03-02 15:35 /data/orders.csv
# -rw-r--r--   3 root supergroup   34.2M 2024-03-02 15:35 /data/user_behavior.csv
# -rw-r--r--   3 root supergroup   45.1K 2024-03-02 15:35 /data/products.csv

# 退出容器
exit
```

**常见问题：**

```bash
# 如果 HDFS 未就绪，等待 NameNode 启动
docker-compose logs -f namenode
# 等待出现 "Successfully started service" 消息

# 如果 SafeMode 阻止写入，强制退出
docker exec -it namenode hdfs dfsadmin -safemode leave
```

#### 4.2 在 Web UI 中验证 HDFS 数据

1. 打开 HDFS UI: http://localhost:9870
2. 点击顶部菜单 "Utilities" → "Browse the file system"
3. 导航到 `/data/` 目录
4. 验证三个 CSV 文件存在且大小正确

---

### 步骤 5: 在前端 UI 创建 Hive 表

#### 5.1 访问 Spark SQL Web UI

1. 打开浏览器: http://localhost:8501
2. 点击顶部导航栏 "Spark Session 管理"
3. 点击 "创建 Session" 按钮

#### 5.2 创建 Spark Session

**配置参数（开发环境推荐）:**

```json
{
  "spark.app.name": "First Session",
  "spark.master": "local[*]",
  "spark.sql.catalogImplementation": "hive",
  "spark.driver.memory": "2g",
  "spark.executor.memory": "2g",
  "spark.sql.shuffle.partitions": "4",
  "spark.hadoop.fs.defaultFS": "hdfs://namenode:9000"
}
```

**配置参数（生产环境/YARN）:**

```json
{
  "spark.app.name": "YARN Session",
  "spark.master": "yarn",
  "spark.deploy.mode": "client",
  "spark.driver.memory": "2g",
  "spark.executor.memory": "4g",
  "spark.executor.cores": "2",
  "spark.executor.instances": "2",
  "spark.sql.shuffle.partitions": "50",
  "spark.hadoop.yarn.resourcemanager.hostname": "172.18.0.2",
  "spark.hadoop.yarn.resourcemanager.address": "172.18.0.2:8032"
}
```

**创建步骤：**
1. 点击 "创建 Session"
2. 输入 Session 名称（可选）
3. 选择或输入 Spark 配置
4. 点击 "确定创建"
5. 等待约 10-20 秒，Session 创建完成
6. 返回首页，看到 Session 状态变为 "已激活"

#### 5.3 执行 Hive DDL 创建表

**方案 1: 快速创建 CSV 表（推荐新手）**

在 SQL 查询界面执行：

```sql
-- 创建数据库
CREATE DATABASE IF NOT EXISTS e_commerce;
USE e_commerce;

-- 创建订单表（直接映射 CSV）
CREATE TABLE IF NOT EXISTS orders (
    order_id STRING,
    user_id BIGINT,
    amount DECIMAL(10, 2),
    status STRING,
    create_time TIMESTAMP
) USING CSV
OPTIONS (
    header 'true',
    inferSchema 'true',
    path '/data/orders.csv'
);

-- 创建用户行为表
CREATE TABLE IF NOT EXISTS user_behavior (
    user_id BIGINT,
    event_type STRING,
    page_id INT,
    timestamp TIMESTAMP
) USING CSV
OPTIONS (
    header 'true',
    inferSchema 'true',
    path '/data/user_behavior.csv'
);

-- 创建商品表
CREATE TABLE IF NOT EXISTS products (
    sku_id STRING,
    category STRING,
    price DECIMAL(10, 2),
    stock INT
) USING CSV
OPTIONS (
    header 'true',
    inferSchema 'true',
    path '/data/products.csv'
);
```

**验证表创建成功：**

```sql
-- 查看所有表
SHOW TABLES;

-- 查看表结构
DESC orders;

-- 统计行数
SELECT 'orders' as table_name, COUNT(*) as count FROM orders
UNION ALL
SELECT 'user_behavior', COUNT(*) FROM user_behavior
UNION ALL
SELECT 'products', COUNT(*) FROM products;
```

**方案 2: 创建分区表（推荐生产环境）**

```sql
-- 启用动态分区
SET hive.exec.dynamic.partition=true;
SET hive.exec.dynamic.partition.mode=nonstrict;

-- 创建分区表（ORC 格式）
CREATE TABLE IF NOT EXISTS orders_partitioned (
    order_id STRING,
    user_id BIGINT,
    amount DECIMAL(10, 2),
    status STRING,
    create_time TIMESTAMP
)
PARTITIONED BY (dt STRING)
STORED AS ORC;

-- 从 CSV 加载数据到分区表
CREATE OR REPLACE TEMP VIEW orders_temp AS
SELECT
    order_id,
    user_id,
    amount,
    status,
    to_timestamp(create_time) as create_time,
    dt
FROM csv.`/data/orders.csv`;

-- 插入分区表
INSERT OVERWRITE TABLE orders_partitioned
PARTITION (dt)
SELECT * FROM orders_temp;

-- 修复分区（如果需要）
MSCK REPAIR TABLE orders_partitioned;

-- 验证分区
SHOW PARTITIONS orders_partitioned;
SELECT dt, COUNT(*) FROM orders_partitioned GROUP BY dt ORDER BY dt;
```

**方案 3: 创建外部表（推荐数据湖架构）**

```sql
-- 创建外部表（HDFS 路径）
CREATE EXTERNAL TABLE IF NOT EXISTS orders_external (
    order_id STRING,
    user_id BIGINT,
    amount DECIMAL(10, 2),
    status STRING,
    create_time TIMESTAMP
)
PARTITIONED BY (dt STRING)
ROW FORMAT DELIMITED
FIELDS TERMINATED BY ','
STORED AS TEXTFILE
LOCATION 'hdfs://namenode:9000/data/orders_external';
```

#### 5.4 验证数据加载

```sql
-- 查看每个表的前 10 行
SELECT * FROM orders LIMIT 10;
SELECT * FROM user_behavior LIMIT 10;
SELECT * FROM products LIMIT 10;

-- 统计信息
SELECT
    'orders' as table_name,
    COUNT(*) as row_count,
    COUNT(DISTINCT user_id) as unique_users,
    ROUND(AVG(amount), 2) as avg_amount
FROM orders
UNION ALL
SELECT
    'user_behavior',
    COUNT(*),
    COUNT(DISTINCT user_id),
    NULL
FROM user_behavior
UNION ALL
SELECT
    'products',
    COUNT(*),
    COUNT(DISTINCT category),
    ROUND(AVG(price), 2)
FROM products;

-- 检查数据分布（订单表）
SELECT
    status,
    COUNT(*) as order_count,
    ROUND(AVG(amount), 2) as avg_amount
FROM orders
GROUP BY status
ORDER BY order_count DESC;
```

---

### 步骤 6: 运行 SQL 查询

#### 6.1 基础查询示例

**示例 1: 每日 GMV 统计**

```sql
SELECT
    DATE(create_time) as order_date,
    COUNT(*) as order_count,
    COUNT(DISTINCT user_id) as unique_users,
    ROUND(SUM(amount), 2) as daily_gmv,
    ROUND(AVG(amount), 2) as avg_order_value
FROM e_commerce.orders
WHERE create_time >= '2024-01-01'
GROUP BY DATE(create_time)
ORDER BY order_date
LIMIT 30;
```

**示例 2: 用户行为分析**

```sql
SELECT
    event_type,
    COUNT(*) as event_count,
    COUNT(DISTINCT user_id) as unique_users,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) as percentage
FROM e_commerce.user_behavior
GROUP BY event_type
ORDER BY event_count DESC;
```

**示例 3: 商品类别销售排名**

```sql
SELECT
    p.category,
    COUNT(DISTINCT o.user_id) as unique_buyers,
    COUNT(o.order_id) as order_count,
    ROUND(SUM(o.amount), 2) as total_revenue,
    ROUND(AVG(o.amount), 2) as avg_order_value
FROM e_commerce.orders o
JOIN e_commerce.products p
    ON o.order_id = p.sku_id
GROUP BY p.category
ORDER BY total_revenue DESC;
```

#### 6.2 高级查询示例（面试题）

**示例 4: 窗口函数 - 用户首次购买时间**

```sql
WITH user_first_purchase AS (
    SELECT
        user_id,
        MIN(create_time) as first_purchase_time
    FROM e_commerce.orders
    GROUP BY user_id
)
SELECT
    u.user_id,
    u.first_purchase_time,
    COUNT(o.order_id) as total_orders,
    ROUND(SUM(o.amount), 2) as lifetime_value
FROM user_first_purchase u
LEFT JOIN e_commerce.orders o
    ON u.user_id = o.user_id
GROUP BY u.user_id, u.first_purchase_time
ORDER BY first_purchase_time
LIMIT 50;
```

**示例 5: 累积计算 - 累计 GMV**

```sql
WITH daily_gmv AS (
    SELECT
        DATE(create_time) as dt,
        SUM(amount) as daily_gmv
    FROM e_commerce.orders
    GROUP BY DATE(create_time)
)
SELECT
    dt,
    daily_gmv,
    ROUND(SUM(daily_gmv) OVER (ORDER BY dt), 2) as cumulative_gmv,
    ROUND(AVG(daily_gmv) OVER (ORDER BY dt ROWS BETWEEN 6 PRECEDING AND CURRENT ROW), 2) as moving_avg_7d
FROM daily_gmv
ORDER BY dt;
```

**示例 6: 数据倾斜处理 - 分位数分析**

```sql
-- 检查用户订单分布（识别数据倾斜）
SELECT
    user_order_count,
    COUNT(*) as user_count
FROM (
    SELECT
        user_id,
        COUNT(*) as user_order_count
    FROM e_commerce.orders
    GROUP BY user_id
) t
GROUP BY user_order_count
ORDER BY user_order_count DESC
LIMIT 20;

-- 使用 NTILE 分桶分析
SELECT
    user_id,
    order_count,
    NTILE(10) OVER (ORDER BY order_count) as decile
FROM (
    SELECT
        user_id,
        COUNT(*) as order_count
    FROM e_commerce.orders
    GROUP BY user_id
) t
ORDER BY order_count DESC
LIMIT 50;
```

#### 6.3 在 Jupyter 中执行（备选方案）

如果 Web UI 出现问题，可以在 Jupyter 中执行：

```python
# 在 Jupyter Notebook 中执行
from pyspark.sql import SparkSession

# 创建 Spark Session
spark = SparkSession.builder \
    .appName("Data Validation") \
    .enableHiveSupport() \
    .config("spark.sql.catalogImplementation", "hive") \
    .config("spark.hadoop.fs.defaultFS", "hdfs://namenode:9000") \
    .getOrCreate()

# 查看数据库
spark.sql("SHOW DATABASES").show()

# 查询数据
spark.sql("""
    SELECT dt, COUNT(*) as order_count, ROUND(SUM(amount), 2) as gmv
    FROM e_commerce.orders
    GROUP BY dt
    ORDER BY dt
""").show(30)

# 缓存热表
spark.sql("CACHE TABLE e_commerce.orders")
```

---

### 步骤 7: 验证和故障排查

#### 7.1 完整验证清单

- [ ] Docker 容器全部运行（`docker-compose ps`）
- [ ] 数据文件已生成（`ls -lh data/`）
- [ ] 数据已上传到 HDFS（http://localhost:9870）
- [ ] Spark Session 创建成功（Web UI 显示绿色）
- [ ] Hive 数据库已创建（`SHOW DATABASES`）
- [ ] 三个核心表已存在（orders, user_behavior, products）
- [ ] 可以查询数据（`SELECT * FROM orders LIMIT 10`）
- [ ] 执行计划可查看（在 Jupyter 中使用 `.explain()`）
- [ ] Web UI 查询结果正常显示
- [ ] 重启容器后数据依然存在

#### 7.2 常见问题快速解决

**问题 1: NameNode SafeMode 导致 ResourceManager 退出**

```bash
# 症状：ResourceManager 启动后立即退出，日志显示 SafeModeException
# 根源：NameNode 在启动后需要一段时间验证数据块，期间不接受写入操作

# 快速修复方法 1：运行修复脚本（推荐）
./fix_safemode.sh

# 快速修复方法 2：手动强制退出 SafeMode
docker exec namenode hdfs dfsadmin -safemode leave

# 然后重启 ResourceManager
docker compose restart resourcemanager

# 预防措施：新版 service_manager.sh 已自动处理 SafeMode
# 启动时会等待 60 秒并自动强制退出 SafeMode
```

**问题 2: Spark Session 创建失败**

```bash
# 症状：Web UI 显示 "Session creation failed"
# 解决：检查 YARN 状态

# 查看 ResourceManager 日志
docker-compose logs -f resourcemanager

# 如果 YARN 不可用，切换到 local 模式
# 在创建 Session 时选择 "local[*]" 模式
```

**问题 3: 表不存在或找不到**

```sql
-- 症状：Table not found
-- 解决：检查当前数据库

SHOW DATABASES;
USE e_commerce;
SHOW TABLES;

-- 重新创建表（如果元数据丢失）
-- 执行 hive_ddl_examples.sql 中的建表语句
```

**问题 4: 查询结果为空**

```sql
-- 症状：SELECT 返回 0 行
-- 解决：检查数据文件路径和格式

-- 验证 HDFS 文件存在
-- 在 NameNode 容器中执行
hdfs dfs -ls -h /data/orders.csv

-- 检查 CSV 格式
SELECT * FROM csv.`/data/orders.csv` LIMIT 5;

-- 重新加载数据
CREATE TABLE orders AS SELECT * FROM csv.`/data/orders.csv`;
```

**问题 5: Web UI 无法访问**

```bash
# 症状：localhost:8501 无法连接
# 解决：重启 Web UI 服务

docker-compose restart spark-sql-ui

# 查看具体错误日志
docker-compose logs -f spark-sql-ui

# 如果端口冲突，修改 docker-compose.yml
# ports:
#   - "8502:8501"
```

#### 7.3 性能优化建议

**对于大数据量查询:**

```sql
-- 1. 启用动态分区裁剪
SET spark.sql.optimizer.dynamicPartitionPruning.enabled=true;

-- 2. 调整 Shuffle 分区数
SET spark.sql.shuffle.partitions=100;

-- 3. 使用分区裁剪
SELECT * FROM orders
WHERE dt BETWEEN '2024-01-01' AND '2024-01-31';

-- 4. 缓存热数据
CACHE TABLE orders;
UNCACHE TABLE orders;  -- 清理缓存

-- 5. 使用广播 Join（小表）
-- Spark 会自动判断，也可手动指定
/*+ BROADCAST(products) */
SELECT * FROM orders o JOIN products p ON o.order_id = p.sku_id;
```

**内存配置调优:**

```json
// 对于 100万 行数据，推荐配置
{
  "spark.driver.memory": "4g",
  "spark.executor.memory": "4g",
  "spark.executor.cores": "2",
  "spark.executor.instances": "2",
  "spark.sql.shuffle.partitions": "50",
  "spark.sql.adaptive.enabled": "true"
}
```

---

## 🎯 快速命令参考

### 服务生命周期管理

```bash
# 启动所有服务（推荐）
./service_manager.sh start
# 说明：分两个阶段启动 - 先启动 Hadoop 核心服务（30秒），再启动依赖服务

# 停止服务（保留数据）
./service_manager.sh stop
# 说明：反向顺序停止 - 先停止依赖服务，再停止 Hadoop 核心服务

# 重启服务（先停止再启动）
./service_manager.sh restart
# 说明：完全停止所有服务后，按正确顺序重新启动
#      这会确保所有状态被清空，资源被正确释放

# 查看状态
docker-compose ps

# 查看实时日志
./service_manager.sh logs

# 停止并移除容器（数据保留）
./service_manager.sh down

# 查看数据持久化状态
./service_manager.sh persist
```

### 数据管理

```bash
# 生成数据
python data_generator.py

# 手动上传到 HDFS
docker exec namenode hdfs dfs -put /data/orders.csv /data/

# 检查 HDFS 文件
docker exec namenode hdfs dfs -ls -h /data/
docker exec namenode hdfs dfs -du -h /data/

# 删除 HDFS 文件（谨慎）
docker exec namenode hdfs dfs -rm -r /data/orders.csv
```

### 调试和故障排查

```bash
# 进入容器
docker exec -it pyspark-interview-prep bash  # Jupyter
docker exec -it namenode bash                # HDFS
docker exec -it spark-sql-ui bash           # Web UI

# 查看日志
docker-compose logs -f <service-name>
docker logs -f <container-name>

# 强制退出 SafeMode
docker exec namenode hdfs dfsadmin -safemode leave

# 重启特定服务
docker-compose restart <service-name>

# 清理所有数据（谨慎）
docker-compose down -v
rm -rf data warehouse metastore notebooks hadoop
```

---

## 📊 监控界面速查

| 服务 | URL | 用途 | 访问条件 |
|------|-----|------|----------|
| **Spark SQL Web UI** | http://localhost:8501 | 主要操作界面（SQL 查询） | 容器运行 |
| **Jupyter Notebook** | http://localhost:8888 | 复杂分析和开发 | 容器运行 |
| **Spark UI** | http://localhost:4040 | Spark 作业监控 | Spark Session 激活 |
| **HDFS UI** | http://localhost:9870 | 文件系统浏览 | NameNode 健康 |
| **YARN UI** | http://localhost:8088 | 集群资源管理 | ResourceManager 运行 |

---

## 🔧 开发工作流

### 日常练习流程

1. **启动环境**: `./service_manager.sh start`
2. **访问 UI**: 打开 http://localhost:8501
3. **创建 Session**: 配置 Spark 参数
4. **加载查询**: 从历史记录或示例中选择
5. **执行分析**: 运行 SQL 并查看结果
6. **优化性能**: 使用 `.explain()` 和监控 UI
7. **保存结果**: 导出 CSV 或保存到 Hive 表
8. **停止服务**: `./service_manager.sh stop`

### 新增数据练习

1. **准备数据**: 将 CSV 放到 `./data/` 目录
2. **上传 HDFS**: 使用 `hdfs dfs -put` 命令
3. **创建表**: 在 Web UI 中执行 CREATE TABLE
4. **验证数据**: `SELECT COUNT(*) FROM table`
5. **开始练习**: 编写 SQL 进行分析

### 生产环境部署

1. **扩展资源**: 修改 docker-compose.yml 内存配置
2. **使用 YARN**: 设置 `spark.master=yarn`
3. **优化配置**: 调整 shuffle partitions、memory
4. **监控告警**: 集成 Prometheus + Grafana
5. **备份数据**: 定期备份 metastore 和 HDFS

---

## 📚 学习资源

### 官方文档
- [Apache Spark 官方文档](https://spark.apache.org/docs/latest/)
- [PySpark API 文档](https://spark.apache.org/docs/latest/api/python/)
- [Spark SQL 函数参考](https://spark.apache.org/docs/latest/api/sql/)

### 推荐书籍
- 《Spark 权威指南》（Bill Chambers 著）
- 《Spark 快速大数据分析》（ Holden Karau 著）
- 《数据密集型应用系统设计》（Martin Kleppmann 著）

### 面试题练习
- 窗口函数（ROW_NUMBER, RANK, LAG/LEAD）
- 数据倾斜（加盐、广播、两阶段聚合）
- 累积计算（窗口函数 SUM OVER）
- 用户生命周期（RFM 分析、留存率）
- 商品分析（ABC 分类、关联规则）

---

## 📝 版本记录

| 版本 | 日期 | 主要更新 |
|------|------|----------|
| v1.0 | 2024-02-01 | 初始版本，Jupyter + Spark 本地模式 |
| v2.0 | 2024-02-15 | 新增 Hadoop 集群 + YARN 支持 |
| v2.1 | 2024-02-20 | 新增 Spark SQL Web UI |
| v2.2 | 2024-02-25 | 新增数据生成器和服务管理脚本 |

---

## 🤝 贡献指南

欢迎提交 Issue 和 Pull Request！

**贡献方向：**
- 新增面试题示例
- 优化 Web UI 界面
- 添加更多数据源
- 完善文档和教程
- 性能优化和 Bug 修复

**开发环境：**
```bash
# 克隆仓库
git clone <repository>
cd pyspark-interview-prep

# 创建分支
git checkout -b feature/new-example

# 修改和测试
# ...

# 提交 PR
git push origin feature/new-example
```

---

## 📄 许可证

MIT License

Copyright (c) 2024 PySpark Interview Prep Platform

---

## 💡 最后提示

**保持练习，熟能生巧！** 每天花 30 分钟编写 Spark SQL，面试时自然游刃有余。遇到问题时，记得查看 Spark UI 的执行计划，这有助于理解作业执行过程和性能瓶颈。

**记住：**
1. 先理解业务问题，再写 SQL
2. 从小数据集开始测试
3. 使用 EXPLAIN 查看执行计划
4. 关注数据倾斜和 Shuffle
5. 善用窗口函数和 UDF

祝面试顺利！🎉
