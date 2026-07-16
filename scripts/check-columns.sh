#!/usr/bin/env bash
# List table columns
sudo python3 -c "
import sqlite3
conn = sqlite3.connect('/opt/homelab/volumes/nginx-proxy-manager/data/database.sqlite')
c = conn.cursor()
# Get columns
c.execute('PRAGMA table_info(proxy_host)')
cols = c.fetchall()
print('proxy_host columns:')
for col in cols:
    print(f'  id={col[0]}: {col[1]} ({col[2]}) nullable={col[3]} default={col[4]}')
c.close()
"
