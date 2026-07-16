#!/usr/bin/env bash
# Setup Jellyfin libraries - alternative API approach
set -euo pipefail

JF_HOST="http://172.20.0.81:8096"

echo "=== Jellyfin - Crear Bibliotecas ==="

# Login
AUTH='MediaBrowser Client="Jellyseerr", Device="Jellyseerr", DeviceId="jellyseerr", Version="1.0.0"'
LOGIN=$(curl -s -X POST "$JF_HOST/Users/AuthenticateByName" \
  -H "Content-Type: application/json" \
  -H "X-Emby-Authorization: $AUTH" \
  -d '{"Username":"admin","Pw":"maniako4.20"}')
TOKEN=$(echo "$LOGIN" | python3 -c "import sys,json;print(json.load(sys.stdin).get('AccessToken',''))" 2>/dev/null)
echo "Token: ${TOKEN:0:20}..."

# Add Movies library via query params
echo ""
echo "1. Agregando Movies..."
curl -sv -X POST "$JF_HOST/Library/VirtualFolders?name=Movies&collectionType=movies&refreshLibrary=true" \
  -H "X-Emby-Token: $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"Paths":["/media/movies"]}' 2>&1 | grep -E '(HTTP|location|error|Error|{"name":)'
echo ""

# Add TV Shows library via query params
echo "2. Agregando TV Shows..."
curl -sv -X POST "$JF_HOST/Library/VirtualFolders?name=TV%20Shows&collectionType=tvshows&refreshLibrary=true" \
  -H "X-Emby-Token: $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"Paths":["/media/tv"]}' 2>&1 | grep -E '(HTTP|location|error|Error|{"name":)'
echo ""

# Verify
echo "3. Bibliotecas finales:"
curl -s -H "X-Emby-Token: $TOKEN" "$JF_HOST/Library/VirtualFolders" | python3 -c "
import sys, json
d = json.load(sys.stdin)
for lib in d:
    print(f'  📁 {lib.get(\"Name\")} - {lib.get(\"CollectionType\")}')
    for fol in lib.get('FolderId', []):
        print(f'     Path: {fol}')
if not d:
    print('  (ninguna)')
" 2>/dev/null
