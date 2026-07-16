#!/usr/bin/env bash
# Enable libraries via POST with libraries in body
set -euo pipefail

J_HOST="http://172.20.0.94:5055"
COOKIE="/tmp/js_cookies_final_enable"

rm -f "$COOKIE"
curl -s -c "$COOKIE" -X POST "$J_HOST/api/v1/auth/jellyfin" \
  -H "Content-Type: application/json" \
  -d '{"username":"admin","password":"maniako4.20"}' > /dev/null

if ! grep -q "connect.sid" "$COOKIE" 2>/dev/null; then
  echo "Login failed"
  exit 1
fi
echo "✓ Login"

echo "1. Sending Jellyfin settings with libraries enabled..."
curl -s -b "$COOKIE" -X POST "$J_HOST/api/v1/settings/jellyfin" \
  -H "Content-Type: application/json" \
  -d '{
    "hostname": "172.20.0.81",
    "port": 8096,
    "useSsl": false,
    "urlBase": "",
    "libraries": [
      {"id":"f137a2dd21bbc1b99aa5c0f6bf02a805","name":"Movies","enabled":true,"type":"movie"},
      {"id":"767bffe4f11c93ef34b805451a696a4e","name":"TV Shows","enabled":true,"type":"show"}
    ]
  }' | python3 -c "
import sys, json
d = json.load(sys.stdin)
print(f'  Server: {d.get(\"name\")} ({d.get(\"hostname\")})')
for lib in d.get('libraries', []):
    print(f'  📁 {lib.get(\"name\")} - enabled: {lib.get(\"enabled\")}')
" 2>/dev/null

echo ""
echo "2. Syncing..."
curl -s -b "$COOKIE" -X POST "$J_HOST/api/v1/settings/jellyfin/sync" \
  -H "Content-Type: application/json" \
  -d '{}'
echo ""

sleep 3
echo "3. Final verification:"
curl -s -b "$COOKIE" "$J_HOST/api/v1/settings/jellyfin/library" | python3 -c "
import sys, json
d = json.load(sys.stdin)
for lib in d:
    print(f'  📁 {lib.get(\"name\")} - enabled: {lib.get(\"enabled\")}')
if all(lib.get('enabled') for lib in d):
    print('✅ Todas las bibliotecas habilitadas!')
" 2>/dev/null
