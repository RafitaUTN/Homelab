#!/usr/bin/env bash
# Debug Jellyfin login
JF_HOST="http://172.20.0.81:8096"

echo "=== Debug Jellyfin Login ==="
BODY='{"Username":"admin","Pw":"maniako4.20","App":"Jellyseerr","DeviceName":"Jellyseerr","DeviceId":"jellyseerr"}'
echo "Body length: ${#BODY}"
echo "Body: $BODY"

echo ""
echo "Response:"
curl -s -w "\nHTTP_CODE: %{http_code}\n" "$JF_HOST/Users/AuthenticateByName" -X POST \
  -H "Content-Type: application/json" \
  --data-raw "$BODY"
