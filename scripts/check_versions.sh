#!/usr/bin/env bash
# Check Prowlarr logs for API endpoints
set -euo pipefail
echo "=== Prowlarr Logs ==="
sudo docker logs prowlarr 2>&1 | grep -i "api\|route\|app\|endpoint" | tail -20 || echo "No matching logs"
echo ""
echo "=== Radarr System Status (check version for API features) ==="
curl -s "http://172.20.0.91:7878/api/v3/system/status?apikey=af8235e473494ba583d18f518bcaf424" | python3 -c '
import sys,json; d=json.load(sys.stdin)
print(f"Radarr v{d.get(\"version\")}")
print(f"Branch: {d.get(\"branch\")}")
' 2>/dev/null
echo ""
echo "=== Sonarr System Status ==="
curl -s "http://172.20.0.92:8989/api/v3/system/status?apikey=c57ed32334994c549a6736f434ed6731" | python3 -c '
import sys,json; d=json.load(sys.stdin)
print(f"Sonarr v{d.get(\"version\")}")
print(f"Branch: {d.get(\"branch\")}")
' 2>/dev/null
