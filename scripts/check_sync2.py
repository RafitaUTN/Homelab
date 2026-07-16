#!/usr/bin/env python3
"""Check indexer status and force sync to Radarr/Sonarr."""
import json, urllib.request, urllib.error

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
                return "{}"
            try:
                return json.loads(body)
            except:
                return body
    except urllib.error.HTTPError as e:
        body = e.read().decode()[:800]
        return {"error": f"HTTP {e.code}", "body": body}

# Check Prowlarr indexer status
print("=== Prowlarr Indexers ===")
idx = api("http://172.20.0.93:9696/api/v1/indexer?apikey=7c9c75aadeb448d7b5a807c799018d69")
for i in idx:
    print(f"  ID={i.get('id')} {i.get('name')}: enabled={i.get('enable')}")

# Try to fetch actual Prowlarr logs for these indexers
import subprocess
logs = subprocess.run(
    ["sudo", "docker", "logs", "prowlarr", "--tail", "20"],
    capture_output=True, text=True, timeout=10
)
print("\n=== Recent Prowlarr logs ===")
for line in logs.stdout.split("\n")[-20:]:
    if "error" in line.lower() or "warn" in line.lower() or "info" in line.lower():
        print(f"  {line[:200]}")

# Check Prowlarr applications
print("\n=== Prowlarr Applications ===")
apps = api("http://172.20.0.93:9696/api/v1/applications?apikey=7c9c75aadeb448d7b5a807c799018d69")
for a in apps:
    print(f"  {a.get('name')}: syncLevel={a.get('syncLevel')}, lastSync={a.get('lastSync','never')}")

# Check Radarr indexers
print("\n=== Radarr Indexers ===")
idx = api("http://172.20.0.91:7878/api/v3/indexer?apikey=af8235e473494ba583d18f518bcaf424")
print(f"  Count: {len(idx) if isinstance(idx, list) else idx}")

# Try to POST sync via Prowlarr
print("\n=== Manual Sync Attempt ===")
for app_id in [1, 2]:
    r = api(f"http://172.20.0.93:9696/api/v1/applications/{app_id}/sync?apikey=7c9c75aadeb448d7b5a807c799018d69", method="POST")
    if isinstance(r, dict) and "error" in r:
        print(f"  App {app_id}: {r.get('body', '')[:200]}")
    else:
        print(f"  App {app_id}: OK")

# Check if there's a different sync mechanism
print("\n=== Checking Radarr for Prowlarr sync ===")
r = api("http://172.20.0.91:7878/api/v3/config/indexer?apikey=af8235e473494ba583d18f518bcaf424")
if isinstance(r, dict):
    print(f"  RSS sync interval: {r.get('rssSyncInterval')} minutes")
