#!/usr/bin/env python3
"""Test Prowlarr Torznab endpoints and fix indexers."""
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
            return body if not body.startswith("{") and not body.startswith("[") else json.loads(body) if body.strip() else {}
    except urllib.error.HTTPError as e:
        print(f"  HTTP {e.code}: {e.read().decode()[:300]}")
        return None

# Check indexers
print("=== Prowlarr Indexers ===")
data = api(f"{URL}/api/v1/indexer?apikey={KEY}")
for i in data:
    print(f"  ID={i.get('id')} Name={i.get('name')} Enabled={i.get('enable')}")

# Test Torznab caps
print("\n=== Torznab caps endpoints ===")
for path in ["/api/v1", "/1/api", "/", ""]:
    r = api(f"{URL}{path}?t=caps&apikey={KEY}")
    print(f"  {path}: {str(r)[:200] if r else 'None'}")

# Now let me use the correct API path
# Prowlarr exposes a unified Torznab endpoint that lists all indexers
# The correct path is typically: http://prowlarr:9696/{indexer_id}/api
# But actually Prowlarr can also act as a proxy via its own API

# Try to find the right path
print("\n=== Try Torznab at /api ===")
r = api(f"{URL}/api?t=caps&apikey={KEY}")
print(f"  /api: {str(r)[:300] if r else 'None'}")

print("\n=== Try /torznab ===")
r = api(f"{URL}/torznab?t=caps&apikey={KEY}")
print(f"  /torznab: {str(r)[:300] if r else 'None'}")
