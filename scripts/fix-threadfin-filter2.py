#!/usr/bin/env python3
import json, re, unicodedata

settings_path = "/opt/homelab/volumes/threadfin/settings.json"
m3u_path = "/opt/homelab/volumes/threadfin/data/M9SA0EO285HUWJP1ND1X.m3u"
orig_m3u_path = "/opt/homelab/volumes/threadfin/data/playlists/tv.m3u8"

def slugify(text):
    text = unicodedata.normalize('NFKD', text).encode('ascii', 'ignore').decode('ascii')
    text = re.sub(r'[^a-zA-Z0-9. ]', '', text)
    return text.strip()

with open(settings_path, "r") as f:
    s = json.load(f)

# Read M3U to find all groups with their sanitized names
groups = {}
with open(m3u_path, "r", encoding="utf-8", errors="replace") as f:
    for line in f:
        idx = line.find('group-title="')
        if idx >= 0:
            start = idx + 13
            end = line.find('"', start)
            if end >= 0:
                orig = line[start:end]
                cleaned = slugify(orig)
                if cleaned:
                    groups[orig] = cleaned

# Create filter with cleaned names
filter_config = {}
channel = 1000
for orig, cleaned in sorted(groups.items()):
    filter_config[cleaned] = channel
    channel += 100

s["filter"] = filter_config

with open(settings_path, "w") as f:
    json.dump(s, f, indent=2)

print("Filter created with {} groups (sanitized)".format(len(filter_config)))
print("Groups:", list(filter_config.keys()))
