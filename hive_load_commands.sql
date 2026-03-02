-- =============================================================================
-- Hive 数据加载命令
-- 将 data_generator.py 生成的 CSV 数据加载到 Hive 表中
-- =============================================================================

USE e_commerce;

-- =============================================================================
-- 方法 1: 使用 LOAD DATA LOCAL INPATH (最简单)
-- 直接从容器本地文件系统加载数据
-- =============================================================================

-- 加载订单数据到分区表
-- 注意：需要先创建分区，再加载数据

-- 为每个月的每一天创建分区（2024-01-01 到 2024-03-31）
SET hive.exec.dynamic.partition=true;
SET hive.exec.dynamic.partition.mode=nonstrict;

-- 查看CSV文件确认数据格式
!ls -lh /home/jovyan/data/orders.csv;

-- 创建临时表用于加载数据
CREATE TABLE IF NOT EXISTS orders_temp (
    order_id STRING,
    user_id BIGINT,
    amount DECIMAL(10, 2),
    status STRING,
    create_time STRING,
    dt STRING
)
ROW FORMAT DELIMITED
FIELDS TERMINATED BY ','
STORED AS TEXTFILE
LOCATION '/home/jovyan/data';

-- 实际建议使用的方式：直接通过Spark SQL加载
-- 在 Spark SQL Web UI 的 SQL 查询界面执行以下命令：

-- =============================================================================
-- 方法 2: 在 Spark SQL Web UI 中执行的建表和加载命令
-- =============================================================================

-- 步骤 1: 创建数据库
CREATE DATABASE IF NOT EXISTS e_commerce;

-- 步骤 2: 创建订单表
-- 在 Spark SQL Web UI 的查询界面执行：
CREATE TABLE IF NOT EXISTS e_commerce.orders (
    order_id STRING,
    user_id BIGINT,
    amount DECIMAL(10, 2),
    status STRING,
    create_time TIMESTAMP
) USING CSV
OPTIONS (
    header 'true',
    inferSchema 'true',
    path '/home/jovyan/data/orders.csv'
);

-- 步骤 3: 创建用户行为表
CREATE TABLE IF NOT EXISTS e_commerce.user_behavior (
    user_id BIGINT,
    event_type STRING,
    page_id INT,
    timestamp TIMESTAMP
) USING CSV
OPTIONS (
    header 'true',
    inferSchema 'true',
    path '/home/jovyan/data/user_behavior.csv'
);

-- 步骤 4: 创建商品表
CREATE TABLE IF NOT EXISTS e_commerce.products (
    sku_id STRING,
    category STRING,
    price DECIMAL(10, 2),
    stock INT
) USING CSV
OPTIONS (
    header 'true',
    inferSchema 'true',
    path '/home/jovyan/data/products.csv'
);

-- =============================================================================
-- 方法 3: 创建分区表并加载数据（推荐）
-- =============================================================================

-- 启用动态分区
SET hive.exec.dynamic.partition=true;
SET hive.exec.dynamic.partition.mode=nonstrict;

-- 从 CSV 创建临时视图，然后写入分区表
-- 在 Spark SQL Web UI 中执行：

-- 订单表（分区版）
CREATE TABLE IF NOT EXISTS e_commerce.orders_partitioned (
    order_id STRING,
    user_id BIGINT,
    amount DECIMAL(10, 2),
    status STRING,
    create_time TIMESTAMP
)
PARTITIONED BY (dt STRING)
STORED AS ORC;

-- 创建临时视图并加载数据
CREATE OR REPLACE TEMP VIEW orders_temp AS
SELECT
    order_id,
    user_id,
    amount,
    status,
    to_timestamp(create_time) as create_time,
    dt
FROM csv.`/home/jovyan/data/orders.csv`;

-- 将数据插入分区表
INSERT OVERWRITE TABLE e_commerce.orders_partitioned
PARTITION (dt)
SELECT * FROM orders_temp;

-- 验证数据加载
SELECT dt, COUNT(*) as count FROM e_commerce.orders_partitioned GROUP BY dt ORDER BY dt;

-- 用户行为表（分区版）
CREATE TABLE IF NOT EXISTS e_commerce.user_behavior_partitioned (
    user_id BIGINT,
    event_type STRING,
    page_id INT,
    timestamp TIMESTAMP
)
PARTITIONED BY (dt STRING)
STORED AS ORC;

CREATE OR REPLACE TEMP VIEW user_behavior_temp AS
SELECT
    user_id,
    event_type,
    page_id,
    to_timestamp(timestamp) as timestamp,
    dt
FROM csv.`/home/jovyan/data/user_behavior.csv`;

INSERT OVERWRITE TABLE e_commerce.user_behavior_partitioned
PARTITION (dt)
SELECT * FROM user_behavior_temp;

-- =============================================================================
-- 验证数据
-- =============================================================================

-- 查看数据库中的所有表
SHOW TABLES IN e_commerce;

-- 查看订单表数据
SELECT * FROM e_commerce.orders LIMIT 10;

-- 统计订单表总行数
SELECT COUNT(*) as total_orders FROM e_commerce.orders;

-- 查看用户行为表数据
SELECT * FROM e_commerce.user_behavior LIMIT 10;

-- 统计用户行为表总行数
SELECT COUNT(*) as total_behaviors FROM e_commerce.user_behavior;

-- 查看商品表数据
SELECT * FROM e_commerce.products LIMIT 10;

-- 统计商品表总行数
SELECT COUNT(*) as total_products FROM e_commerce.products;

-- 按日期统计订单
SELECT DATE(create_time) as order_date, COUNT(*) as order_count
FROM e_commerce.orders
GROUP BY DATE(create_time)
ORDER BY order_date;

-- =============================================================================
-- 推荐的分析示例
-- =============================================================================

-- 示例 1: 查看订单状态分布
SELECT
    status,
    COUNT(*) as order_count,
    ROUND(AVG(amount), 2) as avg_amount
FROM e_commerce.orders
GROUP BY status
ORDER BY order_count DESC;

-- 示例 2: 用户行为类型统计
SELECT
    event_type,
    COUNT(*) as event_count,
    COUNT(DISTINCT user_id) as unique_users
FROM e_commerce.user_behavior
GROUP BY event_type
ORDER BY event_count DESC;

-- 示例 3: 商品类别统计
SELECT
    category,
    COUNT(*) as product_count,
    ROUND(AVG(price), 2) as avg_price,
    SUM(stock) as total_stock
FROM e_commerce.products
GROUP BY category
ORDER BY product_count DESC;

-- 示例 4: 每日 GMV
SELECT
    DATE(create_time) as date,
    COUNT(*) as order_count,
    SUM(amount) as daily_gmv
FROM e_commerce.orders
GROUP BY DATE(create_time)
ORDER BY date;
