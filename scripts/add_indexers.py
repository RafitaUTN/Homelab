#!/usr/bin/env python3
"""Add indexers directly to Radarr and Sonarr."""
import json, urllib.request, urllib.error

RADARR_KEY = "af8235e473494ba583d18f518bcaf424"
SONARR_KEY  = "c57ed32334994c549a6736f434ed6731"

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

# Check existing indexers in all services
print("=== Current State ===")
for label, host, key in [
    ("Prowlarr", "http://172.20.0.93:9696/api/v1", "7c9c75aadeb448d7b5a807c799018d69"),
    ("Radarr", "http://172.20.0.91:7878/api/v3", RADARR_KEY),
    ("Sonarr", "http://172.20.0.92:8989/api/v3", SONARR_KEY),
]:
    idx = api(f"{host}/indexer?apikey={key}")
    print(f"  {label} indexers: {len(idx) if idx else '?'}")

# Radarr: Add Torznab indexers (via Prowlarr's Torznab proxy)
# Prowlarr exposes a Torznab endpoint for each indexer
print("\n=== Add indexers to Radarr ===")
idx = api(f"http://172.20.0.91:7878/api/v3/indexer?apikey={RADARR_KEY}")
if len(idx) == 0:
    # Add Prowlarr as a Torznab indexer
    payload = {
        "name": "Prowlarr",
        "implementation": "Torznab",
        "configContract": "TorznabSettings",
        "enableRss": True,
        "enableInteractiveSearch": True,
        "enableAutomaticSearch": True,
        "priority": 25,
        "fields": [
            {"name": "baseUrl", "value": "http://172.20.0.93:9696"},
            {"name": "apiPath", "value": "/api/v1"},
            {"name": "apiKey", "value": "7c9c75aadeb448d7b5a807c799018d69"},
            {"name": "minimumSeeders", "value": 1},
        ]
    }
    r = api(f"http://172.20.0.91:7878/api/v3/indexer?apikey={RADARR_KEY}", payload)
    print(f"  {'OK' if r else 'FAIL'}: Prowlarr Torznab added to Radarr")
else:
    print(f"  Already have {len(idx)} indexers")

# Sonarr: Add Torznab indexers  
print("\n=== Add indexers to Sonarr ===")
idx = api(f"http://172.20.0.92:8989/api/v3/indexer?apikey={SONARR_KEY}")
if len(idx) == 0:
    payload = {
        "name": "Prowlarr",
        "implementation": "Torznab",
        "configContract": "TorznabSettings",
        "enableRss": True,
        "enableInteractiveSearch": True,
        "enableAutomaticSearch": True,
        "priority": 25,
        "fields": [
            {"name": "baseUrl", "value": "http://172.20.0.93:9696"},
            {"name": "apiPath", "value": "/api/v1"},
            {"name": "apiKey", "value": "7c9c75aadeb448d7b5a807c799018d69"},
            {"name": "minimumSeeders", "value": 1},
        ]
    }
    r = api(f"http://172.20.0.92:8989/api/v3/indexer?apikey={SONARR_KEY}", payload)
    print(f"  {'OK' if r else 'FAIL'}: Prowlarr Torznab added to Sonarr")
else:
    print(f"  Already have {len(idx)} indexers")

print("\n=== Final Verification ===")
for label, host, key in [
    ("Prowlarr", "http://172.20.0.93:9696/api/v1", "7c9c75aadeb448d7b5a807c799018d69"),
    ("Radarr", "http://172.20.0.91:7878/api/v3", RADARR_KEY),
    ("Sonarr", "http://172.20.0.92:8989/api/v3", SONARR_KEY),
]:
    idx = api(f"{host}/indexer?apikey={key}")
    if idx:
        print(f"  {label} indexers: {len(idx)}")
        for i in idx:
            print(f"    - {i.get('name')} (enabled: {i.get('enable',False)})")

# Also show download clients
print("\n=== Download Clients ===")
for label, host, key in [
    ("Radarr", "http://172.20.0.91:7878/api/v3", RADARR_KEY),
    ("Sonarr", "http://172.20.0.92:8989/api/v3", SONARR_KEY),
]:
    dc = api(f"{host}/downloadclient?apikey={key}")
    if dc:
        print(f"  {label}: {len(dc)} client(s)")
        for c in dc:
            print(f"    {c.get('name')} ({c.get('implementation')})")

print("\n=== DONE ===")
