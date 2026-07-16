#!/usr/bin/env bash
echo "=== NPM Proxy Host Configurations ==="
echo ""

for f in /opt/homelab/volumes/nginx-proxy-manager/data/nginx/proxy_host/*.conf; do
  id=$(basename "$f" .conf)
  domain=$(sudo grep "server_name" "$f" | head -1 | awk '{print $2}' | tr -d ';')
  scheme=$(sudo grep "forward_scheme" "$f" | head -1 | awk '{print $3}' | tr -d ';')
  server=$(sudo grep "set \$server" "$f" | head -1 | awk '{print $4}' | tr -d '"' | tr -d ';')
  port=$(sudo grep "set \$port" "$f" | head -1 | awk '{print $4}' | tr -d ';')
  
  # Check if SSL is configured
  ssl=$(sudo grep "ssl_certificate /data/custom_ssl" "$f" | head -1 | awk '{print $NF}' | tr -d ';')
  
  echo "Proxy Host #$id:"
  echo "  Domain : $domain"
  echo "  Target : $scheme://$server:$port"
  if [ -n "$ssl" ]; then
    echo "  SSL    : Custom certificate"
  else
    echo "  SSL    : None"
  fi
  echo ""
done

echo "=== Testing connectivity from NPM container to backends ==="
for target in "172.20.0.30:3000" "172.20.0.20:9443" "172.20.0.10:80" "172.20.0.40:3001" "172.20.0.60:9090" "172.20.0.71:3000" "172.20.0.71:3002" "172.20.0.80:34400" "172.20.0.81:8096"; do
  result=$(docker exec nginx-proxy-manager curl -s -o /dev/null -w "%{http_code}" --connect-timeout 3 "http://$target" 2>/dev/null || echo "FAIL")
  echo "  http://$target -> HTTP $result"
done
echo ""
echo "=== Testing HTTPS connectivity to Portainer ==="
docker exec nginx-proxy-manager curl -sk -o /dev/null -w "HTTP %{http_code}" --connect-timeout 3 "https://172.20.0.20:9443" 2>/dev/null || echo "FAIL"
echo ""
