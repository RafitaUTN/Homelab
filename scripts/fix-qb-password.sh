#!/usr/bin/env bash
# configure-qb.sh - Fija contraseña de qBittorrent
set -euo pipefail

QB_HOST="http://172.20.0.90:8080"
QB_COOKIE="/tmp/qb_cookies"

echo "=== qBittorrent Password Fix ==="

# Login with temp password
curl -s -c "$QB_COOKIE" --data "username=admin&password=HYjWdhB2V" "$QB_HOST/api/v2/auth/login" > /dev/null

# Set new password via setPreferences
curl -s -b "$QB_COOKIE" --data 'json={"web_ui_password":"maniako4.20"}' "$QB_HOST/api/v2/app/setPreferences"
echo ""

sleep 2

# Re-login with new password
rm -f "$QB_COOKIE"
RESULT=$(curl -s -c "$QB_COOKIE" --data "username=admin&password=maniako4.20" "$QB_HOST/api/v2/auth/login")
if [ -z "$RESULT" ]; then
  echo "Login OK with new password!"

  # Set save path
  curl -s -b "$QB_COOKIE" --data 'json={"save_path":"/downloads/torrents/","temp_path":"/downloads/torrents/","create_subfolder_enabled":true}' "$QB_HOST/api/v2/app/setPreferences" > /dev/null
  echo "Save path set"

  # Enable DHT/PEX/LSD
  curl -s -b "$QB_COOKIE" --data 'json={"enable_dht":true,"enable_pex":true,"enable_lsd":true}' "$QB_HOST/api/v2/app/setPreferences" > /dev/null
  echo "DHT/PEX/LSD enabled"

  # Set queue limits
  curl -s -b "$QB_COOKIE" --data 'json={"queueing_enabled":true,"max_active_downloads":5,"max_active_torrents":10}' "$QB_HOST/api/v2/app/setPreferences" > /dev/null
  echo "Queue limits set"

  # Get version to verify
  VERSION=$(curl -s -b "$QB_COOKIE" "$QB_HOST/api/v2/app/version")
  echo "qBittorrent version: $VERSION"
else
  echo "Login FAILED: $RESULT"
fi
