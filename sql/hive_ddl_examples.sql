-- =============================================================================
-- Hive DDL - 创建电商数据表
-- 使用 data_generator.py 生成的示例数据
-- =============================================================================

-- 1. 创建数据库
CREATE DATABASE IF NOT EXISTS e_commerce;
USE e_commerce;

-- 2. 创建订单表（分区表）
CREATE TABLE IF NOT EXISTS orders (
    order_id STRING COMMENT '订单ID',
    user_id BIGINT COMMENT '用户ID',
    amount DECIMAL(10, 2) COMMENT '订单金额',
    status STRING COMMENT '订单状态',
    create_time TIMESTAMP COMMENT '创建时间'
)
PARTITIONED BY (dt STRING COMMENT '分区日期 (YYYY-MM-DD)')
ROW FORMAT DELIMITED
FIELDS TERMINATED BY ','
STORED AS TEXTFILE
LOCATION '/data/orders'
TBLPROPERTIES (
    'skip.header.line.count' = '1',
    'serialization.null.format' = ''
);

-- 3. 创建用户行为表（分区表）
CREATE TABLE IF NOT EXISTS user_behavior (
    user_id BIGINT COMMENT '用户ID',
    event_type STRING COMMENT '行为类型 (page_view, click, add_to_cart, purchase, search)',
    page_id INT COMMENT '页面ID',
    timestamp TIMESTAMP COMMENT '时间戳'
)
PARTITIONED BY (dt STRING COMMENT '分区日期 (YYYY-MM-DD)')
ROW FORMAT DELIMITED
FIELDS TERMINATED BY ','
STORED AS TEXTFILE
LOCATION '/data/user_behavior'
TBLPROPERTIES (
    'skip.header.line.count' = '1',
    'serialization.null.format' = ''
);

-- 4. 创建商品维度表（非分区）
CREATE TABLE IF NOT EXISTS products (
    sku_id STRING COMMENT '商品ID',
    category STRING COMMENT '商品类别',
    price DECIMAL(10, 2) COMMENT '价格',
    stock INT COMMENT '库存'
)
ROW FORMAT DELIMITED
FIELDS TERMINATED BY ','
STORED AS TEXTFILE
LOCATION '/data/products'
TBLPROPERTIES (
    'skip.header.line.count' = '1',
    'serialization.null.format' = ''
);

-- 5. 创建 ORC 格式的内部表（用于优化查询性能）
-- 订单表 ORC 版本（支持事务和更好的压缩）
CREATE TABLE IF NOT EXISTS orders_orc (
    order_id STRING,
    user_id BIGINT,
    amount DECIMAL(10, 2),
    status STRING,
    create_time TIMESTAMP
)
PARTITIONED BY (dt STRING)
STORED AS ORC
TBLPROPERTIES (
    'orc.compress' = 'ZLIB',
    'orc.create.index' = 'true'
);

-- 用户行为表 ORC 版本
CREATE TABLE IF NOT EXISTS user_behavior_orc (
    user_id BIGINT,
    event_type STRING,
    page_id INT,
    timestamp TIMESTAMP
)
PARTITIONED BY (dt STRING)
STORED AS ORC;

-- 商品表 ORC 版本
CREATE TABLE IF NOT EXISTS products_orc (
    sku_id STRING,
    category STRING,
    price DECIMAL(10, 2),
    stock INT
)
STORED AS ORC;

-- 6. 创建常用分析视图
-- 每日订单统计视图
CREATE OR REPLACE VIEW daily_orders AS
SELECT
    dt,
    COUNT(*) as order_count,
    COUNT(DISTINCT user_id) as unique_users,
    SUM(amount) as total_amount,
    AVG(amount) as avg_amount
FROM orders
GROUP BY dt
ORDER BY dt;

-- 用户行为统计视图
CREATE OR REPLACE VIEW daily_user_behavior AS
SELECT
    dt,
    event_type,
    COUNT(*) as event_count,
    COUNT(DISTINCT user_id) as unique_users
FROM user_behavior
GROUP BY dt, event_type;

-- 热门商品类别视图
CREATE OR REPLACE VIEW popular_categories AS
SELECT
    p.category,
    COUNT(o.order_id) as order_count,
    SUM(o.amount) as total_revenue
FROM orders o
JOIN products p ON o.order_id = p.sku_id
GROUP BY p.category
ORDER BY total_revenue DESC;
