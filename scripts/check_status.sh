#!/usr/bin/env bash
# Make DNS permanent via netplan + check Radarr/Sonarr/Jellyseerr status
set -euo pipefail

echo "=== 1. Making DNS permanent ==="
# Check if netplan exists
if [ -d /etc/netplan ]; then
    echo "  Netplan found, creating config..."
    cat <<'EOF' | sudo tee /etc/netplan/01-dns.yaml > /dev/null
network:
  version: 2
  ethernets:
    eth1:
      nameservers:
        addresses:
          - 192.168.10.100
        search:
          - home
EOF
    sudo netplan apply 2>/dev/null || echo "  Note: netplan apply may fail, but config file is written"
fi

# Also set resolv.conf directly (will be overwritten by netplan but good for immediate use)
echo 'nameserver 192.168.10.100' | sudo tee /etc/resolv.conf > /dev/null
echo 'search home' | sudo tee -a /etc/resolv.conf > /dev/null
echo "  DNS set to 192.168.10.100"

echo ""
echo "=== 2. DNS Test ==="
nslookup radarr.home 2>&1 | grep -E "Name|Address"
nslookup qbittorrent.home 2>&1 | grep -E "Name|Address"

echo ""
echo "=== 3. Radarr Logs (last 20 lines) ==="
sudo docker logs radarr 2>&1 | grep -E "error|warn|search|grab|history|import|info" | tail -20

echo ""
echo "=== 4. Sonarr Logs (last 20 lines) ==="
sudo docker logs sonarr 2>&1 | grep -E "error|warn|search|grab|history|import|info" | tail -20

echo ""
echo "=== 5. Jellyseerr Logs (last 10 lines) ==="
sudo docker logs jellyseerr 2>&1 | tail -10

echo ""
echo "=== 6. qBittorrent Torrents ==="
curl -s -c /tmp/qb_test --data "username=admin&password=maniako4.20" "http://172.20.0.90:8080/api/v2/auth/login" > /dev/null
curl -s -b /tmp/qb_test "http://172.20.0.90:8080/api/v2/torrents/info" | python3 -c '
import sys,json
d = json.load(sys.stdin)
print(f"  Active torrents: {len(d)}")
for t in d:
    print(f"    {t.get(\"name\",\"?\")}: {t.get(\"state\",\"?\")} ({t.get(\"progress\",0)*100:.0f}%)")
' 2>/dev/null

echo ""
echo "=== 7. Media Directories ==="
ls -la /media/ 2>/dev/null || echo "  /media/ not found"
ls -la /opt/homelab/volumes/downloads/torrents/ 2>/dev/null || echo "  downloads not found"

echo ""
echo "=== DONE ==="
