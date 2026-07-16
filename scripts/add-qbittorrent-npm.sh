#!/usr/bin/env bash
# Add qbittorrent.home to NPM
set -euo pipefail

DB="/opt/homelab/volumes/nginx-proxy-manager/data/database.sqlite"
CONF_DIR="/opt/homelab/volumes/nginx-proxy-manager/data/nginx/proxy_host"

echo "=== Current NPM proxy hosts ==="
sqlite3 "$DB" "SELECT id, domain_names, forward_scheme, forward_host, forward_port FROM proxy_host ORDER BY id"

echo ""
echo "=== Adding qbittorrent.home ==="

# Check if already exists
EXISTS=$(sqlite3 "$DB" "SELECT id FROM proxy_host WHERE domain_names LIKE '%qbittorrent.home%'")
if [ -n "$EXISTS" ]; then
  echo "Already exists with ID=$EXISTS"
else
  # Get max ID
  MAX_ID=$(sqlite3 "$DB" "SELECT COALESCE(MAX(id), 0) FROM proxy_host")
  NEW_ID=$((MAX_ID + 1))
  
  sqlite3 "$DB" "INSERT INTO proxy_host (id, domain_names, forward_scheme, forward_host, forward_port, access_list_id, certificate_id, ssl_forced, caching_enabled, block_exploits, advanced_config, meta, allow_websocket_upgrade, http2_support, forward_ssl, certificate, location)
  VALUES ($NEW_ID, '[\"qbittorrent.home\"]', 'http', '172.20.0.90', 8080, 0, 8, 1, 0, 1, '', '{\"letsencrypt_email\":\"admin@homelab.home\",\"nginx_online\":false}', 1, 0, 0, '', '')"
  echo "  Inserted ID=$NEW_ID"
fi

# Delete old nginx config if exists
rm -f "$CONF_DIR/${NEW_ID}.conf"

# Write nginx config
cat > "$CONF_DIR/${NEW_ID}.conf" << 'NGINX'
# ------------------------------------------------------------
# qbittorrent.home
# ------------------------------------------------------------

map $scheme $hsts_header {
    https   "max-age=63072000; preload";
}

server {
  set $forward_scheme http;
  set $server         "172.20.0.90";
  set $port           8080;

  listen 80;
listen [::]:80;

listen 443 ssl http2;
listen [::]:443 ssl http2;

  server_name qbittorrent.home;

  # Custom SSL
  ssl_certificate /data/custom_ssl/npm-8/fullchain.pem;
  ssl_certificate_key /data/custom_ssl/npm-8/privkey.pem;

  # Block Exploits
  include conf.d/include/block-exploits.conf;

    # Force SSL
    set $trust_forwarded_proto "F";
    include conf.d/include/force-ssl.conf;

proxy_set_header Upgrade $http_upgrade;
proxy_set_header Connection $http_connection;
proxy_http_version 1.1;

  access_log /data/logs/proxy-host-${NEW_ID}_access.log proxy;
  error_log /data/logs/proxy-host-${NEW_ID}_error.log warn;

  location / {
    proxy_set_header X-Forwarded-Scheme $scheme;
    proxy_set_header X-Forwarded-Proto  $scheme;
    proxy_set_header X-Forwarded-For    $proxy_add_x_forwarded_for;
    proxy_set_header X-Real-IP          $remote_addr;
    proxy_set_header Host               $host;
    proxy_buffering off;
    proxy_pass $forward_scheme://$server:$port;
  }
}
NGINX

echo "  Config written"

# Fix the template substitution - the ${NEW_ID} needs to be replaced
sed -i "s/\${NEW_ID}/$NEW_ID/g" "$CONF_DIR/${NEW_ID}.conf"

echo ""
echo "=== Restarting NPM ==="
docker compose -f /opt/homelab/docker-compose.yml restart nginx-proxy-manager

echo ""
echo "=== Updated proxy hosts ==="
sqlite3 "$DB" "SELECT id, domain_names, forward_scheme, forward_host, forward_port FROM proxy_host ORDER BY id"
