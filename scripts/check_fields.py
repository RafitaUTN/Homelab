#!/usr/bin/env python3
"""Check Prowlarr indexer schema and FlareSolverr status."""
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
        body = e.read().decode()[:600]
        return None

# Check FlareSolverr connectivity
print("=== FlareSolverr ===")
try:
    r = urllib.request.urlopen("http://172.20.0.85:8191/health", timeout=5)
    print(f"  FlareSolverr reachable: {r.status}")
except Exception as e:
    print(f"  FlareSolverr error: {e}")

# Check indexer schema for Torznab
print("\n=== Torznab Indexer Schema ===")
schema = api(f"{URL}/api/v1/indexer/schema?apikey={KEY}")
if schema:
    for s in schema:
        if s.get("implementation") == "Torznab":
            fields = s.get("fields", [])
            for f in fields:
                print(f"  Field: {f.get('name')} (type={f.get('type')}) value={f.get('value')}")
            break

# Get full detail of existing indexer
print("\n=== Indexer 1 Detail ===")
detail = api(f"{URL}/api/v1/indexer/1?apikey={KEY}")
if detail:
    print(f"  Name: {detail.get('name')}")
    print(f"  Enabled: {detail.get('enable')}")
    print(f"  Implementation: {detail.get('implementation')}")
    for f in detail.get("fields", []):
        print(f"  Field: {f.get('name')} = {f.get('value')}")

print("\n=== DONE ===")
