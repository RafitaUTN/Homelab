#!/usr/bin/env python3
import json

path = "/opt/homelab/volumes/threadfin/settings.json"

with open(path, "r") as f:
    s = json.load(f)

# Threadfin filter format: key = channel_number (as string), value = group_name (filter expression)
s["filter"] = {
    "1000": "Generalistas",
    "1100": "Deportivos"
}

with open(path, "w") as f:
    json.dump(s, f, indent=2)

print("Test filter written (channel -> group format)")
