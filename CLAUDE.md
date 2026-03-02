# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This is a PySpark data analysis interview preparation platform designed for data engineers. It provides a Docker-based environment with Jupyter Notebook, PySpark with Hive support, and mock e-commerce datasets for practicing common interview questions.

## Key Commands

### Start the Environment
```bash
# Generate mock data (if not already present)
python data_generator.py

# Start PySpark container with Jupyter
docker-compose up -d

# View logs
docker-compose logs -f

# Stop the environment
docker-compose down
```

### Access Services
- Jupyter Notebook: http://localhost:8888
- Spark UI: http://localhost:4040 (only available after running Spark code)

### Helper Scripts
```bash
# Service management using the helper script
./service_manager.sh start    # Start services
./service_manager.sh stop     # Stop services gracefully
./service_manager.sh restart  # Restart services
./service_manager.sh status   # Check service status
./service_manager.sh logs     # View logs
./service_manager.sh persist  # Check data persistence status
./service_manager.sh down     # Stop and remove containers (data preserved)

# If Docker Hub is inaccessible, use proxy script
./pull_with_proxy.sh          # Pull image via proxy (http://192.168.8.11:7890)
```

## Architecture & Design

### Docker Container Stack
- **Base Image**: `jupyter/pyspark-notebook:latest` (Spark 3.5 with Hive support)
- **Container Name**: `pyspark-interview-prep`
- **Hive Metastore**: Derby (embedded, file-based at `/home/jovyan/metastore/`)
- **Warehouse**: Local directory at `/home/jovyan/warehouse/`
- **Exposed Ports**: 8888 (Jupyter), 4040 (Spark UI)

### Data Persistence Strategy
All critical data is persisted to local directories via volume mounts:
- `./data/` → `/home/jovyan/data/` (CSV source data)
- `./warehouse/` → `/home/jovyan/warehouse/` (Hive table data)
- `./metastore/` → `/home/jovyan/metastore/` (Derby metastore)
- `./notebooks/` → `/home/jovyan/work/` (Jupyter notebooks)

This ensures Hive tables and partitions survive container restarts.

### Docker Registry Configuration
The project uses Docker Hub (`jupyter/pyspark-notebook:latest`) by default. If you encounter network connectivity issues:

**Option 1: Use Docker Hub with proxy**
```bash
# Run the proxy script (configured with http://192.168.8.11:7890)
./pull_with_proxy.sh

# Then start services normally
docker-compose up -d
```

**Option 2: Switch to Alibaba Cloud registry**
Edit `docker-compose.yml` line 5:
```yaml
# Before:
image: jupyter/pyspark-notebook:latest

# After:
image: registry.cn-hangzhou.aliyuncs.com/jupyter/pyspark-notebook:latest
```

**Important**: When switching registries, ensure the image versions are compatible and update Claire Code settings accordingly.

### Generated Data Sets
Running `data_generator.py` creates three CSV files in `./data/`:
1. **orders.csv**: 100,000 rows of e-commerce orders (Jan-Mar 2024)
2. **user_behavior.csv**: 1,000,000 rows of user events
3. **products.csv**: 1,000 rows of product catalog data

Each CSV includes Chinese column names and realistic e-commerce values (amounts, categories, statuses).

### Key Spark Configuration
- `spark.sql.catalogImplementation=hive` - Enables Hive support
- `javax.jdo.option.ConnectionURL=jdbc:derby:;databaseName=/home/jovyan/metastore/metastore_db;create=true` - Derby connection string
- `hive.metastore.schema.verification=false` - Auto-creates metastore schema
- `datanucleus.schema.autoCreateAll=true` - Auto-creates required tables

## Development Guidelines

### Adding New Examples
When creating new examples in the Jupyter notebook:
1. Follow the existing structure: Hive DDL → Data Loading → Spark SQL queries → Performance optimization
2. Use the pre-generated datasets to ensure reproducibility
3. Include both Spark SQL and PySpark DataFrame API examples where relevant
4. For complex queries, use CTEs (WITH clauses) to improve readability
5. Show execution plans with `.explain()` when discussing performance

### Data Generator Modifications
The data generator uses fixed random seeds for reproducibility. Key parameters:
- `NUM_ORDERS = 100_000`
- `NUM_USER_BEHAVIORS = 1_000_000`
- `NUM_PRODUCTS = 1000`
- `NUM_USERS = 10_000`
- Date range: 2024-01-01 to 2024-03-31

When modifying the generator, maintain the partition column (`dt`) format as `YYYY-MM-DD` to match Hive partition expectations.

### Common Interview Patterns in Codebase
The notebook examples cover these high-frequency interview topics:
- **Window functions**: ROW_NUMBER, RANK, LAG/LEAD, NTILE for user ranking and period-over-period analysis
- **Complex aggregations**: Multi-level GROUP BY with multiple aggregation functions
- **CTEs**: Using WITH clauses for step-by-step query building
- **UDFs**: Python UDFs for custom business logic (user level classification)
- **Performance optimization**: Cache/persist, broadcast joins, partition pruning
- **Date operations**: DATEDIFF, date arithmetic for retention and cohort analysis

## Common Issues & Solutions

