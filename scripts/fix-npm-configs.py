import sqlite3, os

conf_dir = '/opt/homelab/volumes/nginx-proxy-manager/data/nginx/proxy_host/'

# Template based on working grafana config
TEMPLATE = """# ------------------------------------------------------------
# {domain}
# ------------------------------------------------------------

map $scheme $hsts_header {{
    https   "max-age=63072000; preload";
}}

server {{
  set $forward_scheme {scheme};
  set $server         "{host}";
  set $port           {port};

  listen 80;
listen [::]:80;

listen 443 ssl http2;
listen [::]:443 ssl http2;

  server_name {domain};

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

  access_log /data/logs/proxy-host-{id}_access.log proxy;
  error_log /data/logs/proxy-host-{id}_error.log warn;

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

proxies = [
    (9, 'radarr.home', 7878),
    (10, 'sonarr.home', 8989),
    (11, 'prowlarr.home', 9696),
    (12, 'jellyseerr.home', 5055),
]

hosts = {
    'radarr.home': '172.20.0.91',
    'sonarr.home': '172.20.0.92',
    'prowlarr.home': '172.20.0.93',
    'jellyseerr.home': '172.20.0.94',
}

for pid, domain, port in proxies:
    conf = TEMPLATE.format(id=pid, domain=domain, host=hosts[domain], port=port, scheme='http')
    fpath = os.path.join(conf_dir, f'{pid}.conf')
    with open(fpath, 'w') as f:
        f.write(conf)
    print(f'Written: {fpath}')

print('Configs written. Now reload nginx.')
