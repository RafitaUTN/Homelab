#!/usr/bin/env bash
# Diagnose request failures
set -euo pipefail

echo "=== 1. Radarr System Status ==="
RADARR_KEY="af8235e473494ba583d18f518bcaf424"
curl -s "http://172.20.0.91:7878/api/v3/system/status?apikey=$RADARR_KEY" | python3 -c "
import sys,json; d=json.load(sys.stdin)
print(f'  Version: {d.get(\"version\")}')
print(f'  OS: {d.get(\"osName\")}')
" 2>/dev/null

echo ""
echo "=== 2. Radarr Download Clients ==="
curl -s "http://172.20.0.91:7878/api/v3/downloadclient?apikey=$RADARR_KEY" | python3 -c "
import sys,json; d=json.load(sys.stdin)
if d:
    for c in d:
        print(f'  {c.get(\"name\")}: {c.get(\"fields\",[])}')
else:
    print('  No download clients configured!')
" 2>/dev/null

echo ""
echo "=== 3. Radarr Root Folders ==="
curl -s "http://172.20.0.91:7878/api/v3/rootfolder?apikey=$RADARR_KEY" | python3 -c "
import sys,json; d=json.load(sys.stdin)
for f in d:
    print(f'  Path: {f.get(\"path\")} - Free: {f.get(\"freeSpace\",0)//1073741824}GB - Accessible: {f.get(\"accessible\",False)}')
" 2>/dev/null

echo ""
echo "=== 4. Radarr Indexers ==="
curl -s "http://172.20.0.91:7878/api/v3/indexer?apikey=$RADARR_KEY" | python3 -c "
import sys,json; d=json.load(sys.stdin)
if d:
    for i in d:
        print(f'  {i.get(\"name\")}: enabled={i.get(\"enable\",False)}')
else:
    print('  No indexers configured!')
" 2>/dev/null

echo ""
echo "=== 5. qBittorrent Categories ==="
QB_COOKIE="/tmp/qb_diag"
rm -f "$QB_COOKIE"
curl -s -c "$QB_COOKIE" --data "username=admin&password=maniako4.20" "http://172.20.0.90:8080/api/v2/auth/login" > /dev/null
curl -s -b "$QB_COOKIE" "http://172.20.0.90:8080/api/v2/torrents/categories" | python3 -c "
import sys,json; d=json.load(sys.stdin)
print(f'  Categories: {list(d.keys()) if d else \"(none)\"}')
for k,v in d.items():
    print(f'    {k}: savePath={v.get(\"savePath\",\"\")}')
" 2>/dev/null

echo ""
echo "=== 6. Jellyseerr Requests (last 5) ==="
J_HOST="http://172.20.0.94:5055"
JS_COOKIE="/tmp/js_diag"
rm -f "$JS_COOKIE"
curl -s -c "$JS_COOKIE" -X POST "$J_HOST/api/v1/auth/jellyfin" \
  -H "Content-Type: application/json" \
  -d '{"username":"admin","password":"maniako4.20"}' > /dev/null
curl -s -b "$JS_COOKIE" "$J_HOST/api/v1/request?take=5" | python3 -c "
import sys,json; d=json.load(sys.stdin)
for r in d.get('results',[]):
    m = r.get('media',{})
    title = m.get('title','?')
    status = r.get('status','?')
    media_type = m.get('mediaType','?')
    print(f'  {title} ({media_type}): {status}')
" 2>/dev/null

echo ""
echo "=== 7. Jellyseerr Request Errors ==="
curl -s -b "$JS_COOKIE" "$J_HOST/api/v1/request?take=5&filter=failed" | python3 -c "
import sys,json; d=json.load(sys.stdin)
print(f'  Failed requests: {d.get(\"total\",0)}')
for r in d.get('results',[]):
    m = r.get('media',{})
    print(f'  - {m.get(\"title\",\"?\")}: {r.get(\"status\",\"?\")}')
" 2>/dev/null

echo ""
echo "=== 8. Radarr Queue ==="
curl -s "http://172.20.0.91:7878/api/v3/queue?apikey=$RADARR_KEY" | python3 -c "
import sys,json; d=json.load(sys.stdin)
records = d.get('records',[])
if records:
    for item in records:
        print(f'  {item.get(\"title\",\"?\")}: {item.get(\"status\",\"?\")}')
else:
    print('  Queue empty')
" 2>/dev/null

echo ""
echo "=== 9. Radarr History (last 5) ==="
curl -s "http://172.20.0.91:7878/api/v3/history?apikey=$RADARR_KEY&pageSize=5&sortDirection=descending" | python3 -c "
import sys,json; d=json.load(sys.stdin)
for r in d.get('records',[]):
    print(f'  {r.get(\"sourceTitle\",\"?\")}: {r.get(\"eventType\",\"?\")}')
" 2>/dev/null
