#!/usr/bin/env bash
set -euo pipefail
TOKEN=$(curl -s -X POST http://localhost:81/api/tokens \
  -H "Content-Type: application/json" \
  -d "{\"identity\":\"${NPM_EMAIL}\",\"secret\":\"${NPM_PASSWORD}\"}" \
  | python3 -c "import sys,json; print(json.load(sys.stdin).get('token',''))")

if [ -z "$TOKEN" ]; then
  echo "Error: No se pudo autenticar"
  exit 1
fi

HOST=$(curl -s http://localhost:81/api/nginx/proxy-hosts/7 -H "Authorization: Bearer $TOKEN")

UPDATED=$(echo "$HOST" | python3 -c '
import sys, json
h = json.load(sys.stdin)
h["advanced_config"] = "location = / { return 301 /web/; }"
h["meta"]["letsencrypt_agree"] = False
print(json.dumps(h))
')

RESP=$(curl -s -X PUT http://localhost:81/api/nginx/proxy-hosts/7 \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $TOKEN" \
  -d "$UPDATED")

echo "$RESP" | python3 -c 'import sys,json; r=json.load(sys.stdin); print("OK" if r.get("id") else "Error: "+str(r))'
