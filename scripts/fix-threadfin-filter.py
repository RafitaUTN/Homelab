#!/usr/bin/env python3
import json

settings_path = "/opt/homelab/volumes/threadfin/settings.json"
m3u_path = "/opt/homelab/volumes/threadfin/data/M9SA0EO285HUWJP1ND1X.m3u"

with open(settings_path, "r") as f:
    s = json.load(f)

groups = set()
with open(m3u_path, "r") as f:
    for line in f:
        idx = line.find('group-title="')
        if idx >= 0:
            start = idx + 13
            end = line.find('"', start)
            if end >= 0:
                groups.add(line[start:end])

filter_config = {}
channel = 1000
for g in sorted(groups):
    filter_config[g] = channel
    channel += 100

s["filter"] = filter_config

with open(settings_path, "w") as f:
    json.dump(s, f, indent=2)

print("Fixed filter for {} groups".format(len(groups)))
