#!/usr/bin/env python3
"""Clean up Radarr indexers and retry download."""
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
        body = e.read().decode()[:400]
        print(f"  HTTP {e.code}: {body}")
        return None

# Check current indexers
print("=== Current Radarr Indexers ===")
idx = api(f"{URL}/indexer?apikey={KEY}")
msg = f"Count: {len(idx)}"
for i in idx:
    api_path = None
    for f in i.get("fields", []):
        if f.get("name") == "apiPath":
            api_path = f.get("value")
    msg += f"\n  ID={i.get('id')} Name={i.get('name')} apiPath={api_path}"
print(msg)

# Delete any indexers with wrong apiPath
for i in idx:
    for f in i.get("fields", []):
        if f.get("name") == "apiPath" and f.get("value") == "/api/v1":
            print(f"\nDeleting broken indexer {i.get('name')} (id={i.get('id')})...")
            api(f"{URL}/indexer/{i['id']}?apikey={KEY}", method="DELETE")
            print("  Deleted")

# Now retry the download
print("\n=== Queue ===")
q = api(f"{URL}/queue?apikey={KEY}")
for r in q.get("records", []):
    movie_id = r.get("movieId")
    title = r.get("title")
    status = r.get("status")
    qid = r.get("id")
    print(f"  Movie: {title} (id={movie_id}) status={status} queue_id={qid}")
    
    # Delete from queue
    api(f"{URL}/queue/{qid}?apikey={KEY}&blocklist=false&skipRedownload=true", method="DELETE")
    print(f"  Removed from queue")
    
    # Trigger search
    cmd = api(f"{URL}/command?apikey={KEY}", {
        "name": "MoviesSearch",
        "movieIds": [movie_id]
    })
    print(f"  Search triggered: {cmd.get('name') if cmd else 'FAIL'}")
    
    # Also trigger download client check
    api(f"{URL}/command?apikey={KEY}", {
        "name": "DownloadMapping"
    })
    
    print(f"  Download client mapped")

# Wait and check
import time
print("\nWaiting 15 seconds for search to complete...")
time.sleep(15)

# Check queue again
print("\n=== Queue After Retry ===")
q = api(f"{URL}/queue?apikey={KEY}")
print(f"Total records: {q.get('totalRecords', 0)}")
for r in q.get("records", []):
    print(f"  {r.get('title')}: status={r.get('status')} downloadId={r.get('downloadId','none')}")

# Check qBittorrent for the movie
print("\n=== qBittorrent Torrents ===")
import urllib.parse, http.cookiejar

cj = http.cookiejar.CookieJar()
opener = urllib.request.build_opener(urllib.request.HTTPCookieProcessor(cj))
login = urllib.request.Request(
    "http://172.20.0.90:8080/api/v2/auth/login",
    urllib.parse.urlencode({"username": "admin", "password": "maniako4.20"}).encode()
)
opener.open(login, timeout=10)
torrents = json.loads(opener.open("http://172.20.0.90:8080/api/v2/torrents/info", timeout=10).read().decode())
print(f"  Torrents: {len(torrents)}")
for t in torrents:
    print(f"    {t.get('name')}: state={t.get('state')} progress={t.get('progress',0)*100:.0f}%")

print("\n=== DONE ===")
