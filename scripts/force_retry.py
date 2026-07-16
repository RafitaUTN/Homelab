#!/usr/bin/env python3
"""Force-reset the download and test client."""
import json, urllib.request, urllib.error

KEY = "af8235e473494ba583d18f518bcaf424"
URL = "http://172.20.0.91:7878/api/v3"

def api(url, data=None, method="GET"):
    req = urllib.request.Request(url)
    if data is not None:
        req.data = json.dumps(data).encode()
        req.add_header("Content-Type", "application/json")
    if method.upper() != "GET":
        req.method = method.upper()
    try:
        with urllib.request.urlopen(req, timeout=15) as r:
            body = r.read().decode()
            return json.loads(body) if body.strip() else {}
    except urllib.error.HTTPError as e:
        body = e.read().decode()[:600]
        print(f"  HTTP {e.code}: {body}")
        return None

# 1. Test the download client
print("=== Test Download Client ===")
test = api(f"{URL}/downloadclient/test/2?apikey={KEY}")
print(f"  Test result: {test}")

# 2. Remove queue items and blocklist them to prevent re-grab of same release
print("\n=== Clear Queue ===")
q = api(f"{URL}/queue?apikey={KEY}")
for r in q.get("records", []):
    qid = r.get("id")
    mid = r.get("movieId")
    download_id = r.get("downloadId", "")
    print(f"  Removing: {r.get('title')} (queue_id={qid})")
    # Remove with blocklist=true to prevent re-grabbing same release
    api(f"{URL}/queue/{qid}?apikey={KEY}&blocklist=true&skipRedownload=true", method="DELETE")

# 3. Also remove from history (the grab attempts)
print("\n=== Clear History ===")
h = api(f"{URL}/history?apikey={KEY}")
for r in h.get("records", []):
    hid = r.get("id")
    ev = r.get("eventType")
    print(f"  Removing history: {r.get('sourceTitle','?')} (event={ev})")
    api(f"{URL}/history/{hid}?apikey={KEY}", method="DELETE")

# 4. Trigger new search
print("\n=== Trigger Search ===")
cmd = api(f"{URL}/command?apikey={KEY}", {
    "name": "MoviesSearch",
    "movieIds": [1]
})
print(f"  Search command: {cmd.get('name') if cmd else 'FAIL'} (id={cmd.get('id') if cmd else 'N/A'})")

# Wait and check
import time
print("\nWaiting 15 seconds...")
time.sleep(15)

# Check queue
q2 = api(f"{URL}/queue?apikey={KEY}")
print(f"\nQueue: {q2.get('totalRecords', 0)} records")
for r in q2.get("records", []):
    print(f"  {r.get('title')}: {r.get('status')} dlid={r.get('downloadId','none')}")

# Check qBittorrent
import http.cookiejar, urllib.parse
cj = http.cookiejar.CookieJar()
opener = urllib.request.build_opener(urllib.request.HTTPCookieProcessor(cj))
opener.open(
    urllib.request.Request("http://172.20.0.90:8080/api/v2/auth/login",
    urllib.parse.urlencode({"username": "admin", "password": "maniako4.20"}).encode()),
    timeout=10
)
torrents = json.loads(opener.open("http://172.20.0.90:8080/api/v2/torrents/info", timeout=10).read().decode())
print(f"\nqBittorrent: {len(torrents)} torrents")
for t in torrents:
    print(f"  {t.get('name')}: state={t.get('state')}")

print("\n=== DONE ===")
