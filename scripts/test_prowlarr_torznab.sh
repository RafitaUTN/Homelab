#!/usr/bin/env bash
# Test Prowlarr Torznab endpoints
set -euo pipefail
KEY="7c9c75aadeb448d7b5a807c799018d69"

echo "=== Test caps at /api/v1 ==="
curl -s "http://172.20.0.93:9696/api/v1?t=caps&apikey=$KEY" | head -c 500
echo ""
echo "=== Test caps at / ==="
curl -s "http://172.20.0.93:9696?t=caps&apikey=$KEY" | head -c 500
echo ""
echo "=== Indexer IDs ==="
curl -s "http://172.20.0.93:9696/api/v1/indexer?apikey=$KEY" | python3 -c '
import sys,json
for i in json.load(sys.stdin):
    print(f"  ID={i.get(\"id\")} Name={i.get(\"name\")} Enabled={i.get(\"enable\")}")
'
echo ""
echo "=== Test caps with indexer ID path ==="
curl -s "http://172.20.0.93:9696/1/api?t=caps&apikey=$KEY" | head -c 500
