#!/usr/bin/env python3
import json

settings_path = "/opt/homelab/volumes/threadfin/settings.json"

with open(settings_path, "r") as f:
    s = json.load(f)

# Test with a simple ASCII-only filter first
s["filter"] = {
    "Generalistas": 1000,
    "Deportivos": 1100
}

with open(settings_path, "w") as f:
    json.dump(s, f, indent=2, ensure_ascii=True)

print("Test filter written")
