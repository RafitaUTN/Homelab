#!/usr/bin/env bash
# Debug library sync
set -euo pipefail

J_HOST="http://172.20.0.94:5055"
COOKIE="/tmp/js_cookies_sync2"

rm -f "$COOKIE"
curl -s -c "$COOKIE" -X POST "$J_HOST/api/v1/auth/jellyfin" \
  -H "Content-Type: application/json" \
  -d '{"username":"admin","password":"maniako4.20"}' > /dev/null

if grep -q "connect.sid" "$COOKIE" 2>/dev/null; then
  echo "=== Full library response ==="
  curl -s -b "$COOKIE" "$J_HOST/api/v1/settings/jellyfin/library"
  echo ""

  echo "=== Trying to get fresh library list ==="
  curl -s -b "$COOKIE" "$J_HOST/api/v1/settings/jellyfin/library?sync=false"
  echo ""

  echo "=== Sync with libraries ==="
  # Get libraries list first, enable them
  LIBS=$(curl -s -b "$COOKIE" "$J_HOST/api/v1/settings/jellyfin/library")
  echo "Libraries raw: $LIBS"
  
  # Try syncing with body containing libraries
  curl -s -b "$COOKIE" -X POST "$J_HOST/api/v1/settings/jellyfin/sync" \
    -H "Content-Type: application/json" \
    -d "$LIBS"
  echo ""
fi