### Spark UI Not Accessible (HTTP 502)
Spark UI only starts when SparkSession is created and a job is running. To access it:
1. Run Spark code in Jupyter that creates a SparkSession
2. Execute a Spark action (e.g., `df.show()`, `spark.sql("SELECT 1").collect()`)
3. Spark UI becomes available at http://localhost:4040
4. UI remains accessible while Spark context is active

### NameError: name 'spark' is not defined
This occurs when trying to use `spark` before initializing it. Always run this first:
```python
from pyspark.sql import SparkSession

spark = SparkSession.builder \
    .appName("Practice") \
    .enableHiveSupport() \
    .getOrCreate()
```

### Derby Database Connection Errors
If you see "Failed to start database" errors:
- Check metastore directory permissions: `chmod 777 metastore/`
- If issue persists, stop container and remove metastore: `rm -rf metastore/*`
- Restart container: `docker-compose up -d`
- Metastore will be recreated automatically

## Service Management Commands

### Using service_manager.sh (Recommended)

The project provides convenient service management scripts:

```bash
# Start all services (automatically checks ports and creates data directories)
./service_manager.sh start

# Stop services (keeps data and container configuration)
./service_manager.sh stop

# Restart all services
./service_manager.sh restart

# Restart specific service (e.g., spark-sql-ui)
docker-compose restart spark-sql-ui

# Check service status
docker-compose ps

# View realtime logs
docker-compose logs -f spark-sql-ui

# Stop and remove containers (data will be preserved in local directories)
./service_manager.sh down
```

### Native Docker Compose Commands (Alternative)

If not using the management script, you can use native Docker Compose commands:

```bash
# Start services
docker-compose up -d

# View logs
docker-compose logs -f

# Stop services while keeping containers
docker-compose stop

# Stop services and remove containers
docker-compose down

# Restart specific service
docker-compose restart spark-sql-ui

# Restart all services
docker-compose restart

# Enter container for debugging
docker exec -it pyspark-interview-prep bash

# Stop and clean all data (use with caution!)
docker-compose down -v
rm -rf data warehouse metastore notebooks
```

## Verification Checklist

After making changes, verify:
1. Container starts successfully: `docker-compose up -d` (no errors in logs)
2. Jupyter is accessible at localhost:8888
3. SparkSession can be created without errors
4. Can create Hive database: `spark.sql("CREATE DATABASE test")`
5. Can read generated CSV files from `/home/jovyan/data/`
6. Can create partitioned tables and insert data
7. Tables persist after container restart (check `./metastore/metastore_db/`)
8. Spark SQL window functions execute without errors
9. UDF registration works correctly
10. Spark UI is accessible after running Spark code

## Customer Requirements
1. CLAUDE.md's changes should be synced and recorded to CLAUDE_zh.md
2. After each conversation improving features or modifying code, log changes to DEV_LOG.md and inform user that changes have been recorded
## Known Issues and Limitations

### YARN Cluster Integration (Open Issue)

**Status**: Degraded - YARN ResourceManager is unstable and enters SafeMode repeatedly, preventing reliable Spark on YARN execution.

**Symptoms**:
- YARN ResourceManager container exits with Exit Code 255
- NameNode enters SafeMode extension repeatedly during ResourceManager startup
- Error: `SafeModeException: Cannot create directory /yarn/state/FSRMStateRoot/RMDTSecretManagerRoot. Name node is in safe mode.`
- YARN UI at http://localhost:8088 intermittently unavailable
- Web UI Spark sessions use local[*] mode instead of YARN

**Impact**:
- Spark SQL Web UI cannot connect to YARN cluster
- Web UI queries use isolated local Spark sessions
- Cannot distribute Spark jobs across cluster
- Hive metastore not shared between Jupyter and Web UI

**Root Cause Analysis**:
1. NameNode enters SafeMode extension during ResourceManager initialization
2. ResourceManager attempts to create directories in HDFS while NameNode is in SafeMode
3. SafeMode triggers repeatedly due to ongoing HDFS operations during startup
4. Hadoop cluster services have circular dependencies during initialization

**Workaround**:
Use command-line Spark from Jupyter container which works correctly:
```bash
docker exec pyspark-interview-prep spark-sql --database e_commerce -e "SELECT * FROM orders LIMIT 10"
```

**Attempted Fixes**:
- Updated spark_sql_ui.py with YARN configuration
- Created Hadoop configuration files (core-site.xml, yarn-site.xml, hdfs-site.xml, mapred-site.xml)
- Modified Docker configuration to mount Hadoop configs
- Created /opt/hadoop/etc/hadoop directory in spark-sql-ui container
- Forced NameNode to leave SafeMode multiple times
- Restarted all Hadoop services multiple times

**Next Steps**:
This is a complex Hadoop/YARN configuration issue that requires deeper investigation:
1. Increase NameNode_safe mode threshold values
2. Add startup dependencies/ordering between services
3. Consider using persistent HDFS data volumes
4. Investigate using external metastore (MySQL/PostgreSQL) instead of Derby
5. Consider simplifying architecture to remove YARN dependency for interview prep use case

**Files Related to Issue**:
- spark_sql_ui.py (lines 22-38): YARN configuration
- docker-compose.yml (lines 109-124): Spark and Hadoop environment variables
- SPARK_YARN_FIX.md: Complete documentation of attempted fixes
- DEV_LOG.md (v2.2.0): Previous fix attempts and results
- docker-compose.yml.backup: Backup before YARN configuration changes

