#!/usr/bin/env python3
"""Configure Radarr and Sonarr download clients, root folders, and indexers."""
import json, urllib.request, urllib.error, sys

RADARR_KEY = "af8235e473494ba583d18f518bcaf424"
SONARR_KEY  = "c57ed32334994c549a6736f434ed6731"
PROWLARR_KEY = "7c9c75aadeb448d7b5a807c799018d69"

def api(url, data=None, method="GET"):
    req = urllib.request.Request(url)
    if data is not None:
        req.data = json.dumps(data).encode()
        req.method = method.upper() if method != "GET" else "POST"
        req.add_header("Content-Type", "application/json")
    try:
        with urllib.request.urlopen(req, timeout=10) as r:
            body = r.read().decode()
            return json.loads(body) if body else {}
    except urllib.error.HTTPError as e:
        print(f"  HTTP {e.code}: {e.read().decode()[:200]}")
        return None
    except Exception as e:
        print(f"  Error: {e}")
        return None

# ── Prowlarr: add indexers if none ──
print("=== Prowlarr Indexers ===")
idx = api(f"http://172.20.0.93:9696/api/v1/indexer?apikey={PROWLARR_KEY}")
print(f"  Existing: {len(idx)}")
if len(idx) == 0:
    for i in [
        {"name":"1337x","implementation":"Torznab","configContract":"TorznabSettings",
         "fields":[{"name":"baseUrl","value":"https://1337x.to"},{"name":"apiPath","value":"/torznab/api"},{"name":"minimumSeeders","value":1}],
         "protocol":"torrent","priority":25,"privacy":"public"},
        {"name":"The Pirate Bay","implementation":"Torznab","configContract":"TorznabSettings",
         "fields":[{"name":"baseUrl","value":"https://thepiratebay.org"},{"name":"apiPath","value":"/torznab/api"},{"name":"minimumSeeders","value":1}],
         "protocol":"torrent","priority":25,"privacy":"public"},
    ]:
        r = api(f"http://172.20.0.93:9696/api/v1/indexer?apikey={PROWLARR_KEY}", i)
        print(f"  Added {i['name']}: {'OK' if r else 'FAIL'}")
else:
    for i in idx:
        print(f"  - {i.get('name')} (enabled: {i.get('enable',False)})")

# ── Radarr ──
print("\n=== Radarr ===")

# Root folder
rf = api(f"http://172.20.0.91:7878/api/v3/rootfolder?apikey={RADARR_KEY}")
print(f"  Root folders: {len(rf)}")
if not any(r.get("path") == "/media/movies" for r in rf):
    api(f"http://172.20.0.91:7878/api/v3/rootfolder?apikey={RADARR_KEY}", {"path":"/media/movies"})
    print("  Root folder /media/movies added")
else:
    print("  Root folder /media/movies already exists")

# Download client
dc = api(f"http://172.20.0.91:7878/api/v3/downloadclient?apikey={RADARR_KEY}")
print(f"  Download clients: {len(dc)}")
if not any(c.get("implementation") == "QBittorrent" for c in dc):
    payload = {
        "name": "qBittorrent",
        "implementation": "QBittorrent",
        "configContract": "QBittorrentSettings",
        "fields": [
            {"name": "host", "value": "172.20.0.90"},
            {"name": "port", "value": 8080},
            {"name": "username", "value": "admin"},
            {"name": "password", "value": "maniako4.20"},
            {"name": "movieCategory", "value": "radarr"},
        ]
    }
    r = api(f"http://172.20.0.91:7878/api/v3/downloadclient?apikey={RADARR_KEY}", payload)
    print(f"  Added qBittorrent: {'OK' if r else 'FAIL'}")
else:
    print("  qBittorrent already configured")

# Sync indexers from Prowlarr
print("  Syncing indexers from Prowlarr...")
api(f"http://172.20.0.91:7878/api/v3/indexer/action/syncAll?apikey={RADARR_KEY}", method="POST")
print("  Done")

# ── Verify Radarr ──
print("\n  Radarr verification:")
dc = api(f"http://172.20.0.91:7878/api/v3/downloadclient?apikey={RADARR_KEY}")
print(f"    Download clients: {len(dc)}")
for c in dc:
    print(f"      {c.get('name')} ({c.get('implementation')})")
rf = api(f"http://172.20.0.91:7878/api/v3/rootfolder?apikey={RADARR_KEY}")
print(f"    Root folders: {len(rf)}")

# ── Sonarr ──
print("\n=== Sonarr ===")

# Root folder
rf = api(f"http://172.20.0.92:8989/api/v3/rootfolder?apikey={SONARR_KEY}")
print(f"  Root folders: {len(rf)}")
if not any(r.get("path") == "/media/tv" for r in rf):
    api(f"http://172.20.0.92:8989/api/v3/rootfolder?apikey={SONARR_KEY}", {"path":"/media/tv"})
    print("  Root folder /media/tv added")
else:
    print("  Root folder /media/tv already exists")

# Download client
dc = api(f"http://172.20.0.92:8989/api/v3/downloadclient?apikey={SONARR_KEY}")
print(f"  Download clients: {len(dc)}")
if not any(c.get("implementation") == "QBittorrent" for c in dc):
    payload = {
        "name": "qBittorrent",
        "implementation": "QBittorrent",
        "configContract": "QBittorrentSettings",
        "fields": [
            {"name": "host", "value": "172.20.0.90"},
            {"name": "port", "value": 8080},
            {"name": "username", "value": "admin"},
            {"name": "password", "value": "maniako4.20"},
            {"name": "tvCategory", "value": "sonarr"},
        ]
    }
    r = api(f"http://172.20.0.92:8989/api/v3/downloadclient?apikey={SONARR_KEY}", payload)
    print(f"  Added qBittorrent: {'OK' if r else 'FAIL'}")
else:
    print("  qBittorrent already configured")

# Sync indexers
print("  Syncing indexers from Prowlarr...")
api(f"http://172.20.0.92:8989/api/v3/indexer/action/syncAll?apikey={SONARR_KEY}", method="POST")
print("  Done")

# ── Verify Sonarr ──
print("\n  Sonarr verification:")
dc = api(f"http://172.20.0.92:8989/api/v3/downloadclient?apikey={SONARR_KEY}")
print(f"    Download clients: {len(dc)}")
for c in dc:
    print(f"      {c.get('name')} ({c.get('implementation')})")
rf = api(f"http://172.20.0.92:8989/api/v3/rootfolder?apikey={SONARR_KEY}")
print(f"    Root folders: {len(rf)}")

print("\n=== DONE ===")
