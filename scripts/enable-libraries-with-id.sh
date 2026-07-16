#!/usr/bin/env bash
# Enable libraries with serverId
set -euo pipefail

J_HOST="http://172.20.0.94:5055"
COOKIE="/tmp/js_cookies_final3"

rm -f "$COOKIE"
curl -s -c "$COOKIE" -X POST "$J_HOST/api/v1/auth/jellyfin" \
  -H "Content-Type: application/json" \
  -d '{"username":"admin","password":"maniako4.20"}' > /dev/null

if ! grep -q "connect.sid" "$COOKIE" 2>/dev/null; then
  echo "Login failed"
  exit 1
fi
echo "✓ Login"

echo "1. Saving Jellyfin settings with libraries enabled..."
RESP=$(curl -s -b "$COOKIE" -X POST "$J_HOST/api/v1/settings/jellyfin" \
  -H "Content-Type: application/json" \
  -d '{
    "hostname":"172.20.0.81","port":8096,"useSsl":false,"urlBase":"",
    "serverId":"c92df9f69cff41c4a91cf23f0c100584",
    "libraries":[
      {"id":"f137a2dd21bbc1b99aa5c0f6bf02a805","name":"Movies","enabled":true,"type":"movie"},
      {"id":"767bffe4f11c93ef34b805451a696a4e","name":"TV Shows","enabled":true,"type":"show"}
    ]
  }')
echo "$RESP" | python3 -c "
import sys, json
d = json.load(sys.stdin)
print(f'  Server: {d.get(\"name\")} ({d.get(\"hostname\")})')
for lib in d.get('libraries', []):
    print(f'  📁 {lib.get(\"name\")} - enabled: {lib.get(\"enabled\")}')
" 2>/dev/null || echo "  Response: $RESP"

echo ""
echo "2. Catching up sync..."
sleep 2
curl -s -b "$COOKIE" "$J_HOST/api/v1/settings/jellyfin/library" | python3 -c "
import sys, json
d = json.load(sys.stdin)
for lib in d:
    print(f'  📁 {lib.get(\"name\")} - enabled: {lib.get(\"enabled\")}')
" 2>/dev/null
