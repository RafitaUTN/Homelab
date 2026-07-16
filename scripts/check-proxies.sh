#!/bin/bash
echo "=== Proxy host files ==="
ls -la /opt/homelab/volumes/nginx-proxy-manager/data/nginx/proxy_host/
echo ""
echo "=== Checking new proxy configs ==="
for f in /opt/homelab/volumes/nginx-proxy-manager/data/nginx/proxy_host/*.conf; do
  name=$(basename $f)
  echo "--- $name ---"
  head -15 "$f"
  echo ""
done
echo "=== NPM error logs ==="
tail -30 /opt/homelab/volumes/nginx-proxy-manager/data/logs/error.log 2>/dev/null || echo "No error log"
echo ""
echo "=== Current proxy hosts in DB ==="
python3 -c "
import sqlite3
conn = sqlite3.connect('/opt/homelab/volumes/nginx-proxy-manager/data/database.sqlite')
c = conn.cursor()
c.execute('SELECT id, domain_names, forward_scheme, forward_host, forward_port, enabled FROM proxy_host')
for row in c.fetchall():
    print(f'ID={row[0]}, Domain={row[1]}, Forward={row[2]}://{row[3]}:{row[4]}, Enabled={row[5]}')
conn.close()
"
