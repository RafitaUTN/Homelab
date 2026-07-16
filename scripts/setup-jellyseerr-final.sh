#!/usr/bin/env bash
# Jellyseerr setup - FINAL with correct serverType
set -euo pipefail

J_HOST="http://172.20.0.94:5055"
COOKIE="/tmp/js_cookies"

echo "=== Jellyseerr Auto Setup (CORRECTED) ==="

# Login via Jellyfin - serverType MUST be 2 (JELLYFIN), not 4 (NOT_CONFIGURED)
echo "1. Authenticating with Jellyfin (serverType=2)..."
AUTH=$(curl -s -c "$COOKIE" -X POST "$J_HOST/api/v1/auth/jellyfin" \
  -H "Content-Type: application/json" \
  -d '{"username":"admin","password":"maniako4.20","hostname":"172.20.0.81","port":8096,"useSsl":false,"urlBase":"","serverType":2}')
echo "  Response: $AUTH"

# Check if we got a session
if grep -q "connect.sid" "$COOKIE" 2>/dev/null; then
  echo "✓ Session obtained!"

  # Initialize settings
  echo "2. Initializing settings..."
  INIT=$(curl -s -b "$COOKIE" -X POST "$J_HOST/api/v1/settings/initialize" \
    -H "Content-Type: application/json" \
    -d '{}')
  echo "  Init: $INIT"

  # Save main settings
  echo "3. Saving main settings..."
  MAIN=$(curl -s -b "$COOKIE" -X POST "$J_HOST/api/v1/settings/main" \
    -H "Content-Type: application/json" \
    -d '{"locale":"es"}')
  echo "  Main: $MAIN"

  # Get Jellyfin libraries
  echo "4. Getting Jellyfin libraries..."
  curl -s -b "$COOKIE" "$J_HOST/api/v1/settings/jellyfin/library" | python3 -c "
import sys, json
d = json.load(sys.stdin)
if isinstance(d, list):
    print(f'  Found {len(d)} libraries')
    for lib in d:
        print(f'  - {lib.get(\"name\")} ({lib.get(\"type\")})')
else:
    print(f'  Response: {d}')
" 2>/dev/null || echo "  (no libraries yet)"

  # Sync libraries
  echo "5. Syncing Jellyfin libraries..."
  SYNC=$(curl -s -b "$COOKIE" -X POST "$J_HOST/api/v1/settings/jellyfin/sync" \
    -H "Content-Type: application/json" \
    -d '{}')
  echo "  Sync: $SYNC"

  # Check final state
  echo "6. Checking final state..."
  curl -s "$J_HOST/api/v1/settings/public" | python3 -c "
import sys, json
d = json.load(sys.stdin)
print(f'  initialized: {d.get(\"initialized\")}')
print(f'  mediaServerType: {d.get(\"mediaServerType\")}')
" 2>/dev/null

else
  echo "✗ No session"
fi

echo ""
echo "=== Setup Complete ==="
