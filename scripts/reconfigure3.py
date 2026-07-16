#!/usr/bin/env python3
"""Configure Prowlarr, Radarr, Sonarr with correct field values."""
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
    if data is None and method.upper() != "GET":
        req.method = method.upper()
    try:
        with urllib.request.urlopen(req, timeout=10) as r:
            body = r.read().decode()
            return json.loads(body) if body else {}
    except urllib.error.HTTPError as e:
        print(f"  HTTP {e.code}: {e.read().decode()[:300]}")
        return None
    except Exception as e:
        print(f"  Error: {e}")
        return None

# ── Get Prowlarr app profiles ──
print("=== Prowlarr App Profiles ===")
profiles = api(f"http://172.20.0.93:9696/api/v1/appProfile?apikey={PROWLARR_KEY}")
print(f"  Profiles: {profiles}")
if profiles:
    app_profile_id = profiles[0]["id"]
    print(f"  Using appProfileId: {app_profile_id}")
else:
    app_profile_id = 1
    print("  No profiles found, using 1")

# ── Add Prowlarr indexers ──
print("\n=== Prowlarr Indexers ===")
idx = api(f"http://172.20.0.93:9696/api/v1/indexer?apikey={PROWLARR_KEY}")
print(f"  Existing: {len(idx)}")
existing_names = [i.get("name") for i in idx]

to_add = [
    {"name":"1337x","implementation":"Torznab","configContract":"TorznabSettings",
     "fields":[{"name":"baseUrl","value":"https://1337x.to"},{"name":"apiPath","value":"/torznab/api"},{"name":"minimumSeeders","value":1}],
     "protocol":"torrent","priority":25,"privacy":"public","appProfileId":app_profile_id},
    {"name":"The Pirate Bay","implementation":"Torznab","configContract":"TorznabSettings",
     "fields":[{"name":"baseUrl","value":"https://thepiratebay.org"},{"name":"apiPath","value":"/torznab/api"},{"name":"minimumSeeders","value":1}],
     "protocol":"torrent","priority":25,"privacy":"public","appProfileId":app_profile_id},
]
for i in to_add:
    if i["name"] not in existing_names:
        r = api(f"http://172.20.0.93:9696/api/v1/indexer?apikey={PROWLARR_KEY}", i)
        print(f"  Added {i['name']}: {'OK' if r else 'FAIL'}")
    else:
        print(f"  {i['name']} already exists")

# ── Radarr ──
print("\n=== Radarr ===")

# Root folder (already exists)
rf = api(f"http://172.20.0.91:7878/api/v3/rootfolder?apikey={RADARR_KEY}")
print(f"  Root folders: {len(rf)}")

# Remove old qBittorrent client if exists, then add fresh
dc = api(f"http://172.20.0.91:7878/api/v3/downloadclient?apikey={RADARR_KEY}")
for c in dc:
    api(f"http://172.20.0.91:7878/api/v3/downloadclient/{c['id']}?apikey={RADARR_KEY}", method="DELETE")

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
r = api(f"http://172.20.0.91:7878/api/v3/downloadclient?apikey={RADARR_KEY}", payload)
print(f"  Added qBittorrent: {'OK' if r else 'FAIL'}")

# Verify
dc = api(f"http://172.20.0.91:7878/api/v3/downloadclient?apikey={RADARR_KEY}")
print(f"  Download clients after add: {len(dc)}")

# ── Sonarr ──
print("\n=== Sonarr ===")

# Remove old download clients and re-add
dc = api(f"http://172.20.0.92:8989/api/v3/downloadclient?apikey={SONARR_KEY}")
for c in dc:
    api(f"http://172.20.0.92:8989/api/v3/downloadclient/{c['id']}?apikey={SONARR_KEY}", method="DELETE")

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
        {"name": "tvCategory", "value": "sonarr"},
    ]
}
r = api(f"http://172.20.0.92:8989/api/v3/downloadclient?apikey={SONARR_KEY}", payload)
print(f"  Added qBittorrent: {'OK' if r else 'FAIL'}")

dc = api(f"http://172.20.0.92:8989/api/v3/downloadclient?apikey={SONARR_KEY}")
print(f"  Download clients after add: {len(dc)}")

# ── Sync apps from Prowlarr ──
print("\n=== Sync Prowlarr to Apps ===")
apps = api(f"http://172.20.0.93:9696/api/v1/app?apikey={PROWLARR_KEY}")
print(f"  Prowlarr apps: {apps}")
for a in apps:
    print(f"    {a.get('name')} (id={a.get('id')})")
    r = api(f"http://172.20.0.93:9696/api/v1/app/{a['id']}/sync?apikey={PROWLARR_KEY}", method="POST")
    print(f"    Sync: {'OK' if r else 'FAIL'}")

# ── Final verification ──
print("\n=== FINAL VERIFICATION ===")

dc_radarr = api(f"http://172.20.0.91:7878/api/v3/downloadclient?apikey={RADARR_KEY}")
print(f"Radarr download clients: {len(dc_radarr)}")
for c in dc_radarr:
    # get host from fields
    host = next((f.get('value') for f in c.get('fields',[]) if f.get('name')=='host'), '?')
    print(f"  {c.get('name')} -> {host}")

dc_sonarr = api(f"http://172.20.0.92:8989/api/v3/downloadclient?apikey={SONARR_KEY}")
print(f"Sonarr download clients: {len(dc_sonarr)}")
for c in dc_sonarr:
    host = next((f.get('value') for f in c.get('fields',[]) if f.get('name')=='host'), '?')
    print(f"  {c.get('name')} -> {host}")

print("\n=== DONE ===")
