#!/usr/bin/env bash
# Try full flow: enable + sync
set -euo pipefail

J_HOST="http://172.20.0.94:5055"
COOKIE="/tmp/js_cookies_full"

rm -f "$COOKIE"
curl -s -c "$COOKIE" -X POST "$J_HOST/api/v1/auth/jellyfin" \
  -H "Content-Type: application/json" \
  -d '{"username":"admin","password":"maniako4.20"}' > /dev/null

if ! grep -q "connect.sid" "$COOKIE" 2>/dev/null; then
  echo "Login failed"
  exit 1
fi

echo "1. Enable libraries via GET..."
curl -s -b "$COOKIE" "$J_HOST/api/v1/settings/jellyfin/library?enable=f137a2dd21bbc1b99aa5c0f6bf02a805,767bffe4f11c93ef34b805451a696a4e" > /dev/null
echo "   Done"

echo "2. Verify..."
sleep 1
curl -s -b "$COOKIE" "$J_HOST/api/v1/settings/jellyfin/library"
echo ""

echo "3. Sync..."
curl -s -b "$COOKIE" -X POST "$J_HOST/api/v1/settings/jellyfin/sync" -H "Content-Type: application/json" -d '{}'
echo ""

sleep 5
echo "4. Final verify..."
curl -s -b "$COOKIE" "$J_HOST/api/v1/settings/jellyfin/library"
echo ""

echo "5. Resync Jellyfin settings..."
curl -s -b "$COOKIE" -X POST "$J_HOST/api/v1/settings/jellyfin" \
  -H "Content-Type: application/json" \
  -d '{"hostname":"172.20.0.81","port":8096,"useSsl":false}'
echo ""

echo "6. Enable again after save..."
curl -s -b "$COOKIE" "$J_HOST/api/v1/settings/jellyfin/library?enable=f137a2dd21bbc1b99aa5c0f6bf02a805,767bffe4f11c93ef34b805451a696a4e" > /dev/null
echo ""

sleep 2
curl -s -b "$COOKIE" "$J_HOST/api/v1/settings/jellyfin/library"
echo ""
