#!/usr/bin/env python3
"""Add public indexers to Prowlarr via Cardigann definitions."""
import json, urllib.request, urllib.error

URL = "http://172.20.0.93:9696"
KEY = "7c9c75aadeb448d7b5a807c799018d69"

def api(url, data=None, method="GET"):
    req = urllib.request.Request(url)
    if data is not None:
        req.data = json.dumps(data).encode()
        req.add_header("Content-Type", "application/json")
    if method.upper() != "GET":
        req.method = method.upper()
    try:
        with urllib.request.urlopen(req, timeout=30) as r:
            body = r.read().decode()
            if not body.strip():
                return {}
            return json.loads(body) if body.strip().startswith(("{", "[")) else body
    except urllib.error.HTTPError as e:
        body = e.read().decode()[:600]
        print(f"  HTTP {e.code}")
        return None

BASE = f"{URL}/api/v1"

# ── 1. Configure FlareSolverr proxy ──
print("=== FlareSolverr Proxy ===")
proxy = api(f"{BASE}/proxy?apikey={KEY}")
if proxy:
    print(f"  Existing: {len(proxy)}")
else:
    # Try /indexerProxy
    proxy = api(f"{BASE}/indexerProxy?apikey={KEY}")
    if proxy:
        print(f"  At /indexerProxy: {len(proxy)}")

# Check FlareSolverr health
try:
    r = urllib.request.urlopen("http://172.20.0.85:8191/health", timeout=5)
    print(f"  FlareSolverr health: {r.status}")
except Exception as e:
    print(f"  FlareSolverr not reachable: {e}")

# ── 2. Delete all existing indexers first ──
print("\n=== Clearing old indexers ===")
existing = api(f"{BASE}/indexer?apikey={KEY}")
if existing:
    for idx in existing:
        api(f"{BASE}/indexer/{idx['id']}?apikey={KEY}", method="DELETE")
        print(f"  Deleted {idx.get('name')} (id={idx['id']})")

# ── 3. Add proper Cardigann indexers ──
print("\n=== Adding Cardigann Indexers ===")

def add_indexer(definition_name, display_name):
    """Add a Cardigann indexer by definition name."""
    payload = {
        "name": display_name,
        "implementation": "Cardigann",
        "configContract": "CardigannSettings",
        "definitionName": definition_name,
        "protocol": "torrent",
        "privacy": "public",
        "priority": 25,
        "enable": True,
        "appProfileId": 1,
        "fields": [
            {"name": "definitionFile", "value": definition_name},
        ]
    }
    result = api(f"{BASE}/indexer?apikey={KEY}", payload)
    if result:
        print(f"  Added {display_name} (definition: {definition_name}): id={result.get('id')}")
        return result.get("id")
    else:
        print(f"  FAILED to add {display_name}")
        return None

indexers_to_add = [
    ("1337x", "1337x"),
    ("thepiratebay", "The Pirate Bay"),
    ("limetorrents", "LimeTorrents"),
    ("yts", "YTS"),
    ("eztv", "EZTV"),
]

added_ids = []
for def_name, display in indexers_to_add:
    idx_id = add_indexer(def_name, display)
    if idx_id:
        added_ids.append(idx_id)

# ── 4. Check what got added ──
print("\n=== Current Indexers ===")
final = api(f"{BASE}/indexer?apikey={KEY}")
if final:
    for idx in final:
        print(f"  ID={idx['id']} {idx.get('name')}: enabled={idx.get('enable')}")
else:
    print("  No indexers")

print("\n=== DONE ===")
