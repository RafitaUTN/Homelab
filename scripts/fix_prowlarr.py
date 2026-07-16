#!/usr/bin/env python3
"""Enable Prowlarr indexers with FlareSolverr and sync to apps."""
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
        with urllib.request.urlopen(req, timeout=10) as r:
            body = r.read().decode()
            if not body.strip():
                return {}
            return json.loads(body) if body.strip().startswith(("{", "[")) else body
    except urllib.error.HTTPError as e:
        body = e.read().decode()[:400]
        print(f"  HTTP {e.code}: {body}")
        return None

# ── Check FlareSolverr proxy ──
print("=== FlareSolverr Proxy ===")
proxy = api(f"{URL}/api/v1/proxy?apikey={KEY}")
print(f"  Existing proxies: {len(proxy) if isinstance(proxy, list) else proxy}")

if isinstance(proxy, list) and len(proxy) == 0:
    print("  Creating FlareSolverr proxy...")
    payload = {
        "name": "FlareSolverr",
        "implementation": "FlareSolverr",
        "configContract": "FlareSolverrSettings",
        "fields": [
            {"name": "host", "value": "http://172.20.0.85:8191"},
        ]
    }
    r = api(f"{URL}/api/v1/proxy?apikey={KEY}", payload)
    print(f"  {'OK' if r else 'FAIL'}")
    if r:
        print(f"  FlareSolverr proxy id: {r.get('id')}")
else:
    print(f"  FlareSolverr already configured: {proxy[0].get('id') if proxy else '?'}")

# ── Enable indexers with FlareSolverr proxy ──
print("\n=== Enable Indexers ===")
indexers = api(f"{URL}/api/v1/indexer?apikey={KEY}")
for idx in indexers:
    idx_id = idx.get("id")
    if not idx.get("enable"):
        # Get full indexer detail first
        detail = api(f"{URL}/api/v1/indexer/{idx_id}?apikey={KEY}")
        if detail:
            # Add FlareSolverr proxy and enable
            detail["enable"] = True
            detail["fields"].append({"name": "proxyEnabled", "value": True})
            detail["fields"].append({"name": "proxyId", "value": 1})
            # Update
            r = api(f"{URL}/api/v1/indexer/{idx_id}?apikey={KEY}", detail, method="PUT")
            print(f"  Enabled {detail['name']}: {'OK' if r else 'FAIL'}")
    else:
        print(f"  {idx.get('name')} already enabled")

# Verify
print("\n=== Verification ===")
indexers = api(f"{URL}/api/v1/indexer?apikey={KEY}")
for i in indexers:
    print(f"  ID={i.get('id')} {i.get('name')}: enabled={i.get('enable')}")

# Test Torznab endpoint again
print("\n=== Test Torznab caps ===")
r = api(f"{URL}/1/api?t=caps&apikey={KEY}")
print(f"  /1/api result: {str(r)[:200] if r else 'None'}")

# ── Now sync apps ──
print("\n=== Sync Prowlarr Apps ===")
apps = api(f"{URL}/api/v1/applications?apikey={KEY}")
for a in apps:
    print(f"  Syncing {a.get('name')} (id={a.get('id')})...")
    r = api(f"{URL}/api/v1/applications/{a['id']}/sync?apikey={KEY}", method="POST")
    print(f"  {'OK' if r else 'FAIL'}")

# Check Radarr indexers
print("\n=== Radarr Indexers ===")
idx = api("http://172.20.0.91:7878/api/v3/indexer?apikey=af8235e473494ba583d18f518bcaf424")
print(f"  Count: {len(idx) if idx else '?'}")
if idx:
    for i in idx:
        print(f"    {i.get('name')} (enabled={i.get('enable',False)})")

print("\n=== DONE ===")
