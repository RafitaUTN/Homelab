#!/usr/bin/env python3
"""Add Radarr/Sonarr as applications in Prowlarr using correct API paths."""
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

# Check Application endpoint
print("=== Try /application ===")
apps = api(f"{base}/application?apikey={PROWLARR_KEY}")
if apps is None:
    # Maybe /applications (plural)?
    print("Trying /applications...")
    apps = api(f"{base}/applications?apikey={PROWLARR_KEY}")

print(f"  Existing apps: {apps}")

# Check schema
print("\n=== Application Schema ===")
schema = api(f"{base}/application/schema?apikey={PROWLARR_KEY}")
if schema is None:
    schema = api(f"{base}/applications/schema?apikey={PROWLARR_KEY}")
if schema:
    for s in schema:
        print(f"  Implementation: {s.get('implementation')}, Name: {s.get('implementationName')}")
else:
    print("  No schema found")

# Try POST to /application with Radarr
print("\n=== Add Radarr Application ===")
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
r = api(f"{base}/application?apikey={PROWLARR_KEY}", payload)
print(f"  POST /application: {'OK' if r else 'FAIL'}")
if r:
    print(f"  Response: {r.get('name')} (id={r.get('id')})")
else:
    # Maybe POST without query param key?
    print("  Trying with body key...")

print("\n=== DONE ===")
