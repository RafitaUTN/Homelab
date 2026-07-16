#!/usr/bin/env bash
# Try to find the correct sync endpoint for Radarr indexers from Prowlarr
KEY="af8235e473494ba583d18f518bcaf424"
BASE="http://172.20.0.91:7878/api/v3"

echo "=== Radarr API paths ==="
for path in "indexer" "indexer/action/syncAll" "indexer/syncAll" "indexer/sync" "config/indexer"; do
    CODE=$(curl -s -o /dev/null -w "%{http_code}" "$BASE/$path?apikey=$KEY" 2>/dev/null)
    echo "  GET /$path: $CODE"
    if [ "$CODE" = "200" ]; then
        echo "  Content:"
        curl -s "$BASE/$path?apikey=$KEY" | python3 -c 'import sys,json; d=json.load(sys.stdin); print(json.dumps(d[:2] if isinstance(d,list) else d, indent=2))' 2>/dev/null
    fi
done

echo ""
echo "=== Check if Radarr has Prowlarr sync available ==="
curl -s "$BASE/indexer/schema?apikey=$KEY" | python3 -c '
import sys,json; d=json.load(sys.stdin)
[print(f"  {s.get(\"implementation\")}") for s in d if "prowlarr" in json.dumps(s).lower()]
' 2>/dev/null

echo ""
echo "=== Prowlarr check if auto-sync happened ==="
curl -s "http://172.20.0.93:9696/api/v1/applications?apikey=7c9c75aadeb448d7b5a807c799018d69" | python3 -c '
import sys,json
for a in json.load(sys.stdin):
    print(f"  {a.get(\"name\")}: syncLevel={a.get(\"syncLevel\")}, lastSync={a.get(\"lastSync\",\"never\")}")
' 2>/dev/null

echo ""
echo "=== Wait and check again ==="
sleep 5
curl -s "http://172.20.0.91:7878/api/v3/indexer?apikey=$KEY" | python3 -c '
import sys,json; d=json.load(sys.stdin)
print(f"  Radarr indexers: {len(d)}")
for i in d:
    print(f"    {i.get(\"name\")}: enabled={i.get(\"enable\",False)}")
' 2>/dev/null
