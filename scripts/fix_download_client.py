#!/usr/bin/env python3
"""Debug and fix Radarr qBittorrent connection."""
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
        body = e.read().decode()[:500]
        print(f"  HTTP {e.code}: {body}")
        return None

# Get full download client detail
print("=== Download Client Detail ===")
dc = api(f"{URL}/downloadclient/1?apikey={KEY}")
if dc:
    print(f"Name: {dc.get('name')}")
    print(f"Implementation: {dc.get('implementation')}")
    for f in dc.get("fields", []):
        name = f.get("name")
        val = f.get("value")
        if name == "password":
            val = "****"
        if name in ["host", "port", "username", "password", "movieCategory"]:
            print(f"  {name}: {val}")

# Delete and recreate download client
print("\n=== Recreating Download Client ===")
api(f"{URL}/downloadclient/1?apikey={KEY}", method="DELETE")
print("Deleted old")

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
r = api(f"{URL}/downloadclient?apikey={KEY}", payload)
print(f"Added new: {'OK' if r else 'FAIL'}")
if r:
    print(f"  ID: {r.get('id')}")

# Test the connection
print("\n=== Testing Connection ===")
payload = fields = [
    {"name": "host", "value": "172.20.0.90"},
    {"name": "port", "value": 8080},
    {"name": "username", "value": "admin"},
    {"name": "password", "value": "maniako4.20"},
    {"name": "movieCategory", "value": "radarr"},
]
# Use the actual download client
test = api(f"{URL}/downloadclient/test?apikey={KEY}", {
    "name": "qBittorrent",
    "implementation": "QBittorrent",
    "configContract": "QBittorrentSettings",
    "priority": 1,
    "fields": payload,
})
print(f"Test result: {test}")

# Now retry the download
print("\n=== Retrying Download ===")
# First clear queue
q = api(f"{URL}/queue?apikey={KEY}")
for r in q.get("records", []):
    movie_id = r.get("movieId")
    qid = r.get("id")
    print(f"  Removing queue item {qid} (movie {movie_id})...")
    api(f"{URL}/queue/{qid}?apikey={KEY}&blocklist=false&skipRedownload=true", method="DELETE")

# Re-search
print("  Triggering search...")
cmd = api(f"{URL}/command?apikey={KEY}", {
    "name": "MoviesSearch",
    "movieIds": [1]
})
if cmd:
    print(f"  Search command: {cmd.get('name')} (id={cmd.get('id')})")
else:
    print("  Search command failed")

print("\n=== DONE ===")
