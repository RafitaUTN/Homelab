#!/usr/bin/env bash
# Check Prowlarr logs and definition status
set -euo pipefail
echo "=== Prowlarr Logs (errors/warnings) ==="
sudo docker logs prowlarr 2>&1 | grep -i "error\|warn\|definition\|cardigann\|indexer\|update" | tail -30
echo ""
echo "=== Definition files ==="
sudo docker exec prowlarr ls -la /app/prowlarr/bin/Definitions/ 2>/dev/null | head -20 || echo "No Definitions dir at expected path"
echo ""
sudo docker exec prowlarr find / -name "*.yml" -path "*/Definitions/*" 2>/dev/null | head -20 || echo "No yml files found"
echo ""
echo "=== Check for Cardigann definitions ==="
sudo docker exec prowlarr find / -name "*1337*" 2>/dev/null | head -5
sudo docker exec prowlarr find / -name "*pirate*" 2>/dev/null | head -5
