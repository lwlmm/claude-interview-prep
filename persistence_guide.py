"""
PySpark 数据持久化完整指南
在 Jupyter Notebook 中运行这些代码
"""

# 1. 初始化 Spark
from pyspark.sql import SparkSession

spark = SparkSession.builder \
    .appName("Persistence Guide") \
    .enableHiveSupport() \
    .getOrCreate()

print("✅ Spark 初始化成功")

# 2. 创建数据库
spark.sql("CREATE DATABASE IF NOT EXISTS interview_practice")
spark.sql("USE interview_practice")
print("✅ 数据库创建成功")

# 3. 读取 CSV 数据并创建 Hive 表
orders_df = spark.read.csv("/home/jovyan/data/orders.csv", 
                           header=True, inferSchema=True)

# 转换时间字段
from pyspark.sql.functions import to_timestamp
orders_df = orders_df.withColumn("create_time", to_timestamp("create_time"))

# 创建分区表并写入数据
spark.sql("SET hive.exec.dynamic.partition=true")
spark.sql("SET hive.exec.dynamic.partition.mode=nonstrict")

orders_df.write \
    .mode("overwrite") \
    .partitionBy("dt") \
    .format("orc") \
    .saveAsTable("interview_practice.orders")

print("✅ 订单表创建并持久化成功")

# 4. 验证持久化
result = spark.sql("SELECT COUNT(*) as cnt FROM interview_practice.orders")
print(f"📊 订单表总行数: {result.collect()[0]['cnt']:,}")

# 5. 查询分区信息
partitions = spark.sql("SHOW PARTITIONS interview_practice.orders")
print(f"📁 分区数量: {partitions.count()}")

print("\n✅ 数据已成功持久化到 Hive!")
print("💾 数据保存在: /Users/mattyu/local_analysis/warehouse/")
print("💾 元数据保存在: /Users/mattyu/local_analysis/metastore/")

spark.stop()
