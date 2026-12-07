from contextlib import closing
from ..ezdb.changes import get_changes
from ..ezdb.config import read_config
from ..ezdb.mysql import execute_sql, open_connection, prefix_schema, quote_identifier
from ..ezdb.paths import get_root_path
from .step import Step

class UpdateSchema(Step):
    @staticmethod
    def should_run() -> bool:
        return True

    @staticmethod
    def run(args):
        config = read_config()
        prefix = config.get("FEEDBACK_TABLEPREFIX", "")
        revision = quote_identifier(prefix + "schema_revision")
        with open_connection() as connection, closing(connection.cursor()) as cursor:
            cursor.execute("USE " + quote_identifier(config["FEEDBACK_DATABASE"]))
            cursor.execute(f"SELECT major, minor FROM {revision} ORDER BY major DESC, minor DESC LIMIT 1")
            major, minor = cursor.fetchone()

        changes = get_changes()
        if major != changes[-1].major_version or minor > changes[-1].minor_version:
            raise RuntimeError(f"Unsupported database version {major}.{minor}")
        for change in changes:
            if change.major_version != major or change.minor_version <= minor:
                continue
            if change.minor_version != minor + 1 or not change.sql:
                raise RuntimeError(f"Manual migration required after {major}.{minor}. See SQL/database_changelog.txt.")
            print(f"Running change {major}.{change.minor_version}")
            if change.sql == "SOURCE SQL/upgrade_5_13.sql":
                # 自定义修改：复用服主执行的 SQL，其内部只在全部转换成功后登记版本。
                migration = (get_root_path() / "SQL" / "upgrade_5_13.sql").read_text(encoding="utf-8")
                prefix_hex = prefix.encode("utf-8").hex()
                execute_sql(f"SET @ratwood_prefix = CONVERT(X'{prefix_hex}' USING utf8mb4);\n" + migration)
            else:
                # 自定义修改：按升序应用历史 SQL，使用当前前缀，并在同一批次末尾登记该步。
                sql = prefix_schema(change.sql, prefix)
                execute_sql(f"{sql}\nINSERT INTO {revision} (major, minor) VALUES ({major}, {change.minor_version});")
            minor = change.minor_version
