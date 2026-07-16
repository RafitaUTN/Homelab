#!/usr/bin/env python3
"""Add Radarr and Sonarr as apps in Prowlarr for indexer sync."""
import json, urllib.request, urllib.error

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

# Check existing apps
print("=== Prowlarr Apps ===")
url = "http://172.20.0.93:9696/api/v1/app"
apps = api(f"{url}?apikey={PROWLARR_KEY}")
if apps is None:
    apps = []
print(f"  Existing apps: {len(apps)}")
for a in apps:
    print(f"    {a.get('name')} (id={a.get('id')})")

existing_sync = [a.get("name") for a in apps]

# Add Radarr as app
if "Radarr" not in existing_sync:
    print("\n  Adding Radarr app...")
    payload = {
        "name": "Radarr",
        "implementation": "Radarr",
        "configContract": "RadarrSettings",
        "syncLevel": "fullSync",
        "fields": [
            {"name": "prowlarrUrl", "value": "http://172.20.0.93:9696"},
            {"name": "baseUrl", "value": "http://172.20.0.91:7878"},
            {"name": "apiKey", "value": "af8235e473494ba583d18f518bcaf424"},
        ]
    }
    r = api(f"{url}?apikey={PROWLARR_KEY}", payload)
    print(f"    Result: {'OK' if r else 'FAIL'}")
else:
    print("  Radarr already configured")
    
if "Sonarr" not in existing_sync:
    print("\n  Adding Sonarr app...")
    payload = {
        "name": "Sonarr",
        "implementation": "Sonarr",
        "configContract": "SonarrSettings",
        "syncLevel": "fullSync",
        "fields": [
            {"name": "prowlarrUrl", "value": "http://172.20.0.93:9696"},
            {"name": "baseUrl", "value": "http://172.20.0.92:8989"},
            {"name": "apiKey", "value": "c57ed32334994c549a6736f434ed6731"},
        ]
    }
    r = api(f"{url}?apikey={PROWLARR_KEY}", payload)
    print(f"    Result: {'OK' if r else 'FAIL'}")
else:
    print("  Sonarr already configured")

# Verify
print("\n=== Verification ===")
apps = api(f"{url}?apikey={PROWLARR_KEY}")
print(f"  Apps: {len(apps)}")
for a in apps:
    print(f"    {a.get('name')} (id={a.get('id')})")
    
# Now sync all
print("\n=== Sync All Apps ===")
for a in apps:
    print(f"  Syncing {a.get('name')}...")
    r = api(f"{url}/{a['id']}/sync?apikey={PROWLARR_KEY}", method="POST")
    print(f"    Result: {'OK' if r else 'FAIL'}")

print("\n=== DONE ===")
