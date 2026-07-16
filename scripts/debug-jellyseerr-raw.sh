#!/usr/bin/env bash
# Debug response
J_HOST="http://172.20.0.94:5055"
COOKIE="/tmp/js_cookies_debug"
rm -f "$COOKIE"
curl -s -c "$COOKIE" -X POST "$J_HOST/api/v1/auth/jellyfin" \
  -H "Content-Type: application/json" \
  -d '{"username":"admin","password":"maniako4.20"}' > /dev/null
echo "RAW response:"
curl -sv -b "$COOKIE" -X POST "$J_HOST/api/v1/settings/jellyfin" \
  -H "Content-Type: application/json" \
  -d '{"hostname":"172.20.0.81","port":8096,"useSsl":false}' 2>&1 | tail -10
