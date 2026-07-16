#!/usr/bin/env python3
"""Add Prowlarr Torznab indexers to Radarr and Sonarr."""
import json, urllib.request, urllib.error

RADARR_KEY = "af8235e473494ba583d18f518bcaf424"
SONARR_KEY = "c57ed32334994c549a6736f434ed6731"
PROWLARR_KEY = "7c9c75aadeb448d7b5a807c799018d69"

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
            if not body.strip():
                return {}
            try:
                return json.loads(body)
            except:
                return body
    except urllib.error.HTTPError as e:
        body = e.read().decode()[:400]
        print(f"  HTTP {e.code}: {body}")
        return None

# Prowlarr indexers to replicate in Radarr/Sonarr
# Format: (name, api_path, movie_support, tv_support)
# indexer_id=3 -> TPB, id=4 -> LimeTorrents, id=5 -> YTS
prowlarr_indexers = [
    ("TPB (Prowlarr)", "/3/api", True, True),
    ("LimeTorrents (Prowlarr)", "/4/api", True, True),
    ("YTS (Prowlarr)", "/5/api", True, False),  # YTS only supports movie search
]

base_url = "http://172.20.0.93:9696"

def add_indexers(service_name, host, api_key, enable_tv):
    print(f"\n=== {service_name} ===")
    
    # Delete existing indexers
    existing = api(f"{host}/indexer?apikey={api_key}")
    if existing:
        for idx in existing:
            api(f"{host}/indexer/{idx['id']}?apikey={api_key}", method="DELETE")
            print(f"  Deleted {idx.get('name')}")
    
    # Add Prowlarr Torznab indexers
    for name, api_path, has_movie, has_tv in prowlarr_indexers:
        if not has_tv and enable_tv:
            continue
        payload = {
            "name": name,
            "implementation": "Torznab",
            "configContract": "TorznabSettings",
            "enableRss": True,
            "enableInteractiveSearch": True,
            "enableAutomaticSearch": True,
            "priority": 25,
            "fields": [
                {"name": "baseUrl", "value": base_url},
                {"name": "apiPath", "value": api_path},
                {"name": "apiKey", "value": PROWLARR_KEY},
                {"name": "minimumSeeders", "value": 1},
            ]
        }
        r = api(f"{host}/indexer?apikey={api_key}", payload)
        if r:
            print(f"  Added {name}: id={r.get('id')}")
        else:
            print(f"  FAILED: {name}")
    
    # Verify
    final = api(f"{host}/indexer?apikey={api_key}")
    if final:
        print(f"  Total indexers: {len(final)}")
        for idx in final:
            print(f"    {idx.get('name')}: enabled={idx.get('enable',False)}")

# Add to Radarr (movies)
add_indexers("Radarr", "http://172.20.0.91:7878/api/v3", RADARR_KEY, False)

# Add to Sonarr (TV) - skip YTS which doesn't support TV
add_indexers("Sonarr", "http://172.20.0.92:8989/api/v3", SONARR_KEY, True)

print("\n=== DONE ===")
