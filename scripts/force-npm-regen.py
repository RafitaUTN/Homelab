import sqlite3, os, glob

db_path = '/opt/homelab/volumes/nginx-proxy-manager/data/database.sqlite'
conf_dir = '/opt/homelab/volumes/nginx-proxy-manager/data/nginx/proxy_host/'

conn = sqlite3.connect(db_path)
c = conn.cursor()

# Verify the fix was applied
c.execute("SELECT id, domain_names, forward_scheme, ssl_forced FROM proxy_host WHERE id IN (9,10,11,12)")
print("Current state in DB:")
for row in c.fetchall():
    print(f"  ID={row[0]}, {row[1]}, scheme={row[2]}, ssl_forced={row[3]}")

# Delete existing nginx config files for these proxies to force regeneration
for pid in [9, 10, 11, 12]:
    conf_file = os.path.join(conf_dir, f'{pid}.conf')
    if os.path.exists(conf_file):
        os.remove(conf_file)
        print(f"Deleted {conf_file}")

# Update meta to signal nginx needs reload
c.execute("UPDATE proxy_host SET meta = '{\"nginx_online\":false}' WHERE id IN (9,10,11,12)")
conn.commit()
conn.close()

print("Configs deleted. Restart NPM to regenerate.")
