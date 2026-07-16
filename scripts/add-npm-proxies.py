import sqlite3
from datetime import datetime

conn = sqlite3.connect('/opt/homelab/volumes/nginx-proxy-manager/data/database.sqlite')
c = conn.cursor()

now = datetime.utcnow().strftime('%Y-%m-%d %H:%M:%S')
owner = 1  # admin user
cert_id = 8  # HomeLab Local SSL cert

proxies = [
    ('["radarr.home"]', '172.20.0.91', 7878, 'http', 1),
    ('["sonarr.home"]', '172.20.0.92', 8989, 'http', 1),
    ('["prowlarr.home"]', '172.20.0.93', 9696, 'http', 1),
    ('["jellyseerr.home"]', '172.20.0.94', 5055, 'http', 1),
]

for domain, host, port, scheme, ssl in proxies:
    c.execute('''
        INSERT INTO proxy_host 
        (created_on, modified_on, owner_user_id, is_deleted, domain_names,
         forward_host, forward_port, access_list_id, certificate_id, ssl_forced,
         caching_enabled, block_exploits, advanced_config, meta,
         allow_websocket_upgrade, http2_support, forward_scheme, enabled, locations,
         hsts_enabled, hsts_subdomains, trust_forwarded_proto)
        VALUES (?, ?, ?, 0, ?, ?, ?, 0, ?, ?, 0, 1, '', '{"nginx_online":true}', 1, 0, ?, 1, '[]', 0, 0, 0)
    ''', (now, now, owner, domain, host, port, cert_id, ssl, scheme))
    print(f"Added: {domain} -> {host}:{port} ({scheme})")

conn.commit()
conn.close()
print("Done!")
