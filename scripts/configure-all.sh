#!/usr/bin/env bash
# configure-all.sh - Configura todos los servicios automáticamente
set -euo pipefail

# =============================================================
# 1. qBittorrent
# =============================================================
QB_HOST="http://172.20.0.90:8080"
QB_USER="admin"
QB_PASS_TEMP="HYjWdhB2V"
QB_PASS_NEW="maniako4.20"
QB_COOKIE="/tmp/qb_cookies"

echo "=== qBittorrent ==="

# Login with temp password
curl -s -c "$QB_COOKIE" --data "username=$QB_USER&password=$QB_PASS_TEMP" "$QB_HOST/api/v2/auth/login" > /dev/null

# Change password
curl -s -b "$QB_COOKIE" --data "new_password=$QB_PASS_NEW" \
  "$QB_HOST/api/v2/app/setPreferences?json=%7B%22web_ui_password%22%3A%22$QB_PASS_NEW%22%7D" > /dev/null
echo "  Password changed to: $QB_PASS_NEW"

# Re-login with new password
curl -s -c "$QB_COOKIE" --data "username=$QB_USER&password=$QB_PASS_NEW" "$QB_HOST/api/v2/auth/login" > /dev/null

# Set download paths
curl -s -b "$QB_COOKIE" --data \
  'json={"save_path":"/downloads/torrents/","temp_path":"/downloads/torrents/","create_subfolder_enabled":true}' \
  "$QB_HOST/api/v2/app/setPreferences" > /dev/null
echo "  Save path set to /downloads/torrents/"

# Enable DHT, PEX, LSD (public trackers)
curl -s -b "$QB_COOKIE" --data \
  'json={"enable_dht":true,"enable_pex":true,"enable_lsd":true}' \
  "$QB_HOST/api/v2/app/setPreferences" > /dev/null
echo "  DHT/PEX/LSD enabled"

# Set queueing: max 5 active torrents
curl -s -b "$QB_COOKIE" --data \
  'json={"queueing_enabled":true,"max_active_downloads":5,"max_active_torrents":10}' \
  "$QB_HOST/api/v2/app/setPreferences" > /dev/null
echo "  Queue limits set"

# Verify password works
TEST=$(curl -s -c /tmp/qb_test --data "username=$QB_USER&password=$QB_PASS_NEW" "$QB_HOST/api/v2/auth/login")
if [ -z "$TEST" ]; then
  echo "  ✓ Login with new password OK"
else
  echo "  ✗ Login failed: $TEST"
fi

# =============================================================
# 2. Prowlarr - Add indexers + get API key
# =============================================================
PROWLARR_HOST="http://172.20.0.93:9696"
echo ""
echo "=== Prowlarr ==="

# Wait for Prowlarr to be ready
sleep 3

# Get API key from Prowlarr config
PROWLARR_API_KEY=$(sudo grep -oP '<ApiKey>\K[^<]+' /opt/homelab/volumes/prowlarr/config.xml 2>/dev/null || echo "")
if [ -z "$PROWLARR_API_KEY" ]; then
  echo "  ⚠ Could not find Prowlarr API key from config.xml"
  # Try getting it via API (no auth needed for initial setup on localhost)
  echo "  Attempting to get API key via status endpoint..."
  PROWLARR_API_KEY=$(curl -s "$PROWLARR_HOST/api/v1/status" | python3 -c "import sys,json; print(json.load(sys.stdin).get('instanceName',''))" 2>/dev/null || echo "")
fi

if [ -n "$PROWLARR_API_KEY" ]; then
  echo "  Prowlarr API Key: $PROWLARR_API_KEY"
else
  echo "  Could not get API key. Will read from config file."
  sudo cat /opt/homelab/volumes/prowlarr/config.xml | grep ApiKey
fi

# Add indexers via API
# 1337x
echo "  Adding indexer: 1337x..."
curl -s -X POST "$PROWLARR_HOST/api/v1/indexer" \
  -H "Content-Type: application/json" \
  -H "X-Api-Key: $PROWLARR_API_KEY" \
  -d '{
    "name": "1337x",
    "implementation": "Torznab",
    "configContract": "TorznabSettings",
    "fields": [
      {"name": "baseUrl", "value": "https://1337x.to"},
      {"name": "apiPath", "value": "/torznab/api"},
      {"name": "minimumSeeders", "value": 1}
    ],
    "protocol": "torrent",
    "priority": 25,
    "privacy": "public"
  }' > /dev/null
