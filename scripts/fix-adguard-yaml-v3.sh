#!/usr/bin/env bash
set -euo pipefail

CONFIG="/opt/homelab/volumes/adguard/conf/AdGuardHome.yaml"

echo "Before fix:"
sudo grep -A5 "rewrites:" "$CONFIG"

# Use python3 to fix only the enabled flag for the rewrite
sudo python3 << 'PYEOF'
with open('/opt/homelab/volumes/adguard/conf/AdGuardHome.yaml', 'r') as f:
    lines = f.readlines()

for i, line in enumerate(lines):
    # Find the rewrite for *.home and enable it
    if 'answer: 192.168.10.100' in line:
        if i + 1 < len(lines) and 'enabled: false' in lines[i + 1]:
            lines[i + 1] = lines[i + 1].replace('enabled: false', 'enabled: true')

with open('/opt/homelab/volumes/adguard/conf/AdGuardHome.yaml', 'w') as f:
    f.writelines(lines)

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
