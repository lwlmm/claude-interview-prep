# 数据持久化与优雅关闭指南

## 📊 数据持久化机制

本项目采用**本地目录挂载**方式实现数据持久化，所有重要数据都保存在宿主机的本地目录中，即使容器被删除，数据也不会丢失。

### 持久化目录结构

```
/Users/mattyu/local_analysis/
├── data/          # 📁 CSV 源数据（已生成）
│   ├── orders.csv         - 10万条订单数据
│   ├── user_behavior.csv  - 100万条用户行为数据
│   └── products.csv       - 1000条商品数据
│
├── warehouse/     # 🏭 Hive 表数据（查询时生成）
│   └── [database_name].db/
│       └── [table_name]/
│           └── dt=2024-01-01/  - 分区数据
│
├── metastore/     # 🗄️ Hive 元数据（自动保存）
│   └── metastore_db/          - Derby 数据库文件
│
└── notebooks/     # 📓 Jupyter Notebook（手动保存）
    └── *.ipynb    - 你的分析代码
```

### 持久化验证方法

```bash
# 查看数据文件
ls -lh /Users/mattyu/local_analysis/data/

# 查看 Hive warehouse（需在 Jupyter 中创建表后）
ls -lh /Users/mattyu/local_analysis/warehouse/

# 查看 Metastore
du -sh /Users/mattyu/local_analysis/metastore/
```

## 🚀 数据持久化操作

### 在 Jupyter 中持久化数据

按照以下步骤操作：

1. **打开 Jupyter Notebook**
   ```bash
   # 如果服务未运行，先启动
   cd /Users/mattyu/local_analysis
   docker-compose up -d
   ```
   访问 http://localhost:8888

2. **创建可持久化的 Hive 表**

在 Jupyter 中运行以下代码：

```python
# 初始化 Spark
from pyspark.sql import SparkSession

spark = SparkSession.builder \
    .appName("Persistence Demo") \
    .enableHiveSupport() \
    .getOrCreate()

print("✅ Spark 初始化成功")

# 创建数据库
spark.sql("CREATE DATABASE IF NOT EXISTS my_analysis")
spark.sql("USE my_analysis")

# 读取 CSV 数据
orders_df = spark.read.csv("/home/jovyan/data/orders.csv",
                           header=True, inferSchema=True)

# 转换时间字段
from pyspark.sql.functions import to_timestamp
orders_df = orders_df.withColumn("create_time", to_timestamp("create_time"))

# 配置动态分区
spark.sql("SET hive.exec.dynamic.partition=true")
spark.sql("SET hive.exec.dynamic.partition.mode=nonstrict")

# 创建分区表并写入数据（自动持久化）
orders_df.write \
    .mode("overwrite") \
    .partitionBy("dt") \
    .format("orc") \
    .saveAsTable("my_analysis.orders")

print("✅ 订单表已创建并持久化")

# 验证持久化
result = spark.sql("SELECT COUNT(*) as cnt FROM my_analysis.orders")
total_rows = result.collect()[0]['cnt']
print(f"📊 总行数: {total_rows:,}")

# 查询分区信息
partitions = spark.sql("SHOW PARTITIONS my_analysis.orders")
print(f"📁 分区数量: {partitions.count()}")

spark.stop()
print("\n✅ 数据已成功持久化到 Hive!")
```

3. **验证持久化**

在服务停止后，检查本地目录：
```bash
# 应该能看到新建的表数据
ls /Users/mattyu/local_analysis/warehouse/my_analysis.db/
```

## 🔄 优雅关闭服务

### 方法 1：使用 Docker Compose 命令（推荐）

```bash
cd /Users/mattyu/local_analysis

# 1. 停止所有正在运行的 Kernel
#    在 Jupyter 中: Kernel -> Shut Down All Kernels

# 2. 停止容器（保留数据）
docker-compose stop

# 3. 下次启动时
docker-compose start

# 或完全停止并移除容器（数据仍然保留）
docker-compose down
```

### 方法 2：使用管理脚本

```bash
cd /Users/mattyu/local_analysis

# 查看数据持久化状态
./service_manager.sh persist

# 优雅关闭
./service_manager.sh stop

# 下次启动
./service_manager.sh start
```

