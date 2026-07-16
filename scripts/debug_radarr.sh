#!/usr/bin/env bash
# Debug Radarr download client schema
set -euo pipefail

RADARR_KEY="af8235e473494ba583d18f518bcaf424"

echo "=== Download Client Schema ==="
curl -s "http://172.20.0.91:7878/api/v3/downloadclient/schema?apikey=$RADARR_KEY" | python3 -c '
import sys,json
data = json.load(sys.stdin)
for s in data:
    if s.get("implementation") == "QBittorrent":
        print(json.dumps(s, indent=2, default=str))
        break
'

echo ""
echo "=== Existing Download Clients ==="
curl -s "http://172.20.0.91:7878/api/v3/downloadclient?apikey=$RADARR_KEY" | python3 -c '
import sys,json
d = json.load(sys.stdin)
print(f"Count: {len(d)}")
for c in d:
    print(f"  {c.get(\"name\")} (id={c.get(\"id\")}) -> {c.get(\"host\")}:{c.get(\"port\")}")
'