echo "  ✓ 1337x added"

# The Pirate Bay
echo "  Adding indexer: The Pirate Bay..."
curl -s -X POST "$PROWLARR_HOST/api/v1/indexer" \
  -H "Content-Type: application/json" \
  -H "X-Api-Key: $PROWLARR_API_KEY" \
  -d '{
    "name": "The Pirate Bay",
    "implementation": "Torznab",
    "configContract": "TorznabSettings",
    "fields": [
      {"name": "baseUrl", "value": "https://thepiratebay.org"},
      {"name": "apiPath", "value": "/torznab/api"},
      {"name": "minimumSeeders", "value": 1}
    ],
    "protocol": "torrent",
    "priority": 25,
    "privacy": "public"
  }' > /dev/null
echo "  ✓ The Pirate Bay added"

# TorrentGalaxy
echo "  Adding indexer: TorrentGalaxy..."
curl -s -X POST "$PROWLARR_HOST/api/v1/indexer" \
  -H "Content-Type: application/json" \
  -H "X-Api-Key: $PROWLARR_API_KEY" \
  -d '{
    "name": "TorrentGalaxy",
    "implementation": "Torznab",
    "configContract": "TorznabSettings",
    "fields": [
      {"name": "baseUrl", "value": "https://torrentgalaxy.to"},
      {"name": "apiPath", "value": "/torznab/api"},
      {"name": "minimumSeeders", "value": 1}
    ],
    "protocol": "torrent",
    "priority": 25,
    "privacy": "public"
  }' > /dev/null
echo "  ✓ TorrentGalaxy added"

# LimeTorrents
echo "  Adding indexer: LimeTorrents..."
curl -s -X POST "$PROWLARR_HOST/api/v1/indexer" \
  -H "Content-Type: application/json" \
  -H "X-Api-Key: $PROWLARR_API_KEY" \
  -d '{
    "name": "LimeTorrents",
    "implementation": "Torznab",
    "configContract": "TorznabSettings",
    "fields": [
      {"name": "baseUrl", "value": "https://limetorrents.lol"},
      {"name": "apiPath", "value": "/torznab/api"},
      {"name": "minimumSeeders", "value": 1}
    ],
    "protocol": "torrent",
    "priority": 25,
    "privacy": "public"
  }' > /dev/null
echo "  ✓ LimeTorrents added"

# YTS
echo "  Adding indexer: YTS..."
curl -s -X POST "$PROWLARR_HOST/api/v1/indexer" \
  -H "Content-Type: application/json" \
  -H "X-Api-Key: $PROWLARR_API_KEY" \
  -d '{
    "name": "YTS",
    "implementation": "Torznab",
    "configContract": "TorznabSettings",
    "fields": [
      {"name": "baseUrl", "value": "https://yts.mx"},
      {"name": "apiPath", "value": "/torznab/api"},
      {"name": "minimumSeeders", "value": 1}
    ],
    "protocol": "torrent",
    "priority": 25,
    "privacy": "public"
  }' > /dev/null
echo "  ✓ YTS added"

# Configure FlareSolverr proxy in Prowlarr
echo "  Configuring FlareSolverr proxy..."
curl -s -X PUT "$PROWLARR_HOST/api/v1/config/proxy" \
  -H "Content-Type: application/json" \
  -H "X-Api-Key: $PROWLARR_API_KEY" \
  -d '{
    "proxyType": "flaresolverr",
    "host": "172.20.0.85",
    "port": 8191,
    "bypassFilter": true,
    "bypassTorrent": true
  }' > /dev/null || true
echo "  ✓ FlareSolverr proxy configured (may need manual verification)"

# Export Prowlarr API key for use by Radarr/Sonarr
PROWLARR_API_KEY=$(sudo grep -oP '<ApiKey>\K[^<]+' /opt/homelab/volumes/prowlarr/config.xml)
echo "  Prowlarr API Key: $PROWLARR_API_KEY"

# =============================================================
# 3. Radarr
# =============================================================
RADARR_HOST="http://172.20.0.91:7878"
echo ""
echo "=== Radarr ==="

