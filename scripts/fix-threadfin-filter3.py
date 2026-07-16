#!/usr/bin/env python3
import json

path = "/opt/homelab/volumes/threadfin/settings.json"
m3u_file = "/opt/homelab/volumes/threadfin/data/M9SA0EO285HUWJP1ND1X.m3u"

with open(path, "r") as f:
    s = json.load(f)

# Read groups from M3U
groups = []
seen = set()
with open(m3u_file, "r", encoding="utf-8", errors="replace") as f:
    for line in f:
        idx = line.find('group-title="')
        if idx >= 0:
            start = idx + 13
            end = line.find('"', start)
            if end >= 0:
                g = line[start:end]
                if g not in seen:
                    seen.add(g)
                    groups.append(g)

# Filter must be an ARRAY of objects, not a map
# Each object: channel_number, name, type ("group"), filter (the value)
filter_list = []
ch = 1000
for g in sorted(groups):
    filter_list.append({
        "channel": ch,
        "name": g,
        "type": "group",
        "filter": g
    })
    ch += 100

s["filter"] = filter_list

with open(path, "w") as f:
    json.dump(s, f, indent=2, ensure_ascii=False)

print("Filter set as array with {} groups".format(len(filter_list)))
