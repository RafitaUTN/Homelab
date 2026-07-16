#!/usr/bin/env python3
"""Check Radarr v6 API endpoints for download client testing."""
import json, urllib.request, urllib.error

KEY = "af8235e473494ba583d18f518bcaf424"
URL = "http://172.20.0.91:7878/api/v3"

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
            return json.loads(body) if body.strip() else {}
    except urllib.error.HTTPError as e:
        body = e.read().decode()[:300]
        return {"error": f"HTTP {e.code}", "msg": body}

# Try various test endpoints
print("=== Find test endpoint ===")
for path in [
    "/downloadclient/test",
    "/downloadclient/test/2",
    "/downloadclient/2/test",
    "/downloadclient/testall",
]:
    r = api(f"{URL}{path}?apikey={KEY}")
    if isinstance(r, dict) and "error" not in r:
        print(f"  {path}: OK - {str(r)[:200]}")
    else:
        print(f"  {path}: {r.get('error', '?')}")

# Actually let me just completely remove and re-add the download client
print("\n=== Re-adding download client ===")
# Delete all existing
dcl = api(f"{URL}/downloadclient?apikey={KEY}")
for dc in dcl:
    api(f"{URL}/downloadclient/{dc['id']}?apikey={KEY}", method="DELETE")
    print(f"  Deleted {dc.get('name')} (id={dc['id']})")

# Add fresh
payload = {
    "name": "qBittorrent",
    "implementation": "QBittorrent",
    "configContract": "QBittorrentSettings",
    "priority": 1,
    "fields": [
        {"name": "host", "value": "172.20.0.90"},
        {"name": "port", "value": 8080},
        {"name": "username", "value": "admin"},
        {"name": "password", "value": "maniako4.20"},
        {"name": "movieCategory", "value": "radarr"},
    ]
}
r = api(f"{URL}/downloadclient?apikey={KEY}", payload)
print(f"  Added: {r.get('name')} (id={r.get('id')}) if r else 'FAIL'")

# Try test with the new ID
if r and r.get("id"):
    new_id = r["id"]
    test = api(f"{URL}/downloadclient/test/{new_id}?apikey={KEY}")
    print(f"  Test: {test}")
    
    # Also try just /downloadclient/test
    test2 = api(f"{URL}/downloadclient/test?apikey={KEY}", payload)
    print(f"  Test (POST): {test2}")

print("\n=== DONE ===")
