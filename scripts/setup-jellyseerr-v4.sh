#!/usr/bin/env bash
# Jellyseerr setup with email field
set -euo pipefail

J_HOST="http://172.20.0.94:5055"
COOKIE="/tmp/js_cookies"

echo "=== Jellyseerr Setup (with email) ==="

# Login via Jellyfin with email field
echo "Logging in with Jellyfin..."
JF_LOGIN=$(curl -s -c "$COOKIE" -X POST "$J_HOST/api/v1/auth/jellyfin" \
  -H "Content-Type: application/json" \
  -d '{"username":"admin","password":"maniako4.20","hostname":"172.20.0.81","port":8096,"useSsl":false,"urlBase":"","email":"admin@homelab.home","serverType":4}')
echo "Response: $JF_LOGIN"

# Also try without serverType
echo ""
echo "Trying without serverType..."
JF_LOGIN2=$(curl -s -c "$COOKIE" -X POST "$J_HOST/api/v1/auth/jellyfin" \
  -H "Content-Type: application/json" \
  -d '{"username":"admin","password":"maniako4.20","hostname":"172.20.0.81","port":8096,"useSsl":false,"urlBase":"","email":"admin@homelab.home"}')
echo "Response: $JF_LOGIN2"
