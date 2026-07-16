#!/usr/bin/env bash
# Try alternate login methods
J_HOST="http://172.20.0.94:5055"
COOKIE="/tmp/js_cookies4"

echo "=== Trying Jellyfin SSO login (no hostname) ==="
RESP=$(curl -s -c "$COOKIE" -X POST "$J_HOST/api/v1/auth/jellyfin" \
  -H "Content-Type: application/json" \
  -d '{"username":"admin","password":"maniako4.20"}')
echo "Response: $RESP"
echo "Cookie:"
cat "$COOKIE" | grep -v "^#" 2>/dev/null

echo ""
echo "=== Trying local login ==="
RESP2=$(curl -s -c "$COOKIE" -X POST "$J_HOST/api/v1/auth/local" \
  -H "Content-Type: application/json" \
  -d '{"email":"admin@homelab.home","password":"maniako4.20"}')
echo "Response: $RESP2"
echo "Cookie2:"
cat "$COOKIE" | grep -v "^#" 2>/dev/null

echo ""
echo "=== Trying local with just username ==="
RESP3=$(curl -s -c "$COOKIE" -X POST "$J_HOST/api/v1/auth/local" \
  -H "Content-Type: application/json" \
  -d '{"email":"admin","password":"maniako4.20"}')
echo "Response: $RESP3"
echo "Cookie3:"
cat "$COOKIE" | grep -v "^#" 2>/dev/null
