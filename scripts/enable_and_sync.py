#!/usr/bin/env python3
"""Enable Prowlarr indexers and sync to apps."""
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
        print(f"  HTTP {e.code}: {body}")
        return None

BASE = f"{PROWLARR_URL}/api/v1"

# ── 1. Enable indexers ──
print("=== Enabling Indexers ===")
for idx_id in [1, 2]:
    detail = api(f"{BASE}/indexer/{idx_id}?apikey={KEY}")
    if detail:
        detail["enable"] = True
        detail["priority"] = 25
        detail["appProfileId"] = 1
        r = api(f"{BASE}/indexer/{idx_id}?apikey={KEY}", detail, method="PUT")
        if r:
            print(f"  Enabled {detail['name']} (id={idx_id}): enable={r.get('enable')}")
        else:
            print(f"  FAILED to enable {detail['name']} (id={idx_id})")

# ── 2. Check if FlareSolverr proxy is configured ──
print("\n=== Proxy Config ===")
proxy = api(f"{BASE}/proxy?apikey={KEY}")
if proxy is None:
    print("  No proxy endpoint, checking /indexerProxy...")
    proxy = api(f"{BASE}/indexerProxy?apikey={KEY}")
if proxy:
    for p in (proxy if isinstance(proxy, list) else [proxy]):
        if isinstance(p, dict):
            print(f"  {p.get('name')}: {p.get('implementation')} (id={p.get('id')})")
else:
    print("  No proxies configured")

# ── 3. Test Torznab caps for enabled indexers ──
print("\n=== Torznab caps ===")
r = api(f"{PROWLARR_URL}/1/api?t=caps&apikey={KEY}")
if r:
    print(f"  /1/api: {str(r)[:200]}")
else:
    # Try with proper Torznab path
    r = api(f"{PROWLARR_URL}/api?t=caps&apikey={KEY}")
    print(f"  /api result: {str(r)[:200] if r else 'None'}")

# ── 4. Try sync from Prowlarr to Radarr/Sonarr ──
print("\n=== Syncing Apps ===")
apps = api(f"{BASE}/applications?apikey={KEY}")
if apps:
    for a in apps:
        print(f"  Syncing {a.get('name')} (id={a.get('id')})...")
        # Try POST with data
        r = api(f"{BASE}/applications/{a['id']}/sync?apikey={KEY}", {}, method="POST")
        print(f"    Sync result: {'OK' if r else 'FAIL'}")
else:
    print("  No apps configured")

# ── 5. Check Radarr indexers after sync ──
print("\n=== Radarr Indexers ===")
idx = api("http://172.20.0.91:7878/api/v3/indexer?apikey=af8235e473494ba583d18f518bcaf424")
if idx:
    print(f"  Count: {len(idx)}")
    for i in idx:
        print(f"    {i.get('name')} (enabled={i.get('enable',False)})")
else:
    print("  Could not fetch Radarr indexers")

print("\n=== DONE ===")
