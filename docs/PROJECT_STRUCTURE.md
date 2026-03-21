# PySpark Interview Prep Platform - Project Structure

## Core Application Files
- **spark_sql_ui.py**: Flask Web application (3,500+ lines)
- **data_generator.py**: Mock data generator for interview questions
- **service_manager.sh**: Unified service management script
- **pull_with_proxy.sh**: Docker image pulling with proxy

## Configuration Files
- **docker-compose.yml**: Complete Docker stack configuration
- **Dockerfile.spark-sql-ui**: Web UI container definition
- **hadoop.env**: Hadoop environment variables
- **hadoop-config/**: YARN/HDFS configuration files (4 XML files)

## Documentation (800+ lines total)
- **README.md**: Main project documentation (549 lines)
- **CLAUDE.md**: Developer guide with known issues (287 lines)
- **DEV_LOG.md**: Detailed change log (1,451 lines)
- **SPARK_YARN_FIX.md**: YARN integration issue documentation
- **PERSISTENCE_GUIDE.md**: Data persistence guide
- **QUICKSTART_LOAD_DATA.md**: Quick start guide

## SQL Examples
- **hive_ddl_examples.sql**: Hive table creation examples
- **hive_load_commands.sql**: Hive data loading examples

## Data Directories
- **data/**: Source CSV files (orders, user_behavior, products)
- **warehouse/**: Hive table data (persistent)
- **metastore/**: Hive metastore Derby DB (persistent)
- **notebooks/**: Jupyter notebooks (persistent)
- **spark-events/**: Spark event logs for History Server
- **hadoop/**: HDFS NameNode/DataNode data (persistent)

## Templates
- **templates/**: HTML templates for Web UI (4 files)

## Clean-up Status
✅ Removed obsolete shell scripts
✅ Consolidated service management to service_manager.sh
✅ Added comprehensive YARN issue documentation
✅ Verified project structure and file organization
