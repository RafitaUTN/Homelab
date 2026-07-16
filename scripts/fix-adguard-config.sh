#!/usr/bin/env bash
set -euo pipefail

CONFIG="/opt/homelab/volumes/adguard/conf/AdGuardHome.yaml"

echo "=== Fixing AdGuard DNS rewrites ==="

# Backup current config
sudo cp "$CONFIG" "$CONFIG.bak"
echo "Backup created: $CONFIG.bak"

# Fix the malformed rewrites - wrap *.home in quotes for valid YAML
sudo sed -i 's/domain: \*.home/domain: "*.home"/' "$CONFIG"

# Verify
echo ""
grep -A3 "rewrites:" "$CONFIG"

echo ""
echo "=== Restarting AdGuard ==="
sudo docker restart adguard

echo "Waiting for AdGuard to start..."
for i in $(seq 1 10); do
  if curl -s -o /dev/null -w "" http://localhost:8080 2>/dev/null; then
    echo "AdGuard is ready!"
    break
  fi
  sleep 2
done

echo ""
echo "=== Testing DNS resolution ==="
for domain in homelab.home grafana.home adguard.home; do
  result=$(host "$domain" 192.168.10.100 2>/dev/null | grep -i "has address" || echo "FAIL")
  echo "  $domain -> $result"
done
