#!/usr/bin/env bash
# Debug Jellyseerr auth after init
J_HOST="http://172.20.0.94:5055"
COOKIE="/tmp/js_cookies3"

echo "=== Current auth attempt ==="
RESP=$(curl -s -c "$COOKIE" -v -X POST "$J_HOST/api/v1/auth/jellyfin" \
  -H "Content-Type: application/json" \
  -d '{"username":"admin","password":"maniako4.20","hostname":"172.20.0.81","port":8096,"useSsl":false,"urlBase":"","serverType":2}' 2>&1)
echo "$RESP" | tail -5
echo ""
echo "Cookie:"
cat "$COOKIE" 2>/dev/null
echo ""
echo "=== Settings public ==="
curl -s "$J_HOST/api/v1/settings/public" | python3 -c "
import sys, json
d = json.load(sys.stdin)
for k,v in d.items():
    print(f'{k}: {v}')
" 2>/dev/null
