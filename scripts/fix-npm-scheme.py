import sqlite3

conn = sqlite3.connect('/opt/homelab/volumes/nginx-proxy-manager/data/database.sqlite')
c = conn.cursor()

# Fix the forward_scheme for the new proxies - they should use http, not https
new_ids = [9, 10, 11, 12]

for pid in new_ids:
    c.execute('UPDATE proxy_host SET forward_scheme = ? WHERE id = ?', ('http', pid))
    c.execute('SELECT id, domain_names, forward_scheme FROM proxy_host WHERE id = ?', (pid,))
    row = c.fetchone()
    print(f'Fixed: ID={row[0]}, Domain={row[1]}, Scheme={row[2]}')

conn.commit()

# Also verify nginx will regenerate by checking the meta
c.execute("UPDATE proxy_host SET meta = '{\"nginx_online\":false}' WHERE id IN (9,10,11,12)")
print('Reset meta to force nginx config regeneration')

conn.close()
print('Done')
