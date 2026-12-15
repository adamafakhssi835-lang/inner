#!/usr/bin/env python3
"""Static syntax check of every GDScript file using gdtoolkit's parser.
Usage: python3 tests/gd_parse_check.py  (needs: pip install gdtoolkit)"""
import sys, glob, os
try:
    from gdtoolkit.parser import parser
except Exception as e:
    print("gdtoolkit not installed:", e); sys.exit(2)
bad = 0
files = sorted(glob.glob("scripts/**/*.gd", recursive=True) + glob.glob("tests/**/*.gd", recursive=True))
for f in files:
    try:
        parser.parse(open(f).read(), f)
    except Exception as e:
        bad += 1
        print("PARSE ERROR", f, str(e)[:400])
print(f"checked {len(files)} files, {bad} with parse errors")
sys.exit(1 if bad else 0)
