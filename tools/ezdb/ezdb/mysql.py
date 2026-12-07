import atexit
import mysql.connector
import re
import subprocess
from contextlib import closing
from .config import read_config
from .paths import get_mariadb_client_path, get_mariadb_daemon_path

def open_connection():
    config = read_config()
    assert config["FEEDBACK_PASSWORD"] is not None, "No password found in config file"

    connection = mysql.connector.connect(
        user = config["FEEDBACK_LOGIN"],
        password = config["FEEDBACK_PASSWORD"],
        port = int(config["PORT"]),
        charset = "utf8mb4",  # 自定义修改：安装及升级连接支持四字节 UTF-8。
        collation = "utf8mb4_unicode_520_ci",
        raise_on_warnings = True,
    )

    connection.autocommit = True

    return closing(connection)

# We use custom things like delimiters, so we can't use the built-in cursor.execute
def execute_sql(sql: str):
    config = read_config()
    assert config is not None, "No config file found"
    assert config["FEEDBACK_PASSWORD"] is not None, "No password found in config file"

    subprocess.run(
        [
            str(get_mariadb_client_path()),
            "-u",
            config["FEEDBACK_LOGIN"],  # 自定义修改：迁移与结构检查使用同一数据库账号。
            "-p" + config["FEEDBACK_PASSWORD"],
            "--port",
            config["PORT"],
            "--default-character-set=utf8mb4",  # 自定义修改：按四字节 UTF-8 导入 SQL。
            "--database",
            config["FEEDBACK_DATABASE"],
        ],
        input = sql,
        encoding = "utf-8",
        check = True,
        stderr = subprocess.STDOUT,
    )

def quote_identifier(name: str) -> str:
    return "`" + name.replace("`", "``") + "`"  # 自定义修改：按 SQL 标识符规则引用库名和带前缀的表名。

def prefix_schema(sql: str, prefix: str) -> str:
    if not prefix:
        return sql
    # 自定义修改：仅替换建表、迁移和触发器中的对象引用，保留同名列及协议值。
    objects = r"(CREATE TABLE(?: IF NOT EXISTS)?|CREATE TRIGGER|ALTER TABLE|AFTER (?:UPDATE|INSERT|DELETE) ON|INSERT INTO|^UPDATE)"
    return re.sub(
        rf"\b{objects}(\s+)(?:`(\w+)`|(role_time_log)\b)",
        lambda match: match[1] + match[2] + quote_identifier(prefix + (match[3] or match[4])),
        sql, flags=re.IGNORECASE | re.MULTILINE,
    )

process = None
def start_daemon():
    global process
    if process is not None:
        return

    print("Starting MariaDB daemon...")
    config = read_config()
    assert config is not None, "No config file found"

    process = subprocess.Popen(
        [
            str(get_mariadb_daemon_path()),
            "--port",
            config["PORT"],
        ],
        stderr = subprocess.PIPE,
    )

    atexit.register(process.kill)
