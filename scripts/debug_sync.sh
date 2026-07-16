#!/usr/bin/env bash
# Try different sync methods
KEY="7c9c75aadeb448d7b5a807c799018d69"
BASE="http://172.20.0.93:9696/api/v1"

echo "=== GET /applications/1/sync ==="
curl -sv "$BASE/applications/1/sync?apikey=$KEY" 2>&1 | grep -E "< HTTP|{"

echo ""
echo "=== PUT /applications/1/sync ==="
curl -sv -X PUT "$BASE/applications/1/sync?apikey=$KEY" 2>&1 | grep -E "< HTTP|{"

echo ""
echo "=== PATCH /applications/1 ==="
curl -sv -X PATCH "$BASE/applications/1?apikey=$KEY" -H "Content-Type: application/json" -d '{"syncLevel":"fullSync"}' 2>&1 | grep -E "< HTTP|{"

echo ""
echo "=== Try /applications/1/test ==="
curl -sv "$BASE/applications/1/test?apikey=$KEY" 2>&1 | grep -E "< HTTP|{"

echo ""
echo "=== Radarr logs for sync ==="
sudo docker logs radarr 2>&1 | grep -i "sync\|prowlarr\|indexer" | tail -5 || echo "(none)"
