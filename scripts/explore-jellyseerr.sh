#!/usr/bin/env bash
# Explore Jellyseerr API
J_HOST="http://172.20.0.94:5055"

echo "=== Jellyseerr API Discovery ==="

# Check main page JS files
echo "--- Main page ---"
curl -s "$J_HOST/" | grep -oE 'src="[^"]+\.js"[^>]*>' | head -5

echo "--- Trying auth endpoints ---"
for ep in register init signup; do
  RESULT=$(curl -s -o /dev/null -w "%{http_code}" "$J_HOST/api/v1/auth/$ep")
  echo "  POST /api/v1/auth/$ep → $RESULT"
done

echo "--- Trying alternative endpoints ---"
for ep in "auth/register" "auth/setup" "auth/init" "auth/firsttime" "setup/init" "setup/register"; do
  RESULT=$(curl -s -o /dev/null -w "%{http_code}" "$J_HOST/api/v1/$ep")
  echo "  GET /api/v1/$ep → $RESULT"
done

echo "--- Checking if Jellyfin server is already connected ---"
curl -s "$J_HOST/api/v1/settings/public" | python3 -c "
import sys, json
d = json.load(sys.stdin)
print(f\"initialized: {d.get('initialized')}\")
print(f\"mediaServerType: {d.get('mediaServerType')}\")
print(f\"jellyfinExternalHost: {d.get('jellyfinExternalHost')}\")
" 2>/dev/null || echo "Parse error"
