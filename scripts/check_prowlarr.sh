#!/usr/bin/env bash
# Check Prowlarr API endpoints
set -euo pipefail
KEY="7c9c75aadeb448d7b5a807c799018d69"
echo "=== Swagger paths ==="
curl -s "http://172.20.0.93:9696/swagger.json" 2>/dev/null | python3 -c '
import sys,json
d = json.load(sys.stdin)
paths = sorted(d.get("paths",{}).keys())
for p in paths[:30]:
    print(p)
' 2>/dev/null || echo "No swagger.json"

echo ""
echo "=== Try /application ==="
curl -s "http://172.20.0.93:9696/api/v1/application?apikey=$KEY" | python3 -c 'import sys,json; d=json.load(sys.stdin); print(json.dumps(d, indent=2))' 2>/dev/null || echo "FAIL"

echo ""
echo "=== Try /application/schema ==="
curl -s "http://172.20.0.93:9696/api/v1/application/schema?apikey=$KEY" | python3 -c 'import sys,json; d=json.load(sys.stdin); [print(s.get("implementation","?")) for s in d]' 2>/dev/null || echo "FAIL"
