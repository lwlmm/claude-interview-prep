#!/usr/bin/env python3
"""
Spark SQL Web UI
提供 Spark Session 管理和 Ad-hoc SQL 查询功能的 Web 界面
"""

from flask import Flask, render_template, request, jsonify, session
from pyspark.sql import SparkSession
import json
import os
import threading
from datetime import datetime

app = Flask(__name__)
app.secret_key = 'spark-sql-ui-secret-key'

# 全局 SparkSession 存储
spark_sessions = {}
session_lock = threading.Lock()

# 默认 Spark 配置 (连接 YARN 集群)
DEFAULT_SPARK_CONFIG = {
    'spark.app.name': 'Spark SQL UI',
    'spark.master': 'yarn',  # 使用 YARN 集群模式
    'spark.deploy.mode': 'client',
    'spark.sql.catalogImplementation': 'hive',

    # YARN 配置（使用 hostname，通过 Docker DNS 解析）
    'spark.hadoop.yarn.resourcemanager.hostname': 'resourcemanager',
    'spark.hadoop.yarn.resourcemanager.address': 'resourcemanager:8032',
    'spark.hadoop.yarn.resourcemanager.scheduler.address': 'resourcemanager:8030',

    # HDFS 配置
    'spark.hadoop.fs.defaultFS': 'hdfs://namenode:9000',

    # Hive 和 Metastore 配置（使用 spark.hadoop 前缀）
    'spark.hadoop.hive.metastore.warehouse.dir': 'hdfs://namenode:9000/user/hive/warehouse',
    'spark.sql.warehouse.dir': 'hdfs://namenode:9000/user/hive/warehouse',
    'spark.hadoop.javax.jdo.option.ConnectionURL': 'jdbc:derby:;databaseName=/home/jovyan/metastore/metastore_db;create=true',
    'spark.hadoop.javax.jdo.option.ConnectionDriverName': 'org.apache.derby.jdbc.EmbeddedDriver',
    'spark.hadoop.hive.metastore.schema.verification': 'false',
    'spark.hadoop.datanucleus.schema.autoCreateAll': 'true',

    # Spark History Server 配置（先注释掉，等YARN连接稳定后再启用）
    # 'spark.eventLog.enabled': 'true',
    # 'spark.eventLog.dir': 'hdfs://namenode:9000/spark-logs',
    # 'spark.yarn.historyServer.address': 'http://spark-history:18080',

    # Resource 配置（适配 Docker 容器限制）
    'spark.sql.shuffle.partitions': '2',
    'spark.default.parallelism': '2',
    'spark.driver.memory': '512m',
    'spark.executor.memory': '512m',
    'spark.executor.cores': '1',
    'spark.executor.instances': '1'  # 减少 executor 数量
}

@app.route('/')
def index():
    """主页面 - 显示所有可用 UI 链接"""
    # 获取当前session的Spark UI链接
    spark_ui_url = "http://localhost:4040"

    if 'spark_session_id' in session:
        session_id = session['spark_session_id']
        with session_lock:
            if session_id in spark_sessions:
                spark = spark_sessions[session_id]['spark']
                try:
                    # 获取Spark UI链接
                    ui_web_url = spark.sparkContext.getConf().get('spark.org.apache.hadoop.yarn.server.webproxy.amfilter.AmIpFilter.param.PROXY_URI_BASES', None)
                    if ui_web_url:
                        spark_ui_url = ui_web_url.split(',')[0] if ',' in ui_web_url else ui_web_url
                except:
                    pass

    return render_template('index.html',
                         active_session='spark_session_id' in session,
                         session_id=session.get('spark_session_id'),
                         spark_ui_url=spark_ui_url)

@app.route('/spark/session')
def spark_session_page():
    """Spark Session 管理页面"""
    return render_template('spark_session.html',
                         active_session='spark_session_id' in session,
                         session_id=session.get('spark_session_id'))

