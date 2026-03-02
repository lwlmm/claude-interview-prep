# PySpark 数据分析面试练习平台

基于 Docker 的 PySpark 数据分析环境，专为面试准备设计，包含 Hive 支持、Jupyter Notebook 和真实模拟数据。

## 新功能 🎉

### v2.0 更新内容
- **Hadoop 集群集成**：完整的 HDFS + YARN 集群支持
- **Spark SQL Web UI**：全新的图形化 SQL 查询界面
- **Spark Session 管理**：可视化创建、配置和管理 Spark Session
- **多维度监控**：集成 Spark UI、Hadoop UI、YARN UI 全套监控
- **保留 Jupyter 支持**：传统 Notebook 功能完整保留

### 核心功能
- **完整 PySpark 堆栈**：Spark 3.5 + Hive 支持 + Hadoop 3.2
- **图形化 SQL 查询**：浏览器内执行 SQL，无需编写代码
- **Spark Session 管理**：可视化创建、配置和管理 Spark Session
- **全套监控 UI**：Spark UI (4040)、HDFS UI (9870)、YARN UI (8088)
- **持久化存储**：Hive 元数据、数据文件、warehouse 持久化到本地
- **真实模拟数据**：包含订单、用户行为、商品等电商数据
- **面试练习题**：包含 Hive DDL、Spark SQL、窗口函数、UDF 等常用考点
- **PySpark vs Pandas 对比**：直观对比两者的异同

## 📁 项目结构

```
├── docker-compose.yml                  # Docker 环境配置
├── Dockerfile.spark-sql-ui            # Spark SQL Web UI Dockerfile
├── spark_sql_ui.py                    # Spark SQL Web UI 应用
├── templates/                          # Web UI 模板
│   ├── index.html                     # 主页面
│   ├── spark_session.html             # Spark Session 管理页面
│   ├── sql_query.html                 # SQL 查询页面
│   └── error.html                     # 错误页面
├── data_generator.py                  # 数据生成器脚本
├── notebooks/
│   └── pyspark_interview_examples.ipynb  # 示例 Notebook
├── data/                              # 数据目录（持久化）
├── warehouse/                         # Hive warehouse 目录（持久化）
├── metastore/                         # Derby metastore 目录（持久化）
├── spark-events/                      # Spark 事件日志目录
├── hadoop/                            # Hadoop 数据目录
│   ├── dfs/name/                      # HDFS NameNode 数据
│   └── dfs/data/                      # HDFS DataNode 数据
├── hadoop.env                         # Hadoop 环境变量配置
└── README.md                          # 本文档
```

## 🚀 快速开始

### 前提条件

- 已安装 Docker 和 Docker Compose
- 至少 8GB 可用内存（Hadoop + Spark + Web UI）

### 启动步骤

1. **克隆或下载项目**

```bash
cd pyspark-interview-prep
```

2. **生成模拟数据**

```bash
python data_generator.py
```

3. **启动 Docker 环境**

```bash
docker-compose up -d
```

等待所有服务启动（约 1-2 分钟）

4. **访问 Spark SQL Web UI（推荐）**

打开浏览器，访问 **http://localhost:8501**

这是新增加的图形化 SQL 查询界面，提供：
- 可视化 Spark Session 管理
- Ad-hoc SQL 查询
- 浏览器内结果显示
- 查询历史记录
- 一键访问所有监控 UI

5. **访问传统 Jupyter Notebook**

