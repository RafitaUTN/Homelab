#!/usr/bin/env bash
# Debug Prowlarr API connectivity
set -euo pipefail
KEY="7c9c75aadeb448d7b5a807c799018d69"

echo "=== Prowlarr API Test ==="
# Test basic status
curl -sv "http://172.20.0.93:9696/api/v1/system/status?apikey=$KEY" 2>&1 | tail -5
echo "---"
# Test indexer endpoint (known working from earlier)
curl -s "http://172.20.0.93:9696/api/v1/indexer?apikey=$KEY" | python3 -c 'import sys,json; d=json.load(sys.stdin); print(f"Indexers: {len(d)}")' 2>/dev/null
echo "---"
# List all possible API paths
curl -s "http://172.20.0.93:9696/api/v1" 2>/dev/null | head -c 500
echo "---"
# Check if there's an indexer endpoint
curl -s "http://172.20.0.93:9696/api" 2>/dev/null | head -c 500
