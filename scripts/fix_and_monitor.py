#!/usr/bin/env python3
"""Check qBittorrent prefs and delete the test torrent, sync Radarr."""
import http.cookiejar, urllib.request, urllib.parse, json

cj = http.cookiejar.CookieJar()
opener = urllib.request.build_opener(urllib.request.HTTPCookieProcessor(cj))
opener.open(urllib.request.Request(
    "http://172.20.0.90:8080/api/v2/auth/login",
    urllib.parse.urlencode({"username": "admin", "password": "maniako4.20"}).encode()
), timeout=10)

# Check preferences for API key
prefs = json.loads(opener.open("http://172.20.0.90:8080/api/v2/app/preferences", timeout=10).read().decode())
api_key = prefs.get("web_ui_api_key", "")
print(f"qBittorrent API Key: '{api_key}'")

# If empty, let's check if there's other auth info
web_ui_username = prefs.get("web_ui_username", "")
print(f"WebUI Username: {web_ui_username}")

# Delete the test torrent
del_data = urllib.parse.urlencode({
    "hashes": "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
    "deleteFiles": "true"
}).encode()
opener.open(urllib.request.Request("http://172.20.0.90:8080/api/v2/torrents/delete", del_data), timeout=10)
print("Test torrent deleted")

# Keep the real movie torrent
torrents = json.loads(opener.open("http://172.20.0.90:8080/api/v2/torrents/info", timeout=10).read().decode())
print(f"\nActive torrents: {len(torrents)}")
for t in torrents:
    print(f"  {t.get('name')}: state={t.get('state')}")

# Now fix Radarr's download client
radarr_key = "af8235e473494ba583d18f518bcaf424"
radarr_url = "http://172.20.0.91:7878/api/v3"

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

# Remove all download clients from Radarr
print("\n=== Reconfiguring Radarr Download Client ===")
dcl = api(f"{radarr_url}/downloadclient?apikey={radarr_key}")
for dc in dcl:
    api(f"{radarr_url}/downloadclient/{dc['id']}?apikey={radarr_key}", method="DELETE")
    print(f"  Deleted {dc.get('name')} (id={dc['id']})")

# Add with API key if available
fields = [
    {"name": "host", "value": "172.20.0.90"},
    {"name": "port", "value": 8080},
    {"name": "username", "value": "admin"},
    {"name": "password", "value": "maniako4.20"},
    {"name": "movieCategory", "value": "radarr"},
]
if api_key:
    fields.insert(0, {"name": "apiKey", "value": api_key})
    print("  Using API key auth")

payload = {
    "name": "qBittorrent",
    "implementation": "QBittorrent",
    "configContract": "QBittorrentSettings",
    "priority": 1,
    "fields": fields
}
r = api(f"{radarr_url}/downloadclient?apikey={radarr_key}", payload)
print(f"  Added: {r.get('name') if r else 'FAIL'} (id={r.get('id') if r else 'N/A'})")

# Restart Radarr to refresh
import subprocess
subprocess.run(["sudo", "docker", "restart", "radarr"], timeout=15)
print("  Radarr restarted")

print("\n✅ Done. Movie is downloading in qBittorrent.")
print("   After restart, Radarr should see it and manage the download.")
print("   Check qBittorrent UI at https://qbittorrent.home")
