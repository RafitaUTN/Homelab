#!/usr/bin/env python3
import sqlite3, os, subprocess, json
from datetime import datetime, timezone

DB = "/opt/homelab/volumes/nginx-proxy-manager/data/database.sqlite"
CONF_DIR = "/opt/homelab/volumes/nginx-proxy-manager/data/nginx/proxy_host"

conn = sqlite3.connect(DB)
c = conn.cursor()

# Check if exists
c.execute("SELECT id FROM proxy_host WHERE domain_names LIKE '%qbittorrent.home%'")
row = c.fetchone()
if row:
    pid = row[0]
    print(f"Already exists with ID={pid}")
else:
    # Get columns from an existing record
    c.execute("SELECT * FROM proxy_host WHERE id=1")
    existing = c.fetchone()
    cols = [d[0] for d in c.description]
    
    # Build insert from existing values (changing domain, host, port)
    now = datetime.now(timezone.utc).isoformat()
    
    vals = {}
    for i, col in enumerate(cols):
        vals[col] = existing[i]
    
    # Override specific values
    vals['id'] = None  # autoincrement
    vals['created_on'] = now
    vals['modified_on'] = now
    vals['domain_names'] = json.dumps(["qbittorrent.home"])
    vals['forward_host'] = '172.20.0.90'
    vals['forward_port'] = 8080
    vals['forward_scheme'] = 'http'
    vals['certificate_id'] = 8
    vals['ssl_forced'] = 1
    vals['meta'] = json.dumps({"nginx_online": False, "letsencrypt_email": ""})
    vals['locations'] = '[]'
    
    # Build INSERT
    col_names = ', '.join(cols)
    placeholders = ', '.join(['?' for _ in cols])
    values = [vals[c] for c in cols]
    
    c.execute(f"INSERT INTO proxy_host ({col_names}) VALUES ({placeholders})", values)
    conn.commit()
    pid = c.lastrowid
    print(f"Inserted ID={pid} (cloned from ID=1)")

# Write nginx config
conf_path = os.path.join(CONF_DIR, f"{pid}.conf")

conf = f"""# ------------------------------------------------------------
# qbittorrent.home
# ------------------------------------------------------------

map $scheme $hsts_header {{
    https   "max-age=63072000; preload";
}}

server {{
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
    include conf.d/include/force-ssl.conf;

proxy_set_header Upgrade $http_upgrade;
proxy_set_header Connection $http_connection;
proxy_http_version 1.1;

  access_log /data/logs/proxy-host-{pid}_access.log proxy;
  error_log /data/logs/proxy-host-{pid}_error.log warn;

  location / {{
    proxy_set_header X-Forwarded-Scheme $scheme;
    proxy_set_header X-Forwarded-Proto  $scheme;
    proxy_set_header X-Forwarded-For    $proxy_add_x_forwarded_for;
    proxy_set_header X-Real-IP          $remote_addr;
    proxy_set_header Host               $host;
    proxy_buffering off;
    proxy_pass $forward_scheme://$server:$port;
  }}
}}
"""

with open(conf_path, 'w') as f:
    f.write(conf)
print(f"Config written: {conf_path}")

# Reload nginx
result = subprocess.run(["docker", "exec", "nginx-proxy-manager", "nginx", "-s", "reload"], 
               capture_output=True, text=True)
if result.returncode == 0:
    print("Nginx reloaded successfully")
else:
    print(f"Nginx reload: {result.stderr}")

# Verify
c.execute("SELECT id, domain_names, forward_host, forward_port FROM proxy_host ORDER BY id")
print("\nCurrent proxy hosts:")
for r in c.fetchall():
    print(f"  ID={r[0]}: {r[1]} -> {r[2]}:{r[3]}")

conn.close()
print("\nDone!")
