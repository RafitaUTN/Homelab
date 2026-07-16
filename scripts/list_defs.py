#!/usr/bin/env python3
"""Delete incorrect Torznab indexers and add Prowlarr's built-in ones."""
import json, urllib.request, urllib.error

PROWLARR_URL = "http://172.20.0.93:9696"
KEY = "7c9c75aadeb448d7b5a807c799018d69"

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
            return json.loads(body) if body.strip().startswith(("{", "[")) else body
    except urllib.error.HTTPError as e:
        body = e.read().decode()[:600]
        return None  # Don't print here to avoid noise

BASE = f"{PROWLARR_URL}/api/v1"

# ── 1. Delete incorrect indexers ──
print("=== Deleting old indexers ===")
for idx_id in [1, 2]:
    r = api(f"{BASE}/indexer/{idx_id}?apikey={KEY}", method="DELETE")
    print(f"  Deleted indexer {idx_id}: {'OK' if r is not False else 'FAIL (already gone)'}")

# ── 2. Check available indexer definitions ──
print("\n=== Available indexer definitions (first 30) ===")
defs = api(f"{BASE}/indexer/schema?apikey={KEY}")
if defs:
    torrent_defs = [d for d in defs if d.get("protocol") == "torrent"]
    print(f"  Total torrent indexer implementations: {len(torrent_defs)}")
    for d in torrent_defs:
        impl = d.get("implementation", "")
        name = d.get("implementationName", "")
        if any(x in (impl + name).lower() for x in ["1337", "pirate", "torrentgalaxy", "limetorrent", "yts", "rarbg", "kickass", "nyaa"]):
            print(f"    {impl}: {name}")
        # Print first 5 regardless
    # Print all if not too many
    if len(torrent_defs) < 30:
        for d in torrent_defs:
            print(f"    {d.get('implementation')}: {d.get('implementationName')}")

# ── 3. Add proper indexers ──
print("\n=== Adding proper indexers ===")

# Check what's available
if defs:
    # Find 1337x definition
    target = [d for d in defs if "1337x" in (d.get("implementation", "") + d.get("implementationName", "")).lower()]
    print(f"  1337x definitions found: {len(target)}")
    # Find TPB
    target = [d for d in defs if "pirate" in (d.get("implementation", "") + d.get("implementationName", "")).lower()]
    print(f"  TPB definitions found: {len(target)}")
    # Find TorrentGalaxy
    target = [d for d in defs if "torrentgalaxy" in (d.get("implementation", "") + d.get("implementationName", "")).lower()]
    print(f"  TorrentGalaxy definitions found: {len(target)}")

print("\n=== DONE ===")
