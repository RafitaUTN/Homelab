#!/usr/bin/env python3
"""Add proper Cardigann-based indexers to Prowlarr."""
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
        with urllib.request.urlopen(req, timeout=15) as r:
            body = r.read().decode()
            if not body.strip():
                return {}
            return json.loads(body) if body.strip().startswith(("{", "[")) else body
    except urllib.error.HTTPError as e:
        body = e.read().decode()[:600]
        return None

BASE = f"{URL}/api/v1"

# First, check Cardigann schema to understand required fields
print("=== Cardigann Schema ===")
schema = api(f"{BASE}/indexer/schema?apikey={KEY}")
if schema:
    for s in schema:
        if s.get("implementation") == "Cardigann":
            print(json.dumps(s, indent=2)[:2000])

# Now get the actual 1337x definition from Prowlarr
# The definition is at /config/Definitions/1337x.yml, but I need to know
# the proper "name" field value to use

# Let me check what indexers already exist (should be empty after deletion)
print("\n=== Existing Indexers ===")
idx = api(f"{BASE}/indexer?apikey={KEY}")
print(f"  Count: {len(idx) if idx else 0}")

# Let me look at the Cardigann implementations more carefully
# Find all Cardigann definitions and their names
print("\n=== Cardigann Definitions (sampling) ===")
cardigann = [s for s in (schema or []) if s.get("implementation") == "Cardigann"]
print(f"  Total Cardigann definitions: {len(cardigann)}")
for c in cardigann[:5]:
    print(f"  Name: {c.get('implementationName')}")
    print(f"  ConfigContract: {c.get('configContract')}")
    for f in c.get("fields", [])[:5]:
        print(f"    Field: {f.get('name')} = {f.get('value')}")

# Let me check the 1337x.yml content
import subprocess
result = subprocess.run(
    ["sudo", "docker", "exec", "prowlarr", "cat", "/config/Definitions/1337x.yml"],
    capture_output=True, text=True, timeout=10
)
print(f"\n=== 1337x.yml (first 500 chars) ===")
print(result.stdout[:500])
