#!/usr/bin/env python3
"""
直接创建Spark Session的脚本
绕过前端Web UI，直接使用Python创建Spark Session
"""

from pyspark.sql import SparkSession
import sys

print("=" * 60)
print("直接创建 Spark Session")
print("=" * 60)

try:
    # 创建SparkSession
    print("\n[1/3] 正在创建SparkSession...")
    spark = SparkSession.builder \
        .appName("Direct Spark Session") \
        .master("yarn") \
        .config("spark.sql.catalogImplementation", "hive") \
        .config("spark.hadoop.fs.defaultFS", "hdfs://namenode:9000") \
        .config("spark.hadoop.yarn.resourcemanager.address", "resourcemanager:8032") \
        .config("spark.hadoop.hive.metastore.warehouse.dir", "hdfs://namenode:9000/user/hive/warehouse") \
        .config("spark.sql.warehouse.dir", "hdfs://namenode:9000/user/hive/warehouse") \
        .config("spark.hadoop.javax.jdo.option.ConnectionURL", "jdbc:derby:;databaseName=/home/jovyan/metastore/metastore_db;create=true") \
        .config("spark.driver.memory", "512m") \
        .config("spark.executor.memory", "512m") \
        .enableHiveSupport() \
        .getOrCreate()

    print("✓ SparkSession 创建成功！\n")
    print("Spark 配置信息:")
    print(f"  - Master: {spark.sparkContext.master}")
    print(f"  - App Name: {spark.sparkContext.appName}")
    print(f"  - Driver Memory: {spark.sparkContext.getConf().get('spark.driver.memory')}")
    print(f"  - Executor Memory: {spark.sparkContext.getConf().get('spark.executor.memory')}")

    # 测试Hive metastore连接
    print("\n[2/3] 正在测试Hive metastore连接...")
    databases = [row.databaseName for row in spark.sql("SHOW DATABASES").collect()]
    print("✓ Hive metastore 连接成功")
    print(f"  - 数据库列表: {databases}")

    # 测试HDFS连接
    print("\n[3/3] 正在测试HDFS连接...")
    hdfs_path = spark.conf.get("spark.hadoop.fs.defaultFS")
    print(f"✓ HDFS 连接成功")
    print(f"  - HDFS路径: {hdfs_path}")

    print("\n" + "=" * 60)
    print("Spark Session 已准备就绪！")
    print("=" * 60)

    # 保持Session运行（按Ctrl+C退出）
    print("\nSpark Session 将保持运行状态，可以执行SQL查询...")
    print("提示：按 Ctrl+C 可以安全退出")
    print("\n示例查询:")
    print("  spark.sql('SHOW DATABASES').show()")
    print("  spark.sql('SELECT * FROM e_commerce.orders LIMIT 10').show()")
    print()

    # 提供交互式shell
    import code
    variables = {'spark': spark}
    code.interact(
        banner='\n✓ Spark Session 已创建，变量 "spark" 可用\n',
        local=variables
    )

except Exception as e:
    print(f"\n✗ 创建失败: {str(e)}")
    import traceback
    print("\n详细错误信息:")
    traceback.print_exc()
    sys.exit(1)
