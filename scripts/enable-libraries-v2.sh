#!/usr/bin/env bash
# Enable libraries via PUT
set -euo pipefail

J_HOST="http://172.20.0.94:5055"
COOKIE="/tmp/js_cookies_enable2"

rm -f "$COOKIE"
curl -s -c "$COOKIE" -X POST "$J_HOST/api/v1/auth/jellyfin" \
  -H "Content-Type: application/json" \
  -d '{"username":"admin","password":"maniako4.20"}' > /dev/null

if grep -q "connect.sid" "$COOKIE" 2>/dev/null; then
  echo "✓ Login OK"

  # Get libraries
  LIBS=$(curl -s -b "$COOKIE" "$J_HOST/api/v1/settings/jellyfin/library?sync=false")
  
  # Try PUT/PATCH to enable each library
  for row in $(echo "$LIBS" | python3 -c "
import sys, json
d = json.load(sys.stdin)
for lib in d:
    print(f'{lib[\"id\"]}|{lib[\"name\"]}|{lib[\"type\"]}')
" 2>/dev/null); do
    ID=$(echo "$row" | cut -d'|' -f1)
    NAME=$(echo "$row" | cut -d'|' -f2)
    TYPE=$(echo "$row" | cut -d'|' -f3)
    
    echo "Habilitando: $NAME"
    # Try PUT
    PUT_RESP=$(curl -s -b "$COOKIE" -X PUT "$J_HOST/api/v1/settings/jellyfin/library" \
      -H "Content-Type: application/json" \
      -d "{\"id\":\"$ID\",\"name\":\"$NAME\",\"type\":\"$TYPE\",\"enabled\":true}")
    echo "  PUT: $PUT_RESP"
    
    # Try PATCH
    PATCH_RESP=$(curl -s -b "$COOKIE" -X PATCH "$J_HOST/api/v1/settings/jellyfin/library" \
      -H "Content-Type: application/json" \
      -d "{\"id\":\"$ID\",\"name\":\"$NAME\",\"type\":\"$TYPE\",\"enabled\":true}")
    echo "  PATCH: $PATCH_RESP"
    
    # Try with /library/{id}
    ID_RESP=$(curl -s -b "$COOKIE" -X PUT "$J_HOST/api/v1/settings/jellyfin/library/$ID" \
      -H "Content-Type: application/json" \
      -d "{\"enabled\":true}")
    echo "  PUT /library/$ID: $ID_RESP"
  done

  # Sync
  echo -e "\nSincronizando..."
  curl -s -b "$COOKIE" -X POST "$J_HOST/api/v1/settings/jellyfin/sync" \
    -H "Content-Type: application/json" \
    -d '{}'
  echo ""

  sleep 3
  echo -e "\nVerificando:"
  curl -s -b "$COOKIE" "$J_HOST/api/v1/settings/jellyfin/library" | python3 -c "
import sys, json
d = json.load(sys.stdin)
for lib in d:
    print(f'  📁 {lib.get(\"name\")} - enabled: {lib.get(\"enabled\")}')
" 2>/dev/null
fi
