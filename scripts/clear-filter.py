#!/usr/bin/env python3
import json

path = "/opt/homelab/volumes/threadfin/settings.json"
with open(path, "r") as f:
    s = json.load(f)

# The filter format should be simple: group_name -> starting_channel_number
# But Threadfin may crash with special chars in group names.
# Let's start fresh with an empty filter and see if it starts.
s["filter"] = {}

with open(path, "w") as f:
    json.dump(s, f, indent=2)

print("Filter cleared")
