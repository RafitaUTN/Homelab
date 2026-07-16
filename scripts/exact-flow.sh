#!/usr/bin/env bash
# Exact flow: save settings → enable → sync
set -euo pipefail

J_HOST="http://172.20.0.94:5055"
COOKIE="/tmp/js_cookies_seq"

rm -f "$COOKIE"
curl -s -c "$COOKIE" -X POST "$J_HOST/api/v1/auth/jellyfin" \
  -H "Content-Type: application/json" \
  -d '{"username":"admin","password":"maniako4.20"}' > /dev/null

echo "Step 1: Save Jellyfin settings"
curl -s -b "$COOKIE" -X POST "$J_HOST/api/v1/settings/jellyfin" \
  -H "Content-Type: application/json" \
  -d '{"hostname":"172.20.0.81","port":8096,"useSsl":false,"urlBase":""}' > /dev/null
echo "  Done"

echo "Step 2: Enable libraries via GET"
curl -s -b "$COOKIE" "$J_HOST/api/v1/settings/jellyfin/library?enable=f137a2dd21bbc1b99aa5c0f6bf02a805,767bffe4f11c93ef34b805451a696a4e" > /dev/null
echo "  Done"

echo "Step 3: Sync"
curl -s -b "$COOKIE" -X POST "$J_HOST/api/v1/settings/jellyfin/sync" \
  -H "Content-Type: application/json" \
  -d '{}'
echo ""

sleep 3
echo "Step 4: Verify"
curl -s -b "$COOKIE" "$J_HOST/api/v1/settings/jellyfin/library" | python3 -c "
import sys, json
d = json.load(sys.stdin)
for lib in d:
    print(f'  {lib.get(\"name\")}: enabled={lib.get(\"enabled\")}')
" 2>/dev/null
