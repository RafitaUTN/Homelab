#!/usr/bin/env bash
# Full reconfiguration of Radarr + Sonarr + Prowlarr
set -euo pipefail

echo "=== FULL RECONFIGURATION ==="

RADARR_KEY="af8235e473494ba583d18f518bcaf424"
SONARR_KEY="c57ed32334994c549a6736f434ed6731"
PROWLARR_KEY="7c9c75aadeb448d7b5a807c799018d69"

# ========================================
# 1. Prowlarr - Check indexers
# ========================================
echo ""
echo "=== Prowlarr Indexers ==="
IDX=$(curl -s "http://172.20.0.93:9696/api/v1/indexer?apikey=$PROWLARR_KEY")
echo "$IDX" | python3 -c "
import sys,json; d=json.load(sys.stdin)
print(f'  Total: {len(d)}')
for i in d:
    print(f'  - {i.get(\"name\")} (enabled: {i.get(\"enable\",False)}, priority: {i.get(\"priority\",0)})')
" 2>/dev/null
if [ "$(echo "$IDX" | python3 -c "import sys,json; print(len(json.load(sys.stdin)))" 2>/dev/null)" -eq 0 ]; then
  echo "  No indexers! Adding default ones..."
  for idx in '{"name":"1337x","implementation":"Torznab","configContract":"TorznabSettings","fields":[{"name":"baseUrl","value":"https://1337x.to"},{"name":"apiPath","value":"/torznab/api"},{"name":"minimumSeeders","value":1}],"protocol":"torrent","priority":25,"privacy":"public"}' \
    '{"name":"The Pirate Bay","implementation":"Torznab","configContract":"TorznabSettings","fields":[{"name":"baseUrl","value":"https://thepiratebay.org"},{"name":"apiPath","value":"/torznab/api"},{"name":"minimumSeeders","value":1}],"protocol":"torrent","priority":25,"privacy":"public"}'; do
    curl -s -X POST "http://172.20.0.93:9696/api/v1/indexer?apikey=$PROWLARR_KEY" -H "Content-Type: application/json" -d "$idx" > /dev/null
  done
  echo "  2 indexers added"
fi

# ========================================
# 2. Radarr - Add root folder + download client + sync indexers
# ========================================
echo ""
echo "=== Radarr Setup ==="

# Root folder
echo "1. Root folder /media/movies..."
curl -s -X POST "http://172.20.0.91:7878/api/v3/rootfolder?apikey=$RADARR_KEY" \
  -H "Content-Type: application/json" \
  -d '{"path":"/media/movies"}' > /dev/null

# Download client (qBittorrent)
echo "2. Download client qBittorrent..."
curl -s -X POST "http://172.20.0.91:7878/api/v3/downloadclient?apikey=$RADARR_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "name":"qBittorrent",
    "implementation":"QBittorrent",
    "configContract":"QBittorrentSettings",
    "fields":[
      {"name":"host","value":"172.20.0.90"},
      {"name":"port","value":8080},
      {"name":"username","value":"admin"},
      {"name":"password","value":"maniako4.20"},
      {"name":"category","value":"radarr"}
    ]
  }' > /dev/null

# Sync Prowlarr indexers to Radarr
echo "3. Syncing indexers from Prowlarr..."
curl -s -X POST "http://172.20.0.91:7878/api/v3/indexer/action/syncAll?apikey=$RADARR_KEY" > /dev/null

# Verify
echo "4. Verifying..."
curl -s "http://172.20.0.91:7878/api/v3/downloadclient?apikey=$RADARR_KEY" | python3 -c "
import sys,json; d=json.load(sys.stdin)
print(f'  Download clients: {len(d)}')
" 2>/dev/null
curl -s "http://172.20.0.91:7878/api/v3/rootfolder?apikey=$RADARR_KEY" | python3 -c "
import sys,json; d=json.load(sys.stdin)
print(f'  Root folders: {len(d)}')
" 2>/dev/null

# ========================================
# 3. Sonarr - Add root folder + download client + sync indexers
# ========================================
echo ""
echo "=== Sonarr Setup ==="

# Root folder
echo "1. Root folder /media/tv..."
curl -s -X POST "http://172.20.0.92:8989/api/v3/rootfolder?apikey=$SONARR_KEY" \
  -H "Content-Type: application/json" \
  -d '{"path":"/media/tv"}' > /dev/null

# Download client (qBittorrent)
echo "2. Download client qBittorrent..."
curl -s -X POST "http://172.20.0.92:8989/api/v3/downloadclient?apikey=$SONARR_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "name":"qBittorrent",
    "implementation":"QBittorrent",
    "configContract":"QBittorrentSettings",
    "fields":[
      {"name":"host","value":"172.20.0.90"},
      {"name":"port","value":8080},
      {"name":"username","value":"admin"},
      {"name":"password","value":"maniako4.20"},
      {"name":"category","value":"sonarr"}
    ]
  }' > /dev/null

# Sync Prowlarr indexers to Sonarr
echo "3. Syncing indexers from Prowlarr..."
curl -s -X POST "http://172.20.0.92:8989/api/v3/indexer/action/syncAll?apikey=$SONARR_KEY" > /dev/null

# Verify
echo "4. Verifying..."
curl -s "http://172.20.0.92:8989/api/v3/downloadclient?apikey=$SONARR_KEY" | python3 -c "
import sys,json; d=json.load(sys.stdin)
print(f'  Download clients: {len(d)}')
" 2>/dev/null
curl -s "http://172.20.0.92:8989/api/v3/rootfolder?apikey=$SONARR_KEY" | python3 -c "
import sys,json; d=json.load(sys.stdin)
print(f'  Root folders: {len(d)}')
" 2>/dev/null

# ========================================
# 4. qBittorrent - Add radarr/sonarr categories
# ========================================
echo ""
echo "=== qBittorrent Categories ==="
QB_COOKIE="/tmp/qb_cat"
rm -f "$QB_COOKIE"
curl -s -c "$QB_COOKIE" --data "username=admin&password=maniako4.20" "http://172.20.0.90:8080/api/v2/auth/login" > /dev/null

# Add categories
curl -s -b "$QB_COOKIE" --data "category=radarr&savePath=/downloads/torrents/radarr" "http://172.20.0.90:8080/api/v2/torrents/createCategory" > /dev/null
echo "  Category radarr added"
curl -s -b "$QB_COOKIE" --data "category=sonarr&savePath=/downloads/torrents/sonarr" "http://172.20.0.90:8080/api/v2/torrents/createCategory" > /dev/null
echo "  Category sonarr added"

# Create directories
sudo mkdir -p /opt/homelab/volumes/downloads/torrents/radarr
sudo mkdir -p /opt/homelab/volumes/downloads/torrents/sonarr
sudo chown -R 1000:1000 /opt/homelab/volumes/downloads

echo ""
echo "=== VERIFICATION ==="
echo ""
echo "Radarr:"
curl -s "http://172.20.0.91:7878/api/v3/downloadclient?apikey=$RADARR_KEY" | python3 -c "
import sys,json
for c in json.load(sys.stdin):
    print(f'  Download client: {c[\"name\"]} -> {c[\"host\"]}:{c[\"port\"]}')
" 2>/dev/null

echo "Sonarr:"
curl -s "http://172.20.0.92:8989/api/v3/downloadclient?apikey=$SONARR_KEY" | python3 -c "
import sys,json
for c in json.load(sys.stdin):
    print(f'  Download client: {c[\"name\"]} -> {c[\"host\"]}:{c[\"port\"]}')
" 2>/dev/null

echo ""
echo "=== DONE ==="
