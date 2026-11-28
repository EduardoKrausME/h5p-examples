#!/usr/bin/env python3
"""Build the H5P catalog without extracting archives to disk."""
import json
import os
import subprocess
import sys
from pathlib import Path
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parent.parent
OUTPUT = ROOT / "h5p-examples.json"


def read_json(archive, name):
    if archive.namelist().count(name) != 1:
        raise ValueError(f"Expected exactly one {name}")
    with archive.open(name) as stream:
        result = json.load(stream)
    if not isinstance(result, dict):
        raise ValueError(f"{name} must contain a JSON object")
    return result


def main():
    tracked = subprocess.check_output(["git", "ls-files", "-z"], cwd=ROOT)
    paths = sorted(os.fsdecode(p) for p in tracked.split(b"\0")
                   if p and p.lower().endswith(b".h5p"))
    catalog = []
    errors = []
    for filename in paths:
        try:
            with ZipFile(ROOT / filename) as archive:
                catalog.append({
                    "filename": filename,
                    "h5p": read_json(archive, "h5p.json"),
                    "content": read_json(archive, "content/content.json"),
                })
        except Exception as exc:
            errors.append(f"{filename}: {exc}")
    if errors:
        print("\n".join(errors), file=sys.stderr)
        return 1
    if not catalog:
        print("No H5P files found", file=sys.stderr)
        return 1
    payload = json.dumps(catalog, ensure_ascii=False, indent=2, allow_nan=False) + "\n"
    temp = OUTPUT.with_suffix(".json.tmp")
    temp.write_text(payload, encoding="utf-8")
    temp.replace(OUTPUT)
    print(f"Generated {OUTPUT.name}: {len(catalog)} packages, {OUTPUT.stat().st_size} bytes")
    return 0


if __name__ == "__main__":
    sys.exit(main())
