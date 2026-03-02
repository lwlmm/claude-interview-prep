# 数据加载快速入门指南

## 最简单的方法（推荐）

### 在 Spark SQL Web UI 中执行以下命令：

1. **访问 Web UI**
   ```
   http://localhost:8501
   ```

2. **创建 Spark Session**（如果尚未创建）
   - 点击 "Spark Session 管理"
   - 点击 "创建 Session"
   - 使用默认的 local[*] 配置

3. **在 SQL 查询界面执行以下命令：**

```sql
-- 创建数据库
CREATE DATABASE IF NOT EXISTS e_commerce;

-- 创建订单表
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

-- 创建用户行为表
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

-- 创建商品表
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
```

4. **验证数据加载**

```sql
-- 查看数据库中的表
SHOW TABLES IN e_commerce;

-- 查看订单表数据（前10行）
SELECT * FROM e_commerce.orders LIMIT 10;

-- 统计订单总数
SELECT COUNT(*) as total_orders FROM e_commerce.orders;

-- 查看用户行为表数据
SELECT * FROM e_commerce.user_behavior LIMIT 10;

-- 查看商品表数据
SELECT * FROM e_commerce.products LIMIT 10;
```

## 数据验证查询

### 订单数据分析
```sql
-- 按状态统计订单
SELECT status, COUNT(*) as count
FROM e_commerce.orders
GROUP BY status;

-- 每日订单量和GMV
SELECT DATE(create_time) as date,
       COUNT(*) as order_count,
       SUM(amount) as gmv
FROM e_commerce.orders
GROUP BY DATE(create_time)
ORDER BY date;
```

### 用户行为分析
```sql
-- 行为类型分布
SELECT event_type, COUNT(*) as count
FROM e_commerce.user_behavior
GROUP BY event_type;

-- 每日活跃用户
SELECT DATE(timestamp) as date,
       COUNT(DISTINCT user_id) as dau
FROM e_commerce.user_behavior
GROUP BY DATE(timestamp)
ORDER BY date;
```

### 商品分析
```sql
-- 商品类别分布
SELECT category, COUNT(*) as product_count
FROM e_commerce.products
GROUP BY category;

-- 价格区间统计
SELECT
    CASE
        WHEN price < 100 THEN '<100'
        WHEN price < 500 THEN '100-500'
        WHEN price < 1000 THEN '500-1000'
        ELSE '>1000'
    END as price_range,
    COUNT(*) as count
FROM e_commerce.products
GROUP BY price_range;
```

## 高级：创建分区表（性能优化）

如果需要更好的查询性能，可以创建分区表：

```sql
-- 创建分区表
CREATE TABLE e_commerce.orders_partitioned (
    order_id STRING,
    user_id BIGINT,
    amount DECIMAL(10, 2),
    status STRING,
    create_time TIMESTAMP
)
PARTITIONED BY (dt STRING)
STORED AS ORC;

-- 从临时视图加载数据到分区表
INSERT OVERWRITE TABLE e_commerce.orders_partitioned
PARTITION (dt)
SELECT
    order_id,
    user_id,
    amount,
    status,
    to_timestamp(create_time) as create_time,
    dt
FROM csv.`/home/jovyan/data/orders.csv`;

-- 查询分区表
SELECT * FROM e_commerce.orders_partitioned
WHERE dt = '2024-01-15';
```

## 常见问题

### Q1: 表创建成功但没有数据？
检查 CSV 文件路径是否正确：
```sql
-- 在 spark-sql-ui 容器中检查文件
!ls -lh /home/jovyan/data/
```

### Q2: 查询报错或数据格式不对？
检查 CSV 文件的列名和数据类型：
```sql
-- 查看CSV文件的前几行
SELECT * FROM csv.`/home/jovyan/data/orders.csv` LIMIT 5;
```

### Q3: 如何重新加载数据？
删除表后重新创建：
```sql
DROP TABLE e_commerce.orders;
-- 然后重新执行创建表的命令
```

### Q4: 查询速度慢？
- 使用 ORC 格式代替 CSV
- 对常用查询字段创建分区
- 对常用过滤字段创建索引

## 完整 DDL 文件位置

详细的数据库定义语言文件：
- `./hive_ddl_examples.sql` - 完整的 DDL 示例
- `./hive_load_commands.sql` - 数据加载命令和示例查询
