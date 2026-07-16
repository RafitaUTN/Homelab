#!/usr/bin/env python3
import re
with open("/opt/homelab/volumes/threadfin/data/M9SA0EO285HUWJP1ND1X.m3u", "r", encoding="utf-8") as f:
    groups = set()
    for m in re.finditer(r'group-title="([^"]*)"', f.read()):
        groups.add(m.group(1))
    for g in sorted(groups):
        print(repr(g))
