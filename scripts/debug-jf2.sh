#!/usr/bin/env bash
# Ultimate debug - hex dump
JF_HOST="http://172.20.0.81:8096"
echo '{"Username":"admin","Pw":"maniako4.20","App":"Jellyseerr","DeviceName":"Jellyseerr","DeviceId":"jellyseerr"}' > /tmp/jf_body.json
echo "Body bytes:"
cat /tmp/jf_body.json | wc -c
echo "Hex:"
cat /tmp/jf_body.json | xxd | head -10
echo ""
echo "Curl:"
curl -s -w "\nHTTP: %{http_code}\n" "$JF_HOST/Users/AuthenticateByName" -X POST \
  -H "Content-Type: application/json" \
  -d @/tmp/jf_body.json
