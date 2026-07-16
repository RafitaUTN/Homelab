#!/usr/bin/env bash
# Test qbittorrent.home and check Jellyseerr requests
set -euo pipefail

echo "=== Testing https://qbittorrent.home ==="
HTTP_CODE=$(curl -sk -o /dev/null -w "%{http_code}" https://qbittorrent.home)
echo "HTTP Code: $HTTP_CODE"

echo ""
echo "=== Jellyseerr Requests ==="
J_HOST="http://172.20.0.94:5055"
COOKIE="/tmp/js_check_requests"
rm -f "$COOKIE"
curl -s -c "$COOKIE" -X POST "$J_HOST/api/v1/auth/jellyfin" \
  -H "Content-Type: application/json" \
  -d '{"username":"admin","password":"maniako4.20"}' > /dev/null

if grep -q "connect.sid" "$COOKIE" 2>/dev/null; then
  echo "Requests in Jellyseerr:"
  curl -s -b "$COOKIE" "$J_HOST/api/v1/request?take=10" | python3 -c "
import sys, json
d = json.load(sys.stdin)
results = d.get('results', [])
print(f'  Total requests: {len(results)}')
for req in results:
    status = req.get('status', 'unknown')
    media = req.get('media', {})
    title = media.get('title', 'Unknown')
    print(f'  - {title}: status={status}')
    print(f'    Radarr/Sonarr sent? Check Radarr/Sonarr UI')
" 2>/dev/null || echo "  No requests or parse error"
fi

echo ""
echo "=== Also check Radarr queue ==="
RADARR_API_KEY="af8235e473494ba583d18f518bcaf424"
curl -s "http://172.20.0.91:7878/api/v1/queue?apikey=$RADARR_API_KEY" | python3 -c "
import sys, json
d = json.load(sys.stdin)
records = d.get('records', [])
print(f'  Queue: {len(records)} items')
for item in records[:5]:
    title = item.get('title', 'Unknown')
    status = item.get('status', 'unknown')
    print(f'  - {title}: {status}')
" 2>/dev/null || echo "  No items"
