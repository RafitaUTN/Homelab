#!/usr/bin/env bash
set -euo pipefail

CONFIG="/opt/homelab/volumes/adguard/conf/AdGuardHome.yaml"

echo "Line before fix:"
sudo sed -n '160p' "$CONFIG"

# Fix: replace "domain: *.home" with "domain: \"*.home\""
# The * must be quoted in YAML, and we use sed to add the quotes
sudo python3 -c "
with open('$CONFIG', 'r') as f:
    lines = f.readlines()

for i, line in enumerate(lines):
    if 'domain: *.home' in line:
        lines[i] = line.replace('*.home', '\"*.home\"')

with open('$CONFIG', 'w') as f:
    f.writelines(lines)
"

echo "Line after fix:"
sudo sed -n '160p' "$CONFIG"

echo "Restarting AdGuard..."
sudo docker restart adguard

echo "Waiting for AdGuard..."
for i in $(seq 1 15); do
  sleep 2
  if curl -s -o /dev/null http://localhost:8080 2>/dev/null; then
    echo "AdGuard is ready!"
    break
  fi
done

echo "Testing DNS rewrites..."
for domain in homelab.home grafana.home adguard.home; do
  host "$domain" 192.168.10.100 2>/dev/null | head -2
done
