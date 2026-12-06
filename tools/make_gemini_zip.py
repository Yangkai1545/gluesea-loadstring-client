# -*- coding: utf-8 -*-
"""Create a small zip for an external chat model (Gemini) to fix the combat system."""
import os
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "dist", "gluesea-combat-gemini.zip")

FILES = [
    ("main.lua", "main.lua"),
    ("gamedata.lua", "gamedata.lua"),
    ("bootstrap.lua", "bootstrap.lua"),
    ("dist/gemini/BRIEF.md", "BRIEF.md"),
    ("dist/gemini/TEST_RESULTS.md", "TEST_RESULTS.md"),
]


def main():
    os.makedirs(os.path.join(ROOT, "dist"), exist_ok=True)
    with zipfile.ZipFile(OUT, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as zf:
        for src, arc in FILES:
            path = os.path.join(ROOT, src)
            zf.write(path, arc)
    size = os.path.getsize(OUT)
    with zipfile.ZipFile(OUT) as zf:
        rows = [(info.filename, info.file_size) for info in zf.infolist()]
    print("zip:", OUT)
    print("bytes:", size)
    for name, raw in rows:
        print("  %-20s %7d bytes" % (name, raw))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
