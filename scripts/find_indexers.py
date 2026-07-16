#!/usr/bin/env python3
"""Find and add 1337x and other public indexers via Cardigann definitions."""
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
        return None

schema = api(f"{URL}/api/v1/indexer/schema?apikey={KEY}")

# Find specific Cardigann definitions
search_terms = ["1337x", "pirate", "torrentgalaxy", "limetorrent", "yts", "rarbg", "kickass", "ettv", "eztv", "nyaa"]
found = []
cardigann = [s for s in schema if s.get("implementation") == "Cardigann"]

for c in cardigann:
    name = (c.get("definitionName", "") + " " + c.get("name", "") + " " + c.get("implementationName", "")).lower()
    for term in search_terms:
        if term in name:
            found.append((term, c))
            break

print(f"=== Found {len(found)} matching definitions ===")
for term, c in found:
    print(f"\n  Term: '{term}'")
    print(f"  definitionName: {c.get('definitionName')}")
    print(f"  name: {c.get('name')}")
    url_field = next((f for f in c.get("fields", []) if f.get("name") == "baseUrl"), None)
    print(f"  baseUrl choices: {url_field.get('selectOptionsProviderAction', 'N/A') if url_field else 'N/A'}")
    # Show first few field names
    field_names = [f.get("name") for f in c.get("fields", [])[:8]]
    print(f"  Fields: {field_names}")
    # Check if it needs FlareSolverr / has proxy settings
    print(f"  enable: {c.get('enable')}")
    print(f"  privacy: {c.get('privacy')}")