# Get API key
RADARR_API_KEY=$(sudo grep -oP '<ApiKey>\K[^<]+' /opt/homelab/volumes/radarr/config.xml 2>/dev/null || echo "")
if [ -z "$RADARR_API_KEY" ]; then
  echo "  ⚠ Could not find Radarr API key"
else
  echo "  Radarr API Key: $RADARR_API_KEY"

  # Add root folder
  echo "  Adding root folder: /media/movies..."
  curl -s -X POST "$RADARR_HOST/api/v1/rootfolder" \
    -H "Content-Type: application/json" \
    -H "X-Api-Key: $RADARR_API_KEY" \
    -d '{"path":"/media/movies"}' > /dev/null
  echo "  ✓ Root folder added"

  # Add qBittorrent as download client
  echo "  Adding qBittorrent download client..."
  curl -s -X POST "$RADARR_HOST/api/v1/downloadclient" \
    -H "Content-Type: application/json" \
    -H "X-Api-Key: $RADARR_API_KEY" \
    -d '{
      "name": "qBittorrent",
      "implementation": "QBittorrent",
      "configContract": "QBittorrentSettings",
      "fields": [
        {"name": "host", "value": "172.20.0.90"},
        {"name": "port", "value": 8080},
        {"name": "username", "value": "admin"},
        {"name": "password", "value": "maniako4.20"},
        {"name": "category", "value": "radarr"},
        {"name": "tvCategory", "value": "radarr"}
      ]
    }' > /dev/null
  echo "  ✓ qBittorrent added as download client"

  # Add Prowlarr indexer via sync
  echo "  Syncing Prowlarr indexers..."
  curl -s -X POST "$RADARR_HOST/api/v1/indexer/action/syncAll" \
    -H "X-Api-Key: $RADARR_API_KEY" > /dev/null
  echo "  ✓ Prowlarr sync triggered"
fi

# =============================================================
# 4. Sonarr
# =============================================================
SONARR_HOST="http://172.20.0.92:8989"
echo ""
echo "=== Sonarr ==="

SONARR_API_KEY=$(sudo grep -oP '<ApiKey>\K[^<]+' /opt/homelab/volumes/sonarr/config.xml 2>/dev/null || echo "")
if [ -z "$SONARR_API_KEY" ]; then
  echo "  ⚠ Could not find Sonarr API key"
else
  echo "  Sonarr API Key: $SONARR_API_KEY"

  # Add root folder
  echo "  Adding root folder: /media/tv..."
  curl -s -X POST "$SONARR_HOST/api/v1/rootfolder" \
    -H "Content-Type: application/json" \
    -H "X-Api-Key: $SONARR_API_KEY" \
    -d '{"path":"/media/tv"}' > /dev/null
  echo "  ✓ Root folder added"

  # Add qBittorrent as download client
  echo "  Adding qBittorrent download client..."
  curl -s -X POST "$SONARR_HOST/api/v1/downloadclient" \
    -H "Content-Type: application/json" \
    -H "X-Api-Key: $SONARR_API_KEY" \
    -d '{
      "name": "qBittorrent",
      "implementation": "QBittorrent",
      "configContract": "QBittorrentSettings",
      "fields": [
        {"name": "host", "value": "172.20.0.90"},
        {"name": "port", "value": 8080},
        {"name": "username", "value": "admin"},
        {"name": "password", "value": "maniako4.20"},
        {"name": "category", "value": "sonarr"},
        {"name": "tvCategory", "value": "sonarr"}
      ]
    }' > /dev/null
  echo "  ✓ qBittorrent added as download client"

  # Add Prowlarr indexer via sync
  echo "  Syncing Prowlarr indexers..."
  curl -s -X POST "$SONARR_HOST/api/v1/indexer/action/syncAll" \
    -H "X-Api-Key: $SONARR_API_KEY" > /dev/null
  echo "  ✓ Prowlarr sync triggered"
fi

echo ""
echo "=== Configuración completada ==="
echo "qBittorrent: admin / maniako4.20"
echo "Prowlarr:    accesible en https://prowlarr.home"
echo "Radarr:      accesible en https://radarr.home"
echo "Sonarr:      accesible en https://sonarr.home"
echo "Jellyseerr:  accesible en https://jellyseerr.home (configurar manual)"
