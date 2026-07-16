#!/usr/bin/env python3
import json

path = "/opt/homelab/volumes/threadfin/settings.json"

with open(path, "r") as f:
    s = json.load(f)

# Filter format: key = starting_channel (as string), value = FilterStruct object
s["filter"] = {
    "1000": {
        "name": "Generalistas",
        "type": "group",
        "filter": "Generalistas"
    },
    "1100": {
        "name": "Deportivos",
        "type": "group",
        "filter": "Deportivos"
    }
}

with open(path, "w") as f:
    json.dump(s, f, indent=2)

print("Test filter with FilterStruct objects written")
