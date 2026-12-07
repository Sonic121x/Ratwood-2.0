import re
from dataclasses import dataclass
from .paths import get_changelog_path

@dataclass
class Change:
    major_version: int
    minor_version: int
    sql: str | None

def get_changes() -> list[Change]:
    changelog = get_changelog_path().read_text(encoding="utf-8")
    # 自定义修改：按版本边界读取 SQL，缺少可执行代码块的历史步骤交由服主处理。
    headers = list(re.finditer(r"^Version (\d+)\.(\d+)\b[^\n]*", changelog, re.MULTILINE))
    changes = []
    for index, header in enumerate(headers):
        end = headers[index + 1].start() if index + 1 < len(headers) else len(changelog)
        block = re.search(r"^```sql[ \t]*\n(.+?)^```[ \t]*$", changelog[header.end():end], re.MULTILINE | re.DOTALL)
        changes.append(Change(int(header[1]), int(header[2]), block[1].strip() if block else None))
    return sorted(changes, key=lambda change: (change.major_version, change.minor_version))
