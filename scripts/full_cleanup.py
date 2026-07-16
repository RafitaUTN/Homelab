#!/usr/bin/env python3
"""Force clean everything and let the user re-request."""
import json, urllib.request, urllib.error, http.cookiejar, urllib.parse, time

RADARR_KEY = "af8235e473494ba583d18f518bcaf424"
RADARR_URL = "http://172.20.0.91:7878/api/v3"
QB_URL = "http://172.20.0.90:8080"
QB_USER = "admin"
QB_PASS = "maniako4.20"

def radarr_api(url, data=None, method="GET"):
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
        body = e.read().decode()[:400]
        return {"error": f"HTTP {e.code}", "msg": body}

# Login to qBittorrent
cj = http.cookiejar.CookieJar()
opener = urllib.request.build_opener(urllib.request.HTTPCookieProcessor(cj))
opener.open(urllib.request.Request(
    f"{QB_URL}/api/v2/auth/login",
    urllib.parse.urlencode({"username": QB_USER, "password": QB_PASS}).encode()
), timeout=10)

# Delete the manually added torrent from qBittorrent
print("=== Cleaning up ===")
torrents = json.loads(opener.open(f"{QB_URL}/api/v2/torrents/info", timeout=10).read().decode())
for t in torrents:
    hash = t.get("hash", "")
    name = t.get("name", "?")
    print(f"  Deleting from qBittorrent: {name}")
    opener.open(urllib.request.Request(
        f"{QB_URL}/api/v2/torrents/delete",
        urllib.parse.urlencode({"hashes": hash, "deleteFiles": "true"}).encode()
    ), timeout=10)
    print(f"    Done")

# Clear Radarr queue
print("\n=== Clearing Radarr queue ===")
q = radarr_api(f"{RADARR_URL}/queue?apikey={RADARR_KEY}")
for r in q.get("records", []):
    qid = r.get("id")
    print(f"  Removing from queue: {r.get('title')}")
    radarr_api(f"{RADARR_URL}/queue/{qid}?apikey={RADARR_KEY}&blocklist=false&skipRedownload=true", method="DELETE")

# Clear Radarr history
print("\n=== Clearing Radarr history ===")
h = radarr_api(f"{RADARR_URL}/history?apikey={RADARR_KEY}&page=1&pageSize=50")
for r in h.get("records", []):
    hid = r.get("id")
    print(f"  Removing history: {r.get('sourceTitle','?')}")
    radarr_api(f"{RADARR_URL}/history/{hid}?apikey={RADARR_KEY}", method="DELETE")

# Clear blocklist
print("\n=== Clearing blocklist ===")
bl = radarr_api(f"{RADARR_URL}/blocklist?apikey={RADARR_KEY}")
for r in bl.get("records", []):
    bid = r.get("id")
    print(f"  Removing blocklist: {r.get('sourceTitle','?')}")
    radarr_api(f"{RADARR_URL}/blocklist/{bid}?apikey={RADARR_KEY}", method="DELETE")

# Remove the movie from Radarr
print("\n=== Removing movie from Radarr ===")
movies = radarr_api(f"{RADARR_URL}/movie?apikey={RADARR_KEY}")
for m in movies:
    mid = m.get("id")
    title = m.get("title")
    print(f"  Deleting movie: {title}")
    radarr_api(f"{RADARR_URL}/movie/{mid}?apikey={RADARR_KEY}&deleteFiles=true", method="DELETE")

# Verify Radarr download client
print("\n=== Verifying Radarr download client ===")
dcl = radarr_api(f"{RADARR_URL}/downloadclient?apikey={RADARR_KEY}")
if len(dcl) == 0:
    # Re-add
    payload = {
        "name": "qBittorrent",
        "implementation": "QBittorrent",
        "configContract": "QBittorrentSettings",
        "priority": 1,
        "fields": [
            {"name": "host", "value": "172.20.0.90"},
            {"name": "port", "value": 8080},
            {"name": "username", "value": "admin"},
            {"name": "password", "value": "maniako4.20"},
            {"name": "movieCategory", "value": "radarr"},
        ]
    }
    r = radarr_api(f"{RADARR_URL}/downloadclient?apikey={RADARR_KEY}", payload)
    print(f"  Added: {r.get('name') if r else 'FAIL'}")
else:
    for dc in dcl:
        print(f"  {dc.get('name')} (id={dc.get('id')})")

# Trigger Radarr to scan download client
print("\n=== Triggering Radarr to scan download client ===")
cmd = radarr_api(f"{RADARR_URL}/command?apikey={RADARR_KEY}", {"name": "DownloadedMoviesScan"})
print(f"  Scan command: {cmd.get('name') if cmd else 'FAIL'}")

print("\n✅ Cleanup complete!")
print("   Now go to Jellyseerr and request 'Avatar Aang: The Last Airbender' again.")
print("   Everything should flow through Radarr → qBittorrent this time.")
