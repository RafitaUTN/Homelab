#!/usr/bin/env bash
# Check NPM proxy host for qbittorrent
set -euo pipefail

DB="/opt/homelab/volumes/nginx-proxy-manager/data/database.sqlite"

echo "=== Proxy Host 13 ==="
sqlite3 "$DB" "SELECT id, domain, forward_scheme, forward_host, forward_port, ssl_forced, caching_enabled, block_exploits FROM proxy_host WHERE id=13;"

echo ""
echo "=== Advanced config ==="
sqlite3 "$DB" "SELECT advanced_config FROM proxy_host WHERE id=13;"

echo ""
echo "=== All proxy hosts ==="
sqlite3 "$DB" "SELECT id, domain, forward_scheme, forward_host, forward_port FROM proxy_host ORDER BY id;"

echo ""
echo "=== qBittorrent Access Log ==="
sudo docker logs nginx-proxy-manager 2>&1 | grep -i "qbittorrent\|401\|unauthorized\|403" | tail -10
