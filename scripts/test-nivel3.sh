#!/usr/bin/env bash
echo "============================================"
echo "  HOMELAB - TESTS NIVEL 3"
echo "============================================"
echo ""

echo "=== 1. CONTENEDORES ==="
sudo docker ps --format "table {{.Names}}\t{{.Status}}"
echo ""

echo "=== 2. HEALTH CHECKS ==="
declare -A services=(
  ["NPM Admin"]="http://localhost:81"
  ["Homepage"]="http://localhost:3002"
  ["Grafana"]="http://localhost:3000"
  ["Uptime Kuma"]="http://localhost:3001"
  ["Prometheus"]="http://localhost:9090"
  ["Node Exporter"]="http://localhost:9100/metrics"
  ["AdGuard"]="http://localhost:8080"
  ["Portainer"]="https://localhost:9443"
)

for name in "${!services[@]}"; do
  url="${services[$name]}"
  if [[ "$url" == https* ]]; then
    code=$(curl -sk -o /dev/null -w "%{http_code}" "$url" 2>/dev/null || echo "FAIL")
  else
    code=$(curl -s -o /dev/null -w "%{http_code}" "$url" 2>/dev/null || echo "FAIL")
  fi
  printf "  %-15s -> HTTP %s\n" "$name" "$code"
done
echo ""

echo "=== 3. DNS RESOLUTION (via AdGuard) ==="
for domain in grafana.home portainer.home adguard.home uptime.home prometheus.home homelab.home; do
  result=$(nslookup "$domain" 192.168.10.100 2>/dev/null | tail -5)
  ip=$(echo "$result" | grep -oE '([0-9]{1,3}\.){3}[0-9]{1,3}')
  if [ -n "$ip" ]; then
    echo "  ✓ $domain -> $ip"
  else
    echo "  ✗ $domain -> NO RESOLUTION"
  fi
done
echo ""

echo "=== 4. NPM SSL CERTIFICATE ==="
echo "  Certificate files in /vagrant:"
ls -la /vagrant/*.pem 2>/dev/null && echo "  ✓ Certificates OK" || echo "  ✗ No certificates found"
echo ""

echo "============================================"
echo "  PRUEBAS COMPLETADAS"
echo "============================================"
