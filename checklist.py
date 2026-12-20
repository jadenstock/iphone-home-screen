"""Build an offline review sheet. Never connects to a device."""
import csv
import json
import sys
from pathlib import Path


def render(plan):
    rows, seen = [], set()
    with plan.open(encoding="utf-8-sig", newline="") as source:
        reader = csv.reader(source, strict=True)
        if next(reader, []) != ["page", "folder", "app"]:
            raise ValueError("Expected header page,folder,app")
        for row in reader:
            fields = [s.strip() for s in row]
            if len(fields) != 3 or not all(fields):
                raise ValueError(f"Check fields at line {reader.line_num}")
            key = fields[2].casefold()
            if key in seen:
                raise ValueError(f"Duplicate app at line {reader.line_num}")
            seen.add(key)
            rows.append(fields)
    if not rows:
        raise ValueError("Plan is empty")
    data = json.dumps(rows).replace("<", r"\u003c")
    template = Path(__file__).with_name("template.html").read_text(encoding="utf-8")
    return template.replace("__ROWS__", data)


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit("Usage: python3 checklist.py PLAN.csv > checklist.html")
    try:
        print(render(Path(sys.argv[1])))
    except (ValueError, OSError, csv.Error) as error:
        sys.exit(str(error))
