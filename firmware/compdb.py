#!/usr/bin/env python3
"""Write compile_commands.json for clangd: one entry per app source and
per common/ source, with the same flags the Makefile uses. Run via
`make compdb`; argv: <cc> <cflags...>"""
import json
import pathlib
import sys

root = pathlib.Path(__file__).resolve().parent
cc, cflags = sys.argv[1], sys.argv[2:]
common = root / "common"
entries = []

def add(src, app_dir):
    entries.append({
        "directory": str(root),
        "file": str(src),
        "arguments": [cc, *cflags, f"-I{app_dir}", f"-I{common}", "-c", str(src)],
    })

for app in sorted((root / "apps").iterdir()):
    for src in sorted(app.glob("*.[cS]")):
        add(src, app)
for src in sorted(common.glob("*.[cS]")):
    add(src, common)

(root / "compile_commands.json").write_text(json.dumps(entries, indent=2) + "\n")
print(f"compile_commands.json: {len(entries)} entries")
