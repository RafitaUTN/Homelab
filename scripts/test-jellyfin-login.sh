#!/usr/bin/env bash
# Test Jellyfin login
JF_HOST="http://172.20.0.81:8096"
echo "=== Jellyfin Login Test ==="
RESULT=$(curl -s "$JF_HOST/Users/AuthenticateByName" \
  -X POST \
  -H "Content-Type: application/json" \
  -d '{"Username":"admin","Pw":"maniako4.20"}')
echo "$RESULT" | python3 -c "
import sys, json
d = json.load(sys.stdin)
if 'AccessToken' in d:
    print(f'User: {d.get(\"User\",{}).get(\"Name\")}')
    print(f'Token: {d.get(\"AccessToken\")[:20]}...')
    print('✓ Login OK!')
else:
    print(f'Error: {d}')
" 2>/dev/null || echo "Raw: $RESULT"
