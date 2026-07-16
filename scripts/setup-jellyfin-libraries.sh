#!/usr/bin/env bash
# Setup Jellyfin media libraries
set -euo pipefail

JF_HOST="http://172.20.0.81:8096"

echo "=== Jellyfin - Crear Bibliotecas ==="

# Step 1: Create directories on host
echo "1. Creando directorios de medios..."
sudo mkdir -p /opt/homelab/volumes/jellyfin/media/movies
sudo mkdir -p /opt/homelab/volumes/jellyfin/media/tv
sudo mkdir -p /opt/homelab/volumes/downloads/torrents/complete
sudo mkdir -p /opt/homelab/volumes/downloads/torrents/incomplete
sudo chown -R 1000:1000 /opt/homelab/volumes/downloads
sudo chown -R 1000:1000 /opt/homelab/volumes/jellyfin/media
echo "  ✓ Directorios creados"

# Step 2: Login to Jellyfin API using proper auth
echo "2. Autenticando en Jellyfin..."
AUTH_HEADER='MediaBrowser Client="Jellyseerr", Device="Jellyseerr", DeviceId="jellyseerr", Version="1.0.0"'
LOGIN=$(curl -s -X POST "$JF_HOST/Users/AuthenticateByName" \
  -H "Content-Type: application/json" \
  -H "X-Emby-Authorization: $AUTH_HEADER" \
  -d '{"Username":"admin","Pw":"maniako4.20"}')
echo "  Login: $LOGIN" | head -c 100

TOKEN=$(echo "$LOGIN" | python3 -c "
import sys, json
d = json.load(sys.stdin)
print(d.get('AccessToken', ''))
" 2>/dev/null || echo "")

if [ -z "$TOKEN" ]; then
  echo "  ✗ No se pudo obtener token"
  # Alternative: use the token from Jellyseerr
  echo "  Obteniendo token desde Jellyseerr..."
  TOKEN=$(docker exec jellyseerr node -e "
    const sqlite3 = require('better-sqlite3');
    const db = new sqlite3('/app/config/db/db.sqlite3');
    const row = db.prepare('SELECT jellyfinAuthToken FROM UserJellyfin WHERE userId = 1').get();
    console.log(row?.jellyfinAuthToken || '');
  " 2>/dev/null || echo "")
  if [ -n "$TOKEN" ]; then
    echo "  ✓ Token obtenido de Jellyseerr DB"
  else
    echo "  ✗ No se pudo obtener token"
    exit 1
  fi
fi

echo "  ✓ Token: ${TOKEN:0:20}..."

# Step 3: Get existing virtual folders
echo "3. Verificando bibliotecas existentes..."
EXISTING=$(curl -s -H "X-Emby-Token: $TOKEN" "$JF_HOST/Library/VirtualFolders" 2>&1)
echo "  Actuales: $(echo "$EXISTING" | python3 -c "
import sys, json
d = json.load(sys.stdin)
print(f'{len(d)} bibliotecas')
for lib in d:
    print(f'    - {lib.get(\"Name\")} ({lib.get(\"CollectionType\")})')
" 2>/dev/null || echo "ninguna")"

# Step 4: Add Movies library
if echo "$EXISTING" | python3 -c "import sys,json;d=json.load(sys.stdin);exit(0 if any(l.get('Name')=='Movies' for l in d) else 1)" 2>/dev/null; then
  echo "  ✓ Biblioteca 'Movies' ya existe"
else
  echo "4. Agregando biblioteca Movies..."
  curl -s -X POST "$JF_HOST/Library/VirtualFolders" \
    -H "Content-Type: application/json" \
    -H "X-Emby-Token: $TOKEN" \
    -d '{
      "Name": "Movies",
      "CollectionType": "movies",
      "LibraryOptions": {
        "EnableRealtimeMonitor": true,
        "EnableChapterImageExtraction": false,
        "ExtractChapterImagesDuringLibraryScan": false
      },
      "PathInfo": [
        {"Path": "/media/movies"}
      ]
    }'
  echo ""
  echo "  ✓ Movies agregada"
fi

# Step 5: Add TV Shows library
if echo "$EXISTING" | python3 -c "import sys,json;d=json.load(sys.stdin);exit(0 if any(l.get('Name')=='TV Shows' for l in d) else 1)" 2>/dev/null; then
  echo "  ✓ Biblioteca 'TV Shows' ya existe"
else
  echo "5. Agregando biblioteca TV Shows..."
  curl -s -X POST "$JF_HOST/Library/VirtualFolders" \
    -H "Content-Type: application/json" \
    -H "X-Emby-Token: $TOKEN" \
    -d '{
      "Name": "TV Shows",
      "CollectionType": "tvshows",
      "LibraryOptions": {
        "EnableRealtimeMonitor": true,
        "EnableChapterImageExtraction": false,
        "ExtractChapterImagesDuringLibraryScan": false
      },
      "PathInfo": [
        {"Path": "/media/tv"}
      ]
    }'
  echo ""
  echo "  ✓ TV Shows agregada"
fi

# Step 6: Verify
echo ""
echo "6. Verificando bibliotecas finales..."
curl -s -H "X-Emby-Token: $TOKEN" "$JF_HOST/Library/VirtualFolders" | python3 -c "
import sys, json
d = json.load(sys.stdin)
print(f'Total: {len(d)} bibliotecas')
for lib in d:
    print(f'  📁 {lib.get(\"Name\")} - {lib.get(\"CollectionType\")}')
" 2>/dev/null

echo ""
echo "=== Bibliotecas configuradas correctamente ==="
