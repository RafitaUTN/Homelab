#!/usr/bin/env bash
# Add Radarr/Sonarr to Jellyseerr - fixed cookie handling
set -euo pipefail

J_HOST="http://172.20.0.94:5055"
COOKIE="/tmp/js_cookies2"

echo "=== Logging in ==="
rm -f "$COOKIE"
RESULT=$(curl -s -c "$COOKIE" -X POST "$J_HOST/api/v1/auth/jellyfin" \
  -H "Content-Type: application/json" \
  -d '{"username":"admin","password":"maniako4.20","hostname":"172.20.0.81","port":8096,"useSsl":false,"urlBase":"","serverType":2}')
echo "$RESULT" | python3 -c "import sys,json;d=json.load(sys.stdin);print(f'User ID: {d.get(\"id\")}')" 2>/dev/null

echo "Cookie:"
cat "$COOKIE" 2>/dev/null

echo ""
echo "=== Adding Radarr ==="
RADARR_RESPONSE=$(curl -s -b "$COOKIE" -X POST "$J_HOST/api/v1/settings/radarr" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Radarr",
    "hostname": "172.20.0.91",
    "port": 7878,
    "apiKey": "af8235e473494ba583d18f518bcaf424",
    "useSsl": false,
    "baseUrl": "",
    "isDefault": true,
    "is4k": false,
    "minimumAvailability": "announced",
    "qualityProfile": 1,
    "rootFolder": "/media/movies",
    "activeProfileId": 1,
    "activeProfileName": "Any",
    "activeLanuageProfileIds": [],
    "tags": []
  }')
echo "Radarr: $RADARR_RESPONSE"

echo ""
echo "=== Adding Sonarr ==="
SONARR_RESPONSE=$(curl -s -b "$COOKIE" -X POST "$J_HOST/api/v1/settings/sonarr" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Sonarr",
    "hostname": "172.20.0.92",
    "port": 8989,
    "apiKey": "c57ed32334994c549a6736f434ed6731",
    "useSsl": false,
    "baseUrl": "",
    "isDefault": true,
    "is4k": false,
    "qualityProfile": 1,
    "rootFolder": "/media/tv",
    "activeProfileId": 1,
    "activeProfileName": "Any",
    "activeLanuageProfileIds": [],
    "tags": [],
    "enableScan": true,
    "anime": false,
    "animeQualityProfile": 1,
    "animeRootFolder": "/media/tv",
    "animeLanguageProfile": 1,
    "seasonFolders": true,
    "seriesType": "standard"
  }')
echo "Sonarr: $SONARR_RESPONSE"

echo ""
echo "=== Done ==="
