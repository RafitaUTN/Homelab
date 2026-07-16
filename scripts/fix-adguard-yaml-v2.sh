#!/usr/bin/env bash
set -euo pipefail

CONFIG="/opt/homelab/volumes/adguard/conf/AdGuardHome.yaml"

echo "Before fix:"
sudo grep -A5 "rewrites:" "$CONFIG"

# Fix using python3 to avoid shell quoting issues
sudo python3 << 'PYEOF'
import re

with open('/opt/homelab/volumes/adguard/conf/AdGuardHome.yaml', 'r') as f:
    content = f.read()

# Fix 1: Add quotes around *.home in domain field
content = content.replace("domain: *.home", 'domain: "*.home"')

# Fix 2: Enable the rewrite
content = content.replace(
    '    - domain: "*.home"\n      answer: 192.168.10.100\n      enabled: false',
    '    - domain: "*.home"\n      answer: 192.168.10.100\n      enabled: true'
)

with open('/opt/homelab/volumes/adguard/conf/AdGuardHome.yaml', 'w') as f:
    f.write(content)

print("Done")
PYEOF

echo ""
echo "After fix:"
sudo grep -A5 "rewrites:" "$CONFIG"

echo ""
echo "Restarting AdGuard..."
sudo docker restart adguard

echo "Waiting for AdGuard..."
for i in $(seq 1 15); do
  if curl -s -o /dev/null http://localhost:8080 2>/dev/null; then
    echo "AdGuard is ready!"
    break
  fi
  sleep 2
done

echo ""
echo "Testing DNS resolution..."
for domain in homelab.home grafana.home adguard.home; do
  host "$domain" 192.168.10.100 2>&1 | grep -E "has address|NXDOMAIN"
done
