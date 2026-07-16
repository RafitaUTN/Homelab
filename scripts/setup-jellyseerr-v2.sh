#!/usr/bin/env bash
# Jellyseerr setup via its own API
set -euo pipefail

J_HOST="http://172.20.0.94:5055"
COOKIE="/tmp/js_cookies"

echo "=== Jellyseerr Auto Setup ==="

# Step 1: Initialize settings
echo "1. Initializing settings..."
curl -s -X POST "$J_HOST/api/v1/settings/initialize" \
  -H "Content-Type: application/json" \
  -d '{}'
echo ""

# Step 2: Login via Jellyfin through Jellyseerr's API
echo "2. Logging in with Jellyfin via Jellyseerr..."
JF_LOGIN=$(curl -s -c "$COOKIE" -X POST "$J_HOST/api/v1/auth/jellyfin" \
  -H "Content-Type: application/json" \
  -d '{"username":"admin","password":"maniako4.20","serverUrl":"http://172.20.0.81:8096"}')
echo "Response: $JF_LOGIN"
echo ""

# Check if we got a session
if [ -f "$COOKIE" ] && grep -q "connect.sid" "$COOKIE" 2>/dev/null; then
  echo "✓ Session cookie obtained!"
  
  # Step 3: Get Jellyfin libraries
  echo "3. Getting Jellyfin libraries..."
  curl -s -b "$COOKIE" "$J_HOST/api/v1/settings/jellyfin/library" | python3 -c "
import sys, json
d = json.load(sys.stdin)
if isinstance(d, list):
    print(f'  Found {len(d)} libraries')
    for lib in d:
        print(f'  - {lib.get(\"name\")} ({lib.get(\"type\")})')
elif isinstance(d, dict):
    libs = d.get('libraries', [])
    print(f'  Found {len(libs)} libraries')
    for lib in libs:
        print(f'  - {lib}')
else:
    print(f'  Response: {d}')
" 2>/dev/null || echo "  Parse failed"

  # Step 4: Sync libraries
  echo "4. Syncing libraries..."
  SYNC=$(curl -s -X POST -b "$COOKIE" "$J_HOST/api/v1/settings/jellyfin/sync" \
    -H "Content-Type: application/json" \
    -d '{}')
  echo "  Sync: $SYNC"

  # Step 5: Check initialization status
  echo "5. Checking init status..."
  curl -s "$J_HOST/api/v1/settings/public" | python3 -c "
import sys, json
d = json.load(sys.stdin)
print(f'  initialized: {d.get(\"initialized\")}')
" 2>/dev/null || echo "  Parse failed"
else
  echo "✗ No session cookie obtained"
  echo "  Cookie file:"
  cat "$COOKIE" 2>/dev/null || echo "  (empty)"
fi

echo ""
echo "=== Done ==="
