#!/usr/bin/env python3
"""Debug Radarr indexer structure."""
import json, urllib.request, urllib.error

def api(url):
    req = urllib.request.Request(url)
    try:
        with urllib.request.urlopen(req, timeout=15) as r:
            return json.loads(r.read().decode())
    except Exception as e:
        print(f"Error: {e}")
        return None

# Get full Radarr indexer detail
detail = api("http://172.20.0.91:7878/api/v3/indexer/3?apikey=af8235e473494ba583d18f518bcaf424")
if detail:
    print(json.dumps(detail, indent=2))
