#!/usr/bin/env bash
# Add Radarr/Sonarr to Jellyseerr - with all required fields
set -euo pipefail

J_HOST="http://172.20.0.94:5055"
COOKIE="/tmp/js_cookies_final2"

echo "=== Logging in ==="
rm -f "$COOKIE"
curl -s -c "$COOKIE" -X POST "$J_HOST/api/v1/auth/jellyfin" \
  -H "Content-Type: application/json" \
  -d '{"username":"admin","password":"maniako4.20"}' > /dev/null

if ! grep -q "connect.sid" "$COOKIE" 2>/dev/null; then
  echo "✗ Login failed"
  exit 1
fi
echo "✓ Logged in!"

# First, let's get Radarr profiles/quality profile options
echo ""
echo "=== Testing Radarr connection first ==="
RADARR_TEST=$(curl -s -b "$COOKIE" -X POST "$J_HOST/api/v1/settings/radarr/test" \
  -H "Content-Type: application/json" \
  -d '{
    "hostname": "172.20.0.91",
    "port": 7878,
    "apiKey": "af8235e473494ba583d18f518bcaf424",
    "useSsl": false,
    "baseUrl": ""
  }')
echo "  Test: $RADARR_TEST"

echo ""
echo "=== Adding Radarr ==="
RADARR=$(curl -s -b "$COOKIE" -X POST "$J_HOST/api/v1/settings/radarr" \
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
    "tags": [],
    "activeDirectory": "/media/movies"
  }')
echo "  Radarr: $RADARR"

echo ""
echo "=== Testing Sonarr connection ==="
SONARR_TEST=$(curl -s -b "$COOKIE" -X POST "$J_HOST/api/v1/settings/sonarr/test" \
  -H "Content-Type: application/json" \
  -d '{
    "hostname": "172.20.0.92",
    "port": 8989,
    "apiKey": "c57ed32334994c549a6736f434ed6731",
    "useSsl": false,
    "baseUrl": ""
  }')
echo "  Test: $SONARR_TEST"

echo ""
echo "=== Adding Sonarr ==="
SONARR=$(curl -s -b "$COOKIE" -X POST "$J_HOST/api/v1/settings/sonarr" \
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
    "seriesType": "standard",
    "activeDirectory": "/media/tv",
    "enableSeasonFolders": true
  }')
echo "  Sonarr: $SONARR"

echo ""
echo "=== Verifying ==="
curl -s -b "$COOKIE" "$J_HOST/api/v1/settings/radarr" | python3 -c "
import sys, json
d = json.load(sys.stdin)
print(f'  Radarr servers configured: {len(d) if isinstance(d, list) else \"error\"} servers')
" 2>/dev/null

curl -s -b "$COOKIE" "$J_HOST/api/v1/settings/sonarr" | python3 -c "
import sys, json
d = json.load(sys.stdin)
print(f'  Sonarr servers configured: {len(d) if isinstance(d, list) else \"error\"} servers')
" 2>/dev/null

echo ""
echo "✓ Jellyseerr completamente configurado!"
