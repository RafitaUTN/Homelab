#!/usr/bin/env bash
# Script para configurar Proxy Hosts en Nginx Proxy Manager via API
# Configura todos los servicios del homelab con SSL

set -euo pipefail

NPM_URL="http://localhost:81/api"
EMAIL="admin@example.com"
PASSWORD="changeme"

echo "=== Configurando Proxy Hosts en NPM ==="
echo ""

# 1. Login y obtener token
echo "[1/7] Autenticando en NPM..."
LOGIN_RESP=$(curl -s -X POST "$NPM_URL/tokens" \
  -H "Content-Type: application/json" \
  -d "{\"identity\":\"$EMAIL\",\"secret\":\"$PASSWORD\"}")

TOKEN=$(echo "$LOGIN_RESP" | python3 -c "import sys,json; print(json.load(sys.stdin).get('token',''))" 2>/dev/null)

if [ -z "$TOKEN" ]; then
  echo "ERROR: No se pudo autenticar. Revisa credenciales."
  echo "Respuesta: $LOGIN_RESP"
  exit 1
fi
echo "  Token obtenido correctamente"

# 2. Obtener ID del certificado SSL (HomeLab Local)
echo "[2/7] Buscando certificado SSL..."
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
  echo "  No se encontró certificado 'HomeLab Local'. Se usará sin SSL."
  USE_SSL="false"
else
  echo "  Certificado ID: $CERT_ID"
  USE_SSL="true"
fi

# 3. Definir los proxy hosts
PROXY_HOSTS=(
  "grafana.home:http:172.20.0.30:3000"
  "portainer.home:https:172.20.0.20:9443"
  "adguard.home:http:172.20.0.10:80"
  "uptime.home:http:172.20.0.40:3001"
  "prometheus.home:http:172.20.0.60:9090"
  "homelab.home:http:172.20.0.71:3002"
)

TOTAL=${#PROXY_HOSTS[@]}
COUNT=0

for entry in "${PROXY_HOSTS[@]}"; do
  IFS=':' read -r domain scheme ip port <<< "$entry"

  # Construir JSON del proxy host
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
    echo "  ✗ Error: $ERR"
  else
    ID=$(echo "$RESP" | python3 -c "import sys,json; print(json.load(sys.stdin).get('id',''))" 2>/dev/null)
    echo "  ✓ Proxy creado (ID: $ID)"
  fi
done

echo ""
echo "=== Configuración completada ==="
echo ""
echo "Espera 5s para que NPM recargue..."
sleep 5

# 4. Verificar
echo ""
echo "=== Verificación de Proxy Hosts ==="
curl -s "$NPM_URL/nginx/proxy-hosts" \
  -H "Authorization: Bearer $TOKEN" | python3 -c "
import sys, json
hosts = json.load(sys.stdin)
print(f'{len(hosts)} proxy hosts configurados:')
for h in hosts:
    print(f'  {h[\"domain_names\"][0]} -> {h[\"forward_scheme\"]}://{h[\"forward_host\"]}:{h[\"forward_port\"]} (SSL: {h.get(\"ssl_forced\", False)})')
" 2>/dev/null
