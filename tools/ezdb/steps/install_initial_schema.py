from contextlib import closing
import re
from ..ezdb.config import read_config
from ..ezdb.mysql import execute_sql, open_connection, prefix_schema, quote_identifier, start_daemon
from ..ezdb.paths import get_initial_schema_path
from .step import Step

class InstallInitialSchema(Step):
    @staticmethod
    def should_run() -> bool:
        start_daemon()
        config = read_config()
        database = config["FEEDBACK_DATABASE"]
        revision = config.get("FEEDBACK_TABLEPREFIX", "") + "schema_revision"
        with open_connection() as connection, closing(connection.cursor()) as cursor:
            # 自定义修改：精确识别当前前缀，避免把未登记版本的旧库当作空库重新导入。
            cursor.execute("SELECT 1 FROM information_schema.schemata WHERE schema_name = %s", (database,))
            if cursor.fetchone() is None:
                return True
            cursor.execute("USE " + quote_identifier(database))
            cursor.execute("SHOW TABLES")
            if not cursor.fetchall():
                return True
            cursor.execute("SELECT 1 FROM " + quote_identifier(revision) + " LIMIT 1")
            if cursor.fetchone() is None:
                raise RuntimeError(f"{revision} is empty. Verify the existing schema version before upgrading.")
        return False

    @staticmethod
    def run(args):
        print("Installing initial schema...")
        config = read_config()
        database = config["FEEDBACK_DATABASE"]
        with open_connection() as connection, closing(connection.cursor()) as cursor:
            cursor.execute("SELECT 1 FROM information_schema.schemata WHERE schema_name = %s", (database,))
            if cursor.fetchone() is None:
                cursor.execute(f"CREATE DATABASE {quote_identifier(database)} CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_520_ci")  # 自定义修改：新游戏库显式使用四字节字符集。

        schema = get_initial_schema_path().read_text(encoding="utf-8")
        schema = re.sub(r"^DROP TABLE IF EXISTS [^\n]+;\n", "", schema, flags=re.MULTILINE)  # 自定义修改：自动新装遇到已有表时停止，保护已有数据。
        schema = schema.replace("CREATE TABLE IF NOT EXISTS", "CREATE TABLE")
        execute_sql(prefix_schema(schema, config.get("FEEDBACK_TABLEPREFIX", "")))  # 自定义修改：建表脚本在末尾写入与表前缀一致的版本记录。
