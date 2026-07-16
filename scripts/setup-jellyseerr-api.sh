#!/usr/bin/env bash
# Setup Jellyseerr
set -euo pipefail

J_HOST="http://172.20.0.94:5055"
COOKIE_FILE="/tmp/js_cookies"

echo "=== Jellyseerr Auto-Setup ==="

# Step 1: Check appdata status
echo "Checking appdata status..."
curl -s "$J_HOST/api/v1/status/appdata" | python3 -c "
import sys, json
d = json.load(sys.stdin)
print(f'  App data status: {d}')
" 2>/dev/null || echo "  Parse failed"

# Step 2: Initialize settings
echo "Initializing settings..."
INIT_RESULT=$(curl -s -X POST "$J_HOST/api/v1/settings/initialize" \
  -H "Content-Type: application/json" \
  -d '{}')
echo "  Init result: $INIT_RESULT"

# Step 3: Authenticate with Jellyfin
echo "Connecting to Jellyfin..."
echo "  Using: http://172.20.0.81:8096"
JF_LOGIN=$(curl -s -c "$COOKIE_FILE" -X POST "$J_HOST/api/v1/auth/jellyfin" \
  -H "Content-Type: application/json" \
  -d '{"username":"rafad","password":"Maniako420","serverUrl":"http://172.20.0.81:8096"}')
echo "  Jellyfin login: $JF_LOGIN"

# Check if login worked
if echo "$JF_LOGIN" | grep -q "id"; then
  echo "  ✓ Jellyfin login successful!"
elif echo "$JF_LOGIN" | grep -q "token"; then
  echo "  ✓ Jellyfin login successful (token received)!"
else
  echo "  ⚠ Jellyfin login may have failed"
fi

# Step 4: Sync Jellyfin libraries
echo "Syncing Jellyfin libraries..."
SYNC_RESULT=$(curl -s -X POST "$J_HOST/api/v1/settings/jellyfin/sync" \
  -H "Content-Type: application/json" \
  -H "Accept: application/json" \
  -b "$COOKIE_FILE" \
  -d '{}')
echo "  Sync result: $SYNC_RESULT"

# Step 5: Check current settings
echo "Checking public settings..."
curl -s "$J_HOST/api/v1/settings/public" | python3 -c "
import sys, json
d = json.load(sys.stdin)
print(f'  initialized: {d.get(\"initialized\")}')
print(f'  jellyfinExternalHost: {d.get(\"jellyfinExternalHost\")}')
" 2>/dev/null || echo "  Parse failed"

echo ""
echo "=== Jellyseerr Setup Steps ==="
echo "You may need to complete the Radarr/Sonarr configuration manually."
echo "Visit https://jellyseerr.home to continue."
