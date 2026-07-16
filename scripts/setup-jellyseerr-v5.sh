#!/usr/bin/env bash
# Try setting Jellyfin settings then auth
set -euo pipefail

J_HOST="http://172.20.0.94:5055"
COOKIE="/tmp/js_cookies"

echo "=== Alternative Jellyseerr Setup ==="

# First, try to set Jellyfin settings
echo "1. Setting Jellyfin server settings..."
SETTINGS=$(curl -s -X POST "$J_HOST/api/v1/settings/jellyfin" \
  -H "Content-Type: application/json" \
  -d '{"hostname":"172.20.0.81","port":8096,"useSsl":false,"urlBase":"","serverType":4}')
echo "  Response: $SETTINGS"

# Check public settings after
echo "2. Checking public settings..."
curl -s "$J_HOST/api/v1/settings/public" | python3 -c "
import sys, json
d = json.load(sys.stdin)
print(f'  initialized: {d.get(\"initialized\")}')
print(f'  mediaServerType: {d.get(\"mediaServerType\")}')
" 2>/dev/null || echo "  Parse failed"

# Now try auth
echo "3. Authenticating with Jellyfin..."
AUTH=$(curl -s -c "$COOKIE" -X POST "$J_HOST/api/v1/auth/jellyfin" \
  -H "Content-Type: application/json" \
  -d '{"username":"admin","password":"maniako4.20","hostname":"172.20.0.81","port":8096,"useSsl":false,"urlBase":"","serverType":4}')
echo "  Response: $AUTH"

# Check cookie
if grep -q "connect.sid" "$COOKIE" 2>/dev/null; then
  echo "✓ Got session! Initializing..."
  
  INIT=$(curl -s -b "$COOKIE" -X POST "$J_HOST/api/v1/settings/initialize" \
    -H "Content-Type: application/json" \
    -d '{}')
  echo "  Init: $INIT"
  
  MAIN=$(curl -s -b "$COOKIE" -X POST "$J_HOST/api/v1/settings/main" \
    -H "Content-Type: application/json" \
    -d '{}')
  echo "  Main: $MAIN"
  
  # Check final state
  curl -s "$J_HOST/api/v1/settings/public" | python3 -c "
import sys, json
d = json.load(sys.stdin)
print(f'  initialized: {d.get(\"initialized\")}')
" 2>/dev/null || echo "  Parse failed"
else
  echo "✗ No session"
fi

echo ""
echo "=== Done ==="
