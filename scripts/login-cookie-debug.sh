#!/usr/bin/env bash
# Login and check headers for cookie
J_HOST="http://172.20.0.94:5055"
COOKIE="/tmp/js_cookies5"

echo "=== Login + Headers ==="
RESP=$(curl -sv -c "$COOKIE" -X POST "$J_HOST/api/v1/auth/jellyfin" \
  -H "Content-Type: application/json" \
  -d '{"username":"admin","password":"maniako4.20"}' 2>&1)
echo "$RESP" | grep -i 'set-cookie'
echo "---"
echo "$RESP" | tail -3
echo "---"
echo "Cookie jar:"
cat "$COOKIE" 2>/dev/null
