#!/usr/bin/env bash
# Enable libraries via GET with enable param (matching JS pattern)
set -euo pipefail

J_HOST="http://172.20.0.94:5055"
COOKIE="/tmp/js_cookies_enable4"

rm -f "$COOKIE"
curl -s -c "$COOKIE" -X POST "$J_HOST/api/v1/auth/jellyfin" \
  -H "Content-Type: application/json" \
  -d '{"username":"admin","password":"maniako4.20"}' > /dev/null

if ! grep -q "connect.sid" "$COOKIE" 2>/dev/null; then
  echo "Login failed"
  exit 1
fi
echo "✓ Login OK"

echo "=== Habilitando bibliotecas ==="

# Enable all via GET with enable param (like Plex does)
echo "1. Enabling Movies + TV Shows..."
curl -s -b "$COOKIE" "$J_HOST/api/v1/settings/jellyfin/library?enable=f137a2dd21bbc1b99aa5c0f6bf02a805,767bffe4f11c93ef34b805451a696a4e"
echo ""

echo "2. Verificando..."
sleep 2
curl -s -b "$COOKIE" "$J_HOST/api/v1/settings/jellyfin/library" | python3 -c "
import sys, json
d = json.load(sys.stdin)
for lib in d:
    print(f'  📁 {lib.get(\"name\")} - enabled: {lib.get(\"enabled\")}')
" 2>/dev/null

echo ""
echo "3. Sincronizando..."
curl -s -b "$COOKIE" -X POST "$J_HOST/api/v1/settings/jellyfin/sync" \
  -H "Content-Type: application/json" \
  -d '{}'
echo ""

sleep 3
echo "4. Verificacion final:"
curl -s -b "$COOKIE" "$J_HOST/api/v1/settings/jellyfin/library" | python3 -c "
import sys, json
d = json.load(sys.stdin)
for lib in d:
    print(f'  📁 {lib.get(\"name\")} - enabled: {lib.get(\"enabled\")}')
" 2>/dev/null
