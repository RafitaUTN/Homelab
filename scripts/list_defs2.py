#!/usr/bin/env python3
"""List available Prowlarr indexer implementations (first 50)."""
import json, urllib.request, urllib.error

URL = "http://172.20.0.93:9696"
KEY = "7c9c75aadeb448d7b5a807c799018d69"

def api(url):
    req = urllib.request.Request(url)
    try:
        with urllib.request.urlopen(req, timeout=30) as r:
            return json.loads(r.read().decode())
    except Exception as e:
        print(f"Error: {e}")
        return None

schema = api(f"{URL}/api/v1/indexer/schema?apikey={KEY}")
if schema:
    torrent = [d for d in schema if d.get("protocol") == "torrent"]
    print(f"Total: {len(torrent)}")
    for d in torrent[:50]:
        impl = d.get("implementation", "?")
        name = d.get("implementationName", "?")
        print(f"  impl={impl} name={name}")
    print(f"\n... and {len(torrent)-50} more")
else:
    print("Failed to get schema")
