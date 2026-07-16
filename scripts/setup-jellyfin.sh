#!/usr/bin/env bash
# setup-jellyfin.sh - Complete Jellyfin first-time setup
set -euo pipefail

JF_URL="http://172.20.0.81:8096"
ADMIN_USER="admin"
ADMIN_PASS="maniako4.20"

echo "=== Jellyfin First-Time Setup ==="

echo "Step 1: Set language and country"
curl -s -X POST "$JF_URL/Startup/Configuration" \
  -H "Content-Type: application/json" \
  -d '{"UICulture":"es","MetadataCountryCode":"ES","PreferredMetadataLanguage":"es","QuickMode":true}' > /dev/null
echo "  OK"

echo "Step 2: Create admin user"
curl -s -X POST "$JF_URL/Startup/User" \
  -H "Content-Type: application/json" \
  -d "{\"Name\":\"$ADMIN_USER\",\"Password\":\"$ADMIN_PASS\"}" > /dev/null
echo "  OK"

echo "Step 3: Complete wizard"
curl -s -X POST "$JF_URL/Startup/Complete" > /dev/null
echo "  OK"

echo "Step 4: Get Threadfin M3U URL"
sleep 3
M3U_URL=$(curl -s "http://172.20.0.80:34400/api/playlist.m3u" 2>/dev/null || echo "")
if [ -z "$M3U_URL" ]; then
  M3U_URL="http://172.20.0.80:34400/threadfin/api/playlist.m3u"
fi
echo "  Threadfin M3U: $M3U_URL"

echo ""
echo "=== DONE ==="
echo "Jellyfin admin: $ADMIN_USER / $ADMIN_PASS"
echo "Login at: http://192.168.10.100:8096"
echo ""
echo "Next steps:"
echo "  1. Login to Jellyfin at http://192.168.10.100:8096"
echo "  2. Go to Dashboard -> Live TV"
echo "  3. Add M3U Tuner with URL: $M3U_URL"
echo "  4. Add EPG if you have one"