@app.route('/sql/query')
def sql_query_page():
    """SQL 查询页面"""
    if 'spark_session_id' not in session:
        return render_template('error.html', message='请先创建 Spark Session')

    session_id = session['spark_session_id']
    if session_id not in spark_sessions:
        return render_template('error.html', message='Spark Session 已失效，请重新创建')

    return render_template('sql_query_v2.html', session_id=session_id)

@app.route('/api/spark/create', methods=['POST'])
def create_spark_session():
    """创建 Spark Session"""
    try:
        print(f"\n{'='*60}")
        print(f"[API] Creating Spark Session at {datetime.now()}")
        print(f"{'='*60}")

        data = request.get_json()
        print(f"[API] Received data: {json.dumps(data, indent=2)[:500]}...")

        custom_config = data.get('config', {})
        print(f"[API] Custom config: {json.dumps(custom_config, indent=2)}")

        # 合并默认配置和自定义配置
        spark_config = DEFAULT_SPARK_CONFIG.copy()
        spark_config.update(custom_config)
        print(f"[API] Final config: {json.dumps(spark_config, indent=2)}")

        # 生成 session ID
        import uuid
        session_id = str(uuid.uuid4())
        print(f"[API] Generated session ID: {session_id}")

        # 创建 SparkSession
        print(f"[API] Building SparkSession...")
        builder = SparkSession.builder
        for key, value in spark_config.items():
            print(f"[API]   Config: {key} = {value}")
            builder = builder.config(key, value)
        builder = builder.enableHiveSupport()

        print(f"[API] Creating SparkSession...")
        spark = builder.getOrCreate()
        print(f"[API] ✓ SparkSession created successfully!")
        print(f"[API]   Master: {spark.sparkContext.master}")
        print(f"[API]   App Name: {spark.sparkContext.appName}")

        # 存储 session
        with session_lock:
            spark_sessions[session_id] = {
                'spark': spark,
                'config': spark_config,
                'created_at': datetime.now(),
                'last_used': datetime.now()
            }
        print(f"[API] Session stored in spark_sessions dict")

        # 保存到 Flask session
        session['spark_session_id'] = session_id
        print(f"[API] Session ID saved to Flask session")
        print(f"{'='*60}\n")

        return jsonify({
            'success': True,
            'session_id': session_id,
            'config': spark_config
        })

    except Exception as e:
        import traceback
        error_msg = f"{str(e)}\n{traceback.format_exc()}"
        print(f"\n[ERROR] Failed to create Spark Session:\n{error_msg}\n")
        return jsonify({
            'success': False,
            'error': str(e)
        }), 500

@app.route('/api/spark/stop', methods=['POST'])
def stop_spark_session():
    """停止 Spark Session"""
    try:
        if 'spark_session_id' not in session:
            return jsonify({'success': False, 'error': 'No active session'})

        session_id = session['spark_session_id']

        with session_lock:
            if session_id in spark_sessions:
                spark_info = spark_sessions[session_id]
                spark_info['spark'].stop()
                del spark_sessions[session_id]

        session.pop('spark_session_id', None)

        return jsonify({'success': True})

    except Exception as e:
        return jsonify({
            'success': False,
            'error': str(e)
        }), 500

@app.route('/api/spark/status')
def get_spark_status():
    """获取 Spark Session 状态"""
    if 'spark_session_id' not in session:
        return jsonify({'active': False})

    session_id = session['spark_session_id']

    with session_lock:
        if session_id in spark_sessions:
            info = spark_sessions[session_id]
            return jsonify({
                'active': True,
                'session_id': session_id,
                'config': info['config'],
                'created_at': info['created_at'].isoformat(),
                'last_used': info['last_used'].isoformat()
            })

    return jsonify({'active': False})