### 方法 3：手动关闭

1. **在 Jupyter 中**：Kernel → Shut Down All Kernels
2. **在终端中**：
   ```bash
   docker-compose stop
   ```

## ✅ 重启后验证数据

### 重启服务并验证数据

```bash
# 1. 启动服务
cd /Users/mattyu/local_analysis
docker-compose up -d

# 2. 在 Jupyter 中验证
cat > /tmp/verify_persistence.py << 'EOF'
from pyspark.sql import SparkSession

spark = SparkSession.builder \
    .appName("Verify") \
    .enableHiveSupport() \
    .getOrCreate()

# 查看数据库
databases = spark.sql("SHOW DATABASES")
print("所有数据库:")
databases.show()

# 查看表
spark.sql("USE my_analysis")
tables = spark.sql("SHOW TABLES")
print("\nmy_analysis 数据库中的表:")
tables.show()

# 查询数据
count = spark.sql("SELECT COUNT(*) as cnt FROM my_analysis.orders")
print(f"\norders 表总行数: {count.collect()[0]['cnt']:,}")

spark.stop()
EOF

# 在 Jupyter 中运行上述代码
```

## 💡 最佳实践

### 1. 定期保存 Notebook
- 在 Jupyter 中：File → Save and Checkpoint
- 或使用快捷键：Cmd+S (Mac) / Ctrl+S (Windows/Linux)

### 2. 数据备份
```bash
# 备份所有数据（可选）
tar -czf pyspark_backup_$(date +%Y%m%d).tar.gz \
  /Users/mattyu/local_analysis/data/ \
  /Users/mattyu/local_analysis/warehouse/ \
  /Users/mattyu/local_analysis/metastore/ \
  /Users/mattyu/local_analysis/notebooks/
```

### 3. 持久化策略建议
- **CSV 数据**：已经持久化，无需担心
- **分析结果**：重要的分析结果使用 `df.write.saveAsTable()` 保存到 Hive
- **中间表**：临时表可以使用 `df.cache()` 提高性能，但记得 `df.unpersist()`
- **可视化图表**：使用 Matplotlib/Seaborn 生成的图表会自动在 Notebook 中保存

### 4. 检查点 (Checkpoint)
对于长时间运行的计算，可以使用检查点：
```python
spark.sparkContext.setCheckpointDir("/home/jovyan/work/checkpoints")
df_checkpointed = df.checkpoint()
```

## ⚠️ 注意事项

1. **不要删除本地目录**：`data/`、`warehouse/`、`metastore/`、`notebooks/` 包含所有数据

2. **定期停止 Kernel**：长时间不使用时，停止 Kernel 释放内存

3. **避免强制终止**：不要使用 `kill -9` 强制终止 Docker，这可能导致数据不一致

4. **磁盘空间**：监控磁盘空间，CSV 文件约 55MB，Hive 数据会占用更多空间

## 🚀 快速参考命令

```bash
cd /Users/mattyu/local_analysis

# 常用命令
./service_manager.sh start      # 启动
./service_manager.sh stop       # 停止
./service_manager.sh restart    # 重启
./service_manager.sh status     # 查看状态
./service_manager.sh logs       # 查看日志
./service_manager.sh persist    # 查看持久化状态
./service_manager.sh down       # 停止并移除容器

# 手动执行
docker-compose up -d           # 启动
docker-compose stop            # 停止
docker-compose restart         # 重启
docker-compose logs -f         # 实时日志
docker-compose down            # 停止并移除容器（数据保留）
```

## ✅ 验证清单

每次关闭前检查：
- [ ] 所有 Notebook 已保存 (File → Save and Checkpoint)
- [ ] 所有 Kernel 已停止 (Kernel → Shut Down All Kernels)
- [ ] 重要分析结果已保存到 Hive (使用 `saveAsTable`)
- [ ] 数据已备份（可选）

下次启动后检查：
- [ ] 服务正常启动 (docker-compose ps)
- [ ] Notebook 内容完整
- [ ] Hive 数据可访问 (spark.sql("SHOW DATABASES"))
- [ ] Spark UI 正常 (http://localhost:4040)
