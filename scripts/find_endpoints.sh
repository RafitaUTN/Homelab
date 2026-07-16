#!/usr/bin/env bash
# Find correct Prowlarr API endpoints
set -euo pipefail
KEY="7c9c75aadeb448d7b5a807c799018d69"
BASE="http://172.20.0.93:9696/api/v1"

echo "=== Testing various endpoints ==="
for endpoint in "application" "applications" "app" "apps"; do
    echo ""
    echo "GET /$endpoint:"
    code=$(curl -s -o /tmp/prowlarr_test.json -w "%{http_code}" "$BASE/$endpoint?apikey=$KEY" 2>/dev/null)
    echo "  HTTP $code"
    if [ "$code" = "200" ]; then
        cat /tmp/prowlarr_test.json | python3 -c 'import sys,json; d=json.load(sys.stdin); print(f"  Count: {len(d)}")'
    else
        cat /tmp/prowlarr_test.json | head -c 200
        echo ""
    fi
done

echo ""
echo "=== Radarr Indexer Schema ==="
curl -s "http://172.20.0.91:7878/api/v3/indexer/schema?apikey=af8235e473494ba583d18f518bcaf424" | python3 -c '
import sys,json; d=json.load(sys.stdin)
for s in d:
    print(f"  {s.get(\"implementation\")} - {s.get(\"implementationName\")}")
' 2>/dev/null