如需复杂分析，访问 [http://localhost:8888](http://localhost:8888)

Jupyter 首页会显示 `work` 目录，进入即可看到示例 Notebook。

6. **监控界面**

启动后可以通过以下链接访问各类监控界面：
- **Spark SQL Web UI**: http://localhost:8501 (主要操作界面)
- **Jupyter Notebook**: http://localhost:8888 (复杂分析)
- **Spark UI**: http://localhost:4040 （仅在运行 Spark 任务时可用）
- **HDFS NameNode UI**: http://localhost:9870 (Hadoop 文件系统)
- **YARN UI**: http://localhost:8088 (集群资源管理)
- **Spark History Server**: http://localhost:18080 (历史任务查看)

### 快速上手 Spark SQL Web UI

1. **创建 Spark Session**
   - 访问 http://localhost:8501
   - 点击顶部导航栏的 "Spark Session 管理"
   - 点击 "创建 Session" 按钮
   - 可以使用默认配置，或自定义 Spark 参数

2. **执行 SQL 查询**
   - 点击顶部导航栏的 "SQL 查询"
   - 在左侧查看可用的数据库和表
   - 在编辑器中输入 SQL 查询（或使用右侧示例）
   - 点击 "执行查询" 按钮

3. **查看结果**
   - 查询结果实时显示在右侧
   - 支持结果导出为 CSV
   - 查看执行信息和 Schema

### Spark SQL Web UI 使用技巧

**Spark Session 配置建议**
- **开发环境**：使用 `local[*]` 模式，内存 2g/2g
- **生产环境**：使用 `yarn` 模式，内存 4g/4g 或更高
- **大数据量**：增加 `spark.sql.shuffle.partitions` 到 50-200

**SQL 查询优化**
- 使用 `LIMIT` 限制返回行数，避免浏览器卡顿
- 复杂查询使用 CTE (WITH 子句) 提高可读性
- 查看执行计划使用 `.explain()`（在 Jupyter 中）

**快捷键**
- **执行查询**：Ctrl/Cmd + Enter
- **格式化 SQL**：点击编辑器右上角的"格式化"按钮

### Spark SQL Web UI 功能详解

#### 1. Spark Session 管理
- **创建 Session**：点击"创建 Session"按钮，选择配置参数
- **自定义配置**：支持 JSON 格式添加额外 Spark 参数
- **内存配置**：可视化设置 Driver 和 Executor 内存
- **高级选项**：启用/禁用 Hive 支持等

#### 2. SQL 查询界面
- **代码编辑器**：支持语法高亮、自动补全
- **表浏览器**：左侧显示 Hive 数据库和表结构
- **SQL 示例**：提供常用查询模板
- **执行历史**：本地保存查询历史，快速重用
- **结果导出**：支持 CSV 格式下载

#### 3. 监控仪表板
- **Spark UI**：查看正在运行的 Spark 任务
- **HDFS UI**：浏览 HDFS 文件系统
- **YARN UI**：监控集群资源使用情况
- **History Server**：查看历史 Spark 任务

### Jupyter Notebook 使用场景

虽然 Spark SQL Web UI 提供了方便的查询界面，但 Jupyter Notebook 仍然适合：

- **复杂数据处理**：需要多步骤数据清洗和转换
- **机器学习**：使用 MLlib 或其他 ML 库
- **可视化**：创建图表和数据可视化
- **代码开发**：编写和测试 UDF、自定义函数
- **深入分析**：探索性数据分析 (EDA)

### Hadoop 集群功能

本项目现在包含完整的 Hadoop 集群：

**HDFS (Hadoop Distributed File System)**
- 分布式文件存储
- 数据副本机制保证可靠性
- 通过 Web UI (9870) 浏览文件

**YARN (Yet Another Resource Negotiator)**
- 集群资源管理
- 作业调度和监控
- 通过 Web UI (8088) 查看任务状态

## 🔧 常用命令

### 服务管理脚本（推荐）

项目提供了便捷的服务管理脚本，无需记住复杂的 Docker 命令：

```bash
# 启动所有服务（自动检查端口、创建数据目录）
./service_manager.sh start

# 停止服务（保留数据和容器配置）
./service_manager.sh stop

# 重启服务（先用 start，需要重启 spark-sql-ui 可用 restart）
./service_manager.sh restart

# 查看服务状态
docker-compose ps

# 查看实时日志
docker-compose logs -f spark-sql-ui

# 停止并移除容器（数据会保留在本地目录）
./service_manager.sh down

# 查看数据持久化状态
docker-compose ps
```

### Docker 管理（备用命令）

如果不使用管理脚本，也可以使用原生 Docker Compose 命令：

```bash
# 启动服务
docker-compose up -d

# 查看日志
docker-compose logs -f

# 停止服务
docker-compose down

# 重启特定服务（如 spark-sql-ui）
docker-compose restart spark-sql-ui

# 重启所有服务
docker-compose restart

# 进入容器调试
docker exec -it pyspark-interview-prep bash

# 停止并清理数据（谨慎使用！）
docker-compose down -v
rm -rf data warehouse metastore notebooks
```

### PySpark 常用操作

```python
# 创建 SparkSession
from pyspark.sql import SparkSession
spark = SparkSession.builder \
    .appName("Practice") \
    .enableHiveSupport() \
    .getOrCreate()

# 查看所有数据库
spark.sql("SHOW DATABASES").show()

# 创建数据库
spark.sql("CREATE DATABASE IF NOT EXISTS e_commerce")
spark.sql("USE e_commerce")

# 查看所有表
spark.sql("SHOW TABLES").show()

# 创建分区表
spark.sql("""
CREATE TABLE IF NOT EXISTS orders (
    order_id STRING,
    user_id BIGINT,
    amount DECIMAL(10, 2)
)
PARTITIONED BY (dt STRING)
STORED AS ORC
""")

# 加载 CSV 数据
df = spark.read.csv("/home/jovyan/data/orders.csv",
                   header=True, inferSchema=True)

# 写入 Hive 表
df.write.mode("overwrite") \
    .partitionBy("dt") \
    .format("orc") \
    .saveAsTable("e_commerce.orders")

# 查看表结构
spark.sql("DESC orders").show()

# 查看分区
spark.sql("SHOW PARTITIONS orders").show()

# 查询数据
spark.sql("SELECT * FROM orders LIMIT 10").show()

# 缓存表
spark.sql("CACHE TABLE orders")

# 查询执行计划
spark.sql("SELECT * FROM orders").explain()
```

### Hive 操作

```sql
-- 启用动态分区
SET hive.exec.dynamic.partition=true;
SET hive.exec.dynamic.partition.mode=nonstrict;

-- 修复分区
MSCK REPAIR TABLE orders;

-- 添加分区
ALTER TABLE orders ADD PARTITION (dt='2024-01-01');

-- 删除分区
ALTER TABLE orders DROP IF EXISTS PARTITION (dt='2024-01-01');

-- 查看分区信息
SHOW PARTITIONS orders;

-- 统计信息
ANALYZE TABLE orders COMPUTE STATISTICS;
```

## 📝 面试复习清单

### 基础概念

- [ ] Spark 的核心概念（RDD、DataFrame、Dataset）
- [ ] Spark 作业执行流程（Job → Stage → Task）
- [ ] Transformation vs Action
- [ ] 宽窄依赖与 Shuffle
- [ ] Spark SQL 与 Hive 的集成
- [ ] 数据分区（Partition）和分桶（Bucket）

### 编程实践

- [ ] DataFrame API 常用操作（select、filter、groupBy、join）
- [ ] SQL 查询编写（复杂 JOIN、子查询、CTE）
- [ ] 窗口函数（ROW_NUMBER、RANK、LAG、LEAD）
- [ ] UDF 的注册和使用
- [ ] 数据类型转换（cast）
- [ ] 时间日期函数（current_date、date_add、datediff）

### 性能优化

- [ ] 数据倾斜的识别和处理
- [ ] 合理使用缓存（cache/persist）
- [ ] 广播变量 JOIN（broadcast join）
- [ ] 调整分区数（coalesce/repartition）
- [ ] 列式存储格式（ORC、Parquet）
- [ ] 动态分区裁剪

### Hive DDL

- [ ] 数据库和表管理（CREATE/DROP/ALTER）
- [ ] 分区表设计
- [ ] 内部表 vs 外部表
- [ ] 修复分区（MSCK REPAIR）
- [ ] 表生命周期管理

### 常见面试题

#### 1. 数据倾斜问题
**问题**：在 groupBy 或 join 时出现数据倾斜，怎么办？

**解决方案**：
```python
# 方案1：两阶段聚合（加盐）
df.repartition(col("key"))  # 根据key重新分区

# 方案2：广播join
from pyspark.sql.functions import broadcast
small_df.join(broadcast(large_df), "key")

# 方案3：过滤倾斜key单独处理
large_df.filter(col("key").isNull())  # 处理null值
```

#### 2. 窗口函数问题
**问题**：计算每个用户的第一次和最后一次购买时间

```sql
SELECT
    user_id,
    first_value(create_time) OVER (PARTITION BY user_id ORDER BY create_time) as first_purchase,
    last_value(create_time) OVER (PARTITION BY user_id ORDER BY create_time) as last_purchase
FROM orders
```

#### 3. 累积计算
**问题**：计算每日累积订单量

```sql
SELECT
    dt,
    daily_orders,
    SUM(daily_orders) OVER (ORDER BY dt) as cumulative_orders
FROM (
    SELECT dt, COUNT(*) as daily_orders
    FROM orders GROUP BY dt
)
```

#### 4. 复购率计算
**问题**：计算30天内复购的用户比例

```sql
WITH user_first_purchase AS (
    SELECT
        user_id,
        MIN(create_time) as first_purchase_date
    FROM orders
    GROUP BY user_id
)
SELECT
    COUNT(DISTINCT CASE WHEN datediff(o.create_time, f.first_purchase_date) <= 30
                       THEN o.user_id END) * 1.0 / COUNT(DISTINCT o.user_id) as repurchase_rate
FROM orders o
JOIN user_first_purchase f ON o.user_id = f.user_id
```

#### 5. 范围内排名
**问题**：为每个用户按订单金额排序

```sql
SELECT
    user_id,
    order_id,
    amount,
    ROW_NUMBER() OVER (PARTITION BY user_id ORDER BY amount DESC) as order_rank
FROM orders
```

## ✅ 验证检查清单

启动环境后，请逐项检查：

- [ ] Docker 容器成功启动（`docker ps` 能看到 pyspark-interview-prep）
- [ ] 可以访问 localhost:8888
- [ ] 可以访问 Spark UI: localhost:4040
- [ ] 能执行 `spark.sql("CREATE DATABASE test")`
- [ ] 能读取 CSV 数据（data/ 目录下的数据）
- [ ] 能创建内部表和分区表
- [ ] 写入表后能查询数据
- [ ] 重启容器后，之前创建的表和分区依然存在
- [ ] Spark SQL 窗口函数可以正常执行
- [ ] UDF 可以正常注册和使用

## 🔍 故障排查

### 问题1：容器启动失败

**现象**：`docker-compose up` 后容器立即退出

**解决**：
```bash
# 查看详细日志
docker-compose logs

# 检查端口是否被占用
lsof -i :8888
lsof -i :4040

# 清理旧容器
docker-compose down
```

### 问题2：无法连接 Derby 数据库

**现象**：`Failed to start database` 错误

**解决**：
- 检查 metastore/ 目录权限：`chmod 777 metastore/`
- 删除并重建 metastore 目录：`rm -rf metastore && mkdir metastore`

### 问题3：数据文件找不到

**现象**：读取 CSV 时报文件不存在错误

**解决**：
- 确保在容器内使用 `/home/jovyan/data/` 路径
- 检查数据文件是否生成：`ls -lh data/`

### 问题4：Hive 表重启后丢失

**现象**：重启容器后，之前创建的 Hive 表不见了

**解决**：
- 检查 metastore/ 目录是否正确挂载到容器
- 检查 docker-compose.yml 的 volumes 配置
- 查看 Derby 数据库文件是否存在：`ls metastore/metastore_db/`

## 📊 内置数据说明

### 1. 订单数据（orders.csv）
- **数据量**：100,000 条
- **时间范围**：2024年1月1日 - 2024年3月31日
- **字段说明**：
  - `order_id`：订单ID
  - `user_id`：用户ID（1-10,000）
  - `amount`：订单金额（10-5000元）
  - `status`：订单状态（待支付、已支付、已发货、已完成、已取消）
  - `create_time`：创建时间
  - `dt`：分区字段（日期）

### 2. 用户行为数据（user_behavior.csv）
- **数据量**：1,000,000 条
- **字段说明**：
  - `user_id`：用户ID
  - `event_type`：行为类型（page_view、click、add_to_cart、purchase、search）
  - `page_id`：页面ID
  - `timestamp`：时间戳
  - `dt`：分区字段（日期）

### 3. 商品数据（products.csv）
- **数据量**：1,000 条
- **字段说明**：
  - `sku_id`：商品ID
  - `category`：商品类别（电子产品、服装、食品、图书、家居、美妆、运动、母婴）
  - `price`：价格
  - `stock`：库存

## 🎯 如何练习

1. **基础复习**：按照 Notebook 中的示例代码一步步执行
2. **扩展练习**：在基础示例上增加自己的分析逻辑
3. **时序分析**：基于时间字段分析趋势和周期
4. **用户画像**：构建用户标签和分群
5. **商品分析**：分析商品销售表现和库存
6. **实战模拟**：设定业务问题，用 Spark SQL 解决

## 📖 推荐学习资源

- [Apache Spark 官方文档](https://spark.apache.org/docs/latest/)
- [PySpark API 文档](https://spark.apache.org/docs/latest/api/python/)
- [Spark SQL 函数参考](https://spark.apache.org/docs/latest/api/sql/)
- 《Spark 权威指南》（Bill Chambers 著）

## 🤝 贡献建议

欢迎提交 Issue 和 Pull Request！

## 📄 许可证

MIT License

## 💡 提示

保持练习，熟能生巧！每天花上30分钟编写 Spark SQL，面试时自然游刃有余。遇到问题时，记得查看 Spark UI 的执行计划，这有助于理解作业执行过程和性能瓶颈。

祝面试顺利！
