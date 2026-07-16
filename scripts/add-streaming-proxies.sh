#!/usr/bin/env bash
# Agrega proxy hosts para Threadfin y Jellyfin en NPM via API
# Uso: NPM_EMAIL="admin@ejemplo.com" NPM_PASSWORD="tu_password" bash add-streaming-proxies.sh
# O ingresa credenciales interactivamente

set -euo pipefail

NPM_URL="http://localhost:81/api"
EMAIL="${NPM_EMAIL:-}"
PASSWORD="${NPM_PASSWORD:-}"

if [ -z "$EMAIL" ]; then
  read -rp "Email de NPM: " EMAIL
fi
if [ -z "$PASSWORD" ]; then
  read -rsp "Password de NPM: " PASSWORD
  echo ""
fi

echo "=== Configurando Proxy Hosts para Streaming ==="
echo ""

LOGIN_RESP=$(curl -s -X POST "$NPM_URL/tokens" \
  -H "Content-Type: application/json" \
  -d "{\"identity\":\"$EMAIL\",\"secret\":\"$PASSWORD\"}")

TOKEN=$(echo "$LOGIN_RESP" | python3 -c "import sys,json; print(json.load(sys.stdin).get('token',''))" 2>/dev/null)

if [ -z "$TOKEN" ]; then
  echo "ERROR: No se pudo autenticar. Verifica credenciales."
  echo "Respuesta: $LOGIN_RESP"
  exit 1
fi
echo "[✓] Autenticado correctamente"

CERT_RESP=$(curl -s "$NPM_URL/nginx/certificates" \
  -H "Authorization: Bearer $TOKEN")

CERT_ID=$(echo "$CERT_RESP" | python3 -c "
import sys, json
certs = json.load(sys.stdin)
for c in certs:
    if 'HomeLab' in c.get('nice_name', ''):
        print(c['id'])
        break
" 2>/dev/null)

if [ -z "$CERT_ID" ]; then
  echo "[!] No se encontró certificado 'HomeLab Local'. Se usará sin SSL."
  USE_SSL="false"
else
  echo "[✓] Certificado HomeLab Local encontrado (ID: $CERT_ID)"
  USE_SSL="true"
fi

PROXY_HOSTS=(
  "threadfin.home:http:172.20.0.80:34400"
  "jellyfin.home:http:172.20.0.81:8096"
)

TOTAL=${#PROXY_HOSTS[@]}
COUNT=0

for entry in "${PROXY_HOSTS[@]}"; do
  IFS=':' read -r domain scheme ip port <<< "$entry"

  SSL_JSON=""
  if [ "$USE_SSL" = "true" ]; then
    SSL_JSON=",\"ssl_forced\":true,\"certificate_id\":$CERT_ID"
  fi

  JSON="{
    \"domain_names\":[\"$domain\"],
    \"forward_scheme\":\"$scheme\",
    \"forward_host\":\"$ip\",
    \"forward_port\":$port,
    \"access_list_id\":null,
    \"block_exploits\":true,
    \"allow_websocket_upgrade\":true,
    \"http2_support\":true,
    \"advanced_config\":\"\",
    \"meta\":{\"letsencrypt_agree\":false,\"dns_challenge\":false},
    \"hsts_enabled\":false,
    \"hsts_subdomains\":false
    $SSL_JSON
  }"

  COUNT=$((COUNT + 1))
  echo "[$COUNT/$TOTAL] Configurando $domain -> $scheme://$ip:$port"

  RESP=$(curl -s -X POST "$NPM_URL/nginx/proxy-hosts" \
    -H "Content-Type: application/json" \
    -H "Authorization: Bearer $TOKEN" \
    -d "$JSON")

  ERR=$(echo "$RESP" | python3 -c "import sys,json; print(json.load(sys.stdin).get('error',''))" 2>/dev/null)
  if [ -n "$ERR" ]; then
    echo "  [✗] Error: $ERR"
  else
    ID=$(echo "$RESP" | python3 -c "import sys,json; print(json.load(sys.stdin).get('id',''))" 2>/dev/null)
    echo "  [✓] Proxy creado (ID: $ID)"
  fi
done

echo ""
echo "Esperando 5s para recarga..."
sleep 5

echo ""
echo "=== Proxy Hosts configurados ==="
curl -s "$NPM_URL/nginx/proxy-hosts" \
  -H "Authorization: Bearer $TOKEN" | python3 -c "
import sys, json
hosts = json.load(sys.stdin)
print(f'{len(hosts)} proxy hosts total:')
for h in hosts:
    print(f'  {h[\"domain_names\"][0]} -> {h[\"forward_scheme\"]}://{h[\"forward_host\"]}:{h[\"forward_port\"]} (SSL: {h.get(\"ssl_forced\", False)})')
" 2>/dev/null

echo ""
echo "=== Hecho ==="
echo "Accede:"
echo "  https://threadfin.home (o http://192.168.10.100:34400)"
echo "  https://jellyfin.home  (o http://192.168.10.100:8096)"
