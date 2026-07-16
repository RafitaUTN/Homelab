#!/usr/bin/env bash
# Test Jellyfin login with all required fields
JF_HOST="http://172.20.0.81:8096"

echo "=== Jellyfin Login Test (with App field) ==="
RESULT=$(curl -s "$JF_HOST/Users/AuthenticateByName" -X POST \
  -H "Content-Type: application/json" \
  -d '{"Username":"admin","Pw":"maniako4.20","App":"Jellyseerr","DeviceName":"Jellyseerr","DeviceId":"jellyseerr"}')
echo "$RESULT" | python3 -c "
import sys, json
d = json.load(sys.stdin)
if 'AccessToken' in d:
    print('✓ Login OK!')
    print(f'  User: {d[\"User\"][\"Name\"]}')
    print(f'  Token: {d[\"AccessToken\"][:30]}...')
    print(f'  UserID: {d[\"User\"][\"Id\"]}')
else:
    print(f'Error: {d}')
" 2>/dev/null || echo "Raw: $RESULT"
