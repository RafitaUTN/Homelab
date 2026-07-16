#!/usr/bin/env bash
# Sync Jellyseerr libraries
set -euo pipefail

J_HOST="http://172.20.0.94:5055"
COOKIE="/tmp/js_cookies_sync"

# Login
rm -f "$COOKIE"
curl -s -c "$COOKIE" -X POST "$J_HOST/api/v1/auth/jellyfin" \
  -H "Content-Type: application/json" \
  -d '{"username":"admin","password":"maniako4.20"}' > /dev/null

if grep -q "connect.sid" "$COOKIE" 2>/dev/null; then
  echo "✓ Login OK"

  # Get available libraries
  echo -e "\nBibliotecas disponibles en Jellyfin:"
  curl -s -b "$COOKIE" "$J_HOST/api/v1/settings/jellyfin/library" | python3 -c "
import sys, json
d = json.load(sys.stdin)
for lib in d:
    print(f'  📁 {lib.get(\"name\")} ({lib.get(\"type\")}) - enabled: {lib.get(\"enabled\", False)}')
" 2>/dev/null

  # Sync
  echo -e "\nSincronizando bibliotecas..."
  curl -s -b "$COOKIE" -X POST "$J_HOST/api/v1/settings/jellyfin/sync" \
    -H "Content-Type: application/json" \
    -d '{}'
  echo ""

  echo -e "\n✓ Sincronización iniciada!"
  echo "   Las bibliotecas aparecerán en Jellyseerr en unos segundos."
else
  echo "✗ Login failed"
fi
