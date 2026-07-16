#!/usr/bin/env python3
import zipfile, json, sys

path = sys.argv[1]
z = zipfile.ZipFile(path)
for name in z.namelist():
    raw = z.read(name)
    print(f"=== {name} ({len(raw)} bytes) ===")
    try:
        d = json.loads(raw)
        print(json.dumps(d, indent=2, ensure_ascii=False))
    except:
        print(raw.decode("utf-8"))
    print()
