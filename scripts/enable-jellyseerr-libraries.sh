#!/usr/bin/env bash
# Enable and sync Jellyseerr libraries
set -euo pipefail

J_HOST="http://172.20.0.94:5055"
COOKIE="/tmp/js_cookies_enable"

rm -f "$COOKIE"
curl -s -c "$COOKIE" -X POST "$J_HOST/api/v1/auth/jellyfin" \
  -H "Content-Type: application/json" \
  -d '{"username":"admin","password":"maniako4.20"}' > /dev/null

if grep -q "connect.sid" "$COOKIE" 2>/dev/null; then
  echo "✓ Login OK"

  # Get libraries
  LIBS=$(curl -s -b "$COOKIE" "$J_HOST/api/v1/settings/jellyfin/library?sync=false")
  echo "Libraries found: $LIBS"
  
  # Enable all libraries
  echo -e "\nHabilitando bibliotecas..."
  for row in $(echo "$LIBS" | python3 -c "
import sys, json
d = json.load(sys.stdin)
for lib in d:
    print(f'{lib[\"id\"]}|{lib[\"name\"]}|{lib[\"type\"]}')
" 2>/dev/null); do
    ID=$(echo "$row" | cut -d'|' -f1)
    NAME=$(echo "$row" | cut -d'|' -f2)
    TYPE=$(echo "$row" | cut -d'|' -f3)
    echo "  Habilitando: $NAME ($TYPE)"
    curl -s -b "$COOKIE" -X POST "$J_HOST/api/v1/settings/jellyfin/library" \
      -H "Content-Type: application/json" \
      -d "{\"id\":\"$ID\",\"name\":\"$NAME\",\"type\":\"$TYPE\",\"enabled\":true}"
    echo ""
  done

  # Sync now
  echo -e "\nSincronizando..."
  SYNC=$(curl -s -b "$COOKIE" -X POST "$J_HOST/api/v1/settings/jellyfin/sync" \
    -H "Content-Type: application/json" \
    -d '{}')
  echo "Sync: $SYNC"

  # Verify
  sleep 3
  echo -e "\nVerificando:"
  curl -s -b "$COOKIE" "$J_HOST/api/v1/settings/jellyfin/library" | python3 -c "
import sys, json
d = json.load(sys.stdin)
for lib in d:
    print(f'  📁 {lib.get(\"name\")} - enabled: {lib.get(\"enabled\")}')
" 2>/dev/null

  echo -e "\n✓ Listo!"
else
  echo "✗ Login failed"
fi
