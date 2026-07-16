import sqlite3
conn = sqlite3.connect('/opt/homelab/volumes/nginx-proxy-manager/data/database.sqlite')
c = conn.cursor()
print('=== Tablas en DB ===')
c.execute("SELECT name FROM sqlite_master WHERE type='table'")
for t in c.fetchall():
    c2 = conn.cursor()
    c2.execute(f"PRAGMA table_info({t[0]})")
    cols = [col[1] for col in c2.fetchall()]
    print(f"  {t[0]}: {cols}")
print()
print('=== Proxy Hosts ===')
c.execute("SELECT * FROM proxy_host")
cols = [desc[0] for desc in c.description]
print(f"  Columnas: {cols}")
for row in c.fetchall():
    print(f"  {row}")
print()
print('=== SSL Certificates ===')
c.execute("SELECT * FROM certificate")
cols = [desc[0] for desc in c.description]
print(f"  Columnas: {cols}")
for row in c.fetchall():
    print(f"  {row}")
conn.close()
