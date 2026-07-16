#!/usr/bin/env bash
# Jellyseerr setup via its own API - fixed fields
set -euo pipefail

J_HOST="http://172.20.0.94:5055"
COOKIE="/tmp/js_cookies"

echo "=== Jellyseerr Auto Setup ==="

# Step 1: Login via Jellyfin through Jellyseerr's API
echo "1. Logging in with Jellyfin via Jellyseerr..."
JF_LOGIN=$(curl -s -c "$COOKIE" -X POST "$J_HOST/api/v1/auth/jellyfin" \
  -H "Content-Type: application/json" \
  -d '{"username":"admin","password":"maniako4.20","hostname":"172.20.0.81","port":8096,"useSsl":false,"urlBase":"","serverType":4}')
echo "Response: $JF_LOGIN"

# Check if we got a session
if [ -f "$COOKIE" ] && grep -q "connect.sid" "$COOKIE" 2>/dev/null; then
  echo "✓ Session cookie obtained!"

  # Step 2: Initialize settings
  echo "2. Initializing settings..."
  INIT=$(curl -s -b "$COOKIE" -X POST "$J_HOST/api/v1/settings/initialize" \
    -H "Content-Type: application/json" \
    -d '{}')
  echo "  Init: $INIT"

  # Step 3: Save main settings
  echo "3. Saving main settings..."
  MAIN=$(curl -s -b "$COOKIE" -X POST "$J_HOST/api/v1/settings/main" \
    -H "Content-Type: application/json" \
    -d '{}')
  echo "  Main: $MAIN"

  # Step 4: Get Jellyfin libraries
  echo "4. Getting Jellyfin libraries..."
  LIBS=$(curl -s -b "$COOKIE" "$J_HOST/api/v1/settings/jellyfin/library")
  echo "$LIBS" | python3 -c "
import sys, json
d = json.load(sys.stdin)
if isinstance(d, list):
    print(f'  Found {len(d)} libraries')
    for lib in d:
        print(f'  - {lib.get(\"name\")} ({lib.get(\"type\")})')
else:
    print(f'  Response: {d}')
" 2>/dev/null || echo "  Raw: $LIBS"

  # Step 5: Sync libraries (enable all)
  echo "5. Syncing libraries..."
  SYNC=$(curl -s -b "$COOKIE" -X POST "$J_HOST/api/v1/settings/jellyfin/sync" \
    -H "Content-Type: application/json" \
    -d '{}')
  echo "  Sync: $SYNC"

  # Step 6: Check final state
  echo "6. Final state:"
  curl -s "$J_HOST/api/v1/settings/public" | python3 -c "
import sys, json
d = json.load(sys.stdin)
print(f'  initialized: {d.get(\"initialized\")}')
" 2>/dev/null || echo "  Parse failed"

else
  echo "✗ No session cookie obtained"
fi

echo ""
echo "=== Done ==="
