#!/usr/bin/env bash
# Watch both logs during auth attempt
set -euo pipefail

J_HOST="http://172.20.0.94:5055"

# Make the auth call and capture Jellyfin logs before/after
echo "=== JF log before ==="
docker logs jellyfin 2>&1 | tail -5

echo ""
echo "=== Making auth call ==="
curl -s -X POST "$J_HOST/api/v1/auth/jellyfin" \
  -H "Content-Type: application/json" \
  -d '{"username":"admin","password":"maniako4.20","hostname":"172.20.0.81","port":8096,"useSsl":false,"urlBase":"","serverType":4}'
echo ""

sleep 1
echo ""
echo "=== Jellyfin log after ==="
docker logs jellyfin 2>&1 | tail -5

echo ""
echo "=== Jellyseerr log after ==="
docker logs jellyseerr 2>&1 | tail -5
