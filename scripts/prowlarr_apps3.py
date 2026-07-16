#!/usr/bin/env python3
"""Add Radarr/Sonarr as applications in Prowlarr."""
import json, urllib.request, urllib.error

PROWLARR_KEY = "7c9c75aadeb448d7b5a807c799018d69"
PROWLARR_URL = "http://172.20.0.93:9696"

def api(url, data=None, method="GET"):
    req = urllib.request.Request(url)
    if data is not None:
        req.data = json.dumps(data).encode()
        req.add_header("Content-Type", "application/json")
    if method.upper() != "GET":
        req.method = method.upper()
    try:
        with urllib.request.urlopen(req, timeout=10) as r:
            body = r.read().decode()
            return json.loads(body) if body.strip() else {}
    except urllib.error.HTTPError as e:
        print(f"  HTTP {e.code}: {e.read().decode()[:400]}")
        return None
    except Exception as e:
        print(f"  Error: {e}")
        return None

base = f"{PROWLARR_URL}/api/v1"

# Check existing apps
print("=== Existing Applications ===")
apps = api(f"{base}/applications?apikey={PROWLARR_KEY}")
print(f"  Count: {len(apps)}")
for a in apps:
    print(f"    {a.get('name')} (id={a.get('id')})")

# Get the application schema to see required fields
print("\n=== Application Schema ===")
schema = api(f"{base}/applications/schema?apikey={PROWLARR_KEY}")
if schema:
    for s in schema:
        print(f"  {s.get('implementation')}: {s.get('implementationName')}")
        if s.get('implementation') == 'Radarr':
            print(f"    Config Contract: {s.get('configContract')}")
            for f in s.get('fields', []):
                print(f"    Field: {f.get('name')} ({f.get('type')}) = {f.get('value')}")
else:
    print("  No schema")

# Add Radarr
print("\n=== Adding Radarr ===")
payload = {
    "name": "Radarr",
    "implementation": "Radarr",
    "configContract": "RadarrSettings",
    "syncLevel": "fullSync",
    "fields": [
        {"name": "prowlarrUrl", "value": PROWLARR_URL},
        {"name": "baseUrl", "value": "http://172.20.0.91:7878"},
        {"name": "apiKey", "value": "af8235e473494ba583d18f518bcaf424"},
    ]
}
r = api(f"{base}/applications?apikey={PROWLARR_KEY}", payload)
print(f"  {'OK' if r else 'FAIL'}")
if r:
    print(f"  Radarr app id: {r.get('id')}")

# Add Sonarr
print("\n=== Adding Sonarr ===")
payload = {
    "name": "Sonarr",
    "implementation": "Sonarr",
    "configContract": "SonarrSettings",
    "syncLevel": "fullSync",
    "fields": [
        {"name": "prowlarrUrl", "value": PROWLARR_URL},
        {"name": "baseUrl", "value": "http://172.20.0.92:8989"},
        {"name": "apiKey", "value": "c57ed32334994c549a6736f434ed6731"},
    ]
}
r = api(f"{base}/applications?apikey={PROWLARR_KEY}", payload)
print(f"  {'OK' if r else 'FAIL'}")
if r:
    print(f"  Sonarr app id: {r.get('id')}")

# Sync all apps
print("\n=== Sync All ===")
apps = api(f"{base}/applications?apikey={PROWLARR_KEY}")
for a in apps:
    print(f"  Syncing {a.get('name')}...")
    r = api(f"{base}/applications/{a['id']}/sync?apikey={PROWLARR_KEY}", method="POST")
    print(f"    {'OK' if r else 'FAIL'}")

# Verify Radarr now has indexers
print("\n=== Radarr Indexers ===")
idx = api(f"http://172.20.0.91:7878/api/v3/indexer?apikey=af8235e473494ba583d18f518bcaf424")
print(f"  Count: {len(idx)}")
for i in idx:
    print(f"    {i.get('name')} (enabled: {i.get('enable',False)})")

print("\n=== DONE ===")
