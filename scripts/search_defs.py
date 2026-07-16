#!/usr/bin/env python3
"""Search for specific indexer definitions in Prowlarr."""
import json, urllib.request, urllib.error
import sys

URL = "http://172.20.0.93:9696"
KEY = "7c9c75aadeb448d7b5a807c799018d69"

def api(url):
    req = urllib.request.Request(url)
    try:
        with urllib.request.urlopen(req, timeout=60) as r:
            return json.loads(r.read().decode())
    except Exception as e:
        return None

schema = api(f"{URL}/api/v1/indexer/schema?apikey={KEY}")
if not schema:
    print("Failed to get schema")
    sys.exit(1)

# Search terms
terms = ["1337", "x", "pirate", "torrentgalaxy", "limetorrent", "yts", "rarbg", "kickass", "nyaa", "ettv", "eztv"]
found = set()

for d in schema:
    if d.get("protocol") != "torrent":
        continue
    impl = d.get("implementation", "")
    name = d.get("implementationName", "")
    combined = (impl + " " + name).lower()
    for t in terms:
        if t in combined:
            key = f"{impl}:{name}"
            if key not in found:
                found.add(key)
                print(f"  impl={impl:30s} name={name}")

print(f"\nTotal found: {len(found)}")