@app.route('/api/sql/execute', methods=['POST'])
def execute_sql():
    """执行 SQL 查询"""
    try:
        if 'spark_session_id' not in session:
            return jsonify({'success': False, 'error': 'No active Spark Session'}), 400

        session_id = session['spark_session_id']

        with session_lock:
            if session_id not in spark_sessions:
                return jsonify({'success': False, 'error': 'Spark Session expired'}), 400

            spark_info = spark_sessions[session_id]
            spark = spark_info['spark']
            spark_info['last_used'] = datetime.now()

        data = request.get_json()
        sql = data.get('sql', '').strip()

        if not sql:
            return jsonify({'success': False, 'error': 'SQL is required'}), 400

        # 执行查询
        result_df = spark.sql(sql)

        # 获取结果（限制为1000行）
        results = result_df.limit(1000).collect()

        # 转换结果为字典列表
        result_data = [row.asDict() for row in results]

        # 计算总行数（对于有GROUP BY的查询，count()可能会失败）
        total_rows = len(result_data)
        try:
            total_rows = result_df.count()
        except:
            # 如果count()失败，使用limit后的数量
            total_rows = len(result_data)

        return jsonify({
            'success': True,
            'schema': result_df.schema.simpleString(),
            'row_count': len(result_data),
            'total_rows': total_rows,
            'data': result_data
        })

    except Exception as e:
        import traceback
        error_msg = f"{str(e)}\n{traceback.format_exc()}"
        print(f"SQL Execution Error: {error_msg}")
        return jsonify({
            'success': False,
            'error': str(e)
        }), 500

@app.route('/api/sql/tables')
def get_tables():
    """获取 Hive 表列表"""
    try:
        if 'spark_session_id' not in session:
            return jsonify({'success': False, 'error': 'No active Spark Session'}), 400

        session_id = session['spark_session_id']

        with session_lock:
            if session_id not in spark_sessions:
                return jsonify({'success': False, 'error': 'Spark Session expired'}), 400

            spark = spark_sessions[session_id]['spark']

        # 获取数据库列表
        databases = []
        try:
            databases = [row.databaseName for row in spark.sql("SHOW DATABASES").collect()]
        except Exception as e:
            print(f"Error getting databases: {e}")
            databases = []

        tables_info = {}
        if databases:
            for db in databases:
                if db in ['default', 'information_schema']:  # 跳过系统数据库
                    continue
                try:
                    spark.sql(f"USE {db}")
                    tables = spark.sql("SHOW TABLES").collect()
                    tables_info[db] = [row.tableName for row in tables if not row.isTemporary]
                except Exception as e:
                    print(f"Error getting tables from {db}: {e}")
                    tables_info[db] = []

            # 切换回默认数据库
            try:
                spark.sql("USE default")
            except:
                pass

        return jsonify({
            'success': True,
            'databases': databases,
            'tables': tables_info
        })

    except Exception as e:
        import traceback
        error_msg = f"{str(e)}\n{traceback.format_exc()}"
        print(error_msg)  # 打印到控制台
        return jsonify({
            'success': False,
            'error': error_msg
        }), 500

if __name__ == '__main__':
    # 创建模板目录
    os.makedirs('templates', exist_ok=True)

    # 自动恢复 Session 管理
    def auto_recover_session():
        """自动恢复 Spark Session 管理"""
        print("[*] 启动 Spark Session 自动恢复管理...")

        # 清理之前可能存在的临时 session 文件
        import shutil
        if os.path.exists('/tmp/spark*'):
            import glob
            for path in glob.glob('/tmp/spark*'):
                try:
                    if os.path.isdir(path):
                        shutil.rmtree(path)
                    else:
                        os.remove(path)
                except:
                    pass

        print("[*] Spark Session 自动恢复管理已就绪")
        print("[*] 提示：如需手动创建 Session，请访问 /spark/session 页面")

    auto_recover_session()

    # 启动应用
    app.run(host='0.0.0.0', port=8501, debug=True)
