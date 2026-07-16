#!/usr/bin/env bash
# Try various library enable methods
set -euo pipefail

J_HOST="http://172.20.0.94:5055"
COOKIE="/tmp/js_cookies_enable3"

rm -f "$COOKIE"
curl -s -c "$COOKIE" -X POST "$J_HOST/api/v1/auth/jellyfin" \
  -H "Content-Type: application/json" \
  -d '{"username":"admin","password":"maniako4.20"}' > /dev/null

if ! grep -q "connect.sid" "$COOKIE" 2>/dev/null; then
  echo "Login failed"
  exit 1
fi
echo "✓ Login OK"

echo "=== Method 1: GET with enable param ==="
curl -sv -b "$COOKIE" "$J_HOST/api/v1/settings/jellyfin/library?enable=f137a2dd21bbc1b99aa5c0f6bf02a805,767bffe4f11c93ef34b805451a696a4e" 2>&1 | grep -E '(HTTP|< library)'
echo ""

echo "=== Method 2: POST /sync with library config ==="
curl -s -b "$COOKIE" -X POST "$J_HOST/api/v1/settings/jellyfin/sync" \
  -H "Content-Type: application/json" \
  -d '{"libraries":[{"id":"f137a2dd21bbc1b99aa5c0f6bf02a805","enabled":true},{"id":"767bffe4f11c93ef34b805451a696a4e","enabled":true}]}'
echo ""

echo "=== Method 3: GET sync with libraries ==="
curl -sv -b "$COOKIE" "$J_HOST/api/v1/settings/jellyfin/sync?libraries=f137a2dd21bbc1b99aa5c0f6bf02a805,767bffe4f11c93ef34b805451a696a4e" 2>&1 | grep -E '(HTTP|< sync)'
echo ""

echo "=== Method 4: Check JS for exact URL pattern ==="
curl -s "http://172.20.0.94:5055/_next/static/chunks/33653-01b2b4442bf29895.js" | grep -oP 'get\("/api/v1/settings/[^"]+"[^;]+' | head -5

echo ""
echo "=== Method 5: GET /settings/jellyfin/library with just sync=false first ==="
curl -s -b "$COOKIE" "$J_HOST/api/v1/settings/jellyfin/library" 
echo ""

echo "=== Method 6: Check if PUT /settings/jellyfin actually works ==="
curl -sv -b "$COOKIE" -X PUT "$J_HOST/api/v1/settings/jellyfin" \
  -H "Content-Type: application/json" \
  -d '{"hostname":"172.20.0.81","port":8096,"useSsl":false}' 2>&1 | grep -E '(HTTP|< )'
echo ""
