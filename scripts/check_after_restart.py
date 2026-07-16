#!/usr/bin/env python3
"""Check Radarr status after restart."""
import time, json, urllib.request

KEY = "af8235e473494ba583d18f518bcaf424"
URL = "http://172.20.0.91:7878/api/v3"

print("Waiting for Radarr to start...")
time.sleep(20)

# Check system status
try:
    status = json.loads(urllib.request.urlopen(f"{URL}/system/status?apikey={KEY}", timeout=10).read().decode())
    print(f"Radarr: v{status.get('version')} - UP")
except Exception as e:
    print(f"Radarr not ready: {e}")

# Check download client
try:
    dcl = json.loads(urllib.request.urlopen(f"{URL}/downloadclient?apikey={KEY}", timeout=10).read().decode())
    print(f"Download clients: {len(dcl)}")
    for dc in dcl:
        print(f"  ID={dc.get('id')} {dc.get('name')} ({dc.get('implementation')})")
except Exception as e:
    print(f"Can't get download clients: {e}")

# Check queue
try:
    q = json.loads(urllib.request.urlopen(f"{URL}/queue?apikey={KEY}", timeout=10).read().decode())
    print(f"Queue: {q.get('totalRecords', 0)} items")
    for r in q.get("records", []):
        print(f"  {r.get('title')}: status={r.get('status')} dlid={r.get('downloadId','none')}")
except Exception as e:
    print(f"Can't get queue: {e}")

# Check qBittorrent torrent status
import http.cookiejar, urllib.parse
cj = http.cookiejar.CookieJar()
opener = urllib.request.build_opener(urllib.request.HTTPCookieProcessor(cj))
opener.open(urllib.request.Request(
    "http://172.20.0.90:8080/api/v2/auth/login",
    urllib.parse.urlencode({"username": "admin", "password": "maniako4.20"}).encode()
), timeout=10)
torrents = json.loads(opener.open("http://172.20.0.90:8080/api/v2/torrents/info", timeout=10).read().decode())
print(f"\nqBittorrent: {len(torrents)} torrents")
for t in torrents:
    hash = t.get("hash", "")[:8]
    print(f"  {t.get('name')}: state={t.get('state')} progress={t.get('progress',0)*100:.0f}% hash={hash}")

print("\n✅ Check the qBittorrent Web UI: https://qbittorrent.home")
print("   The movie is downloading and Radarr should manage it.")
