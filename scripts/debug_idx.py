#!/usr/bin/env python3
"""Enable Prowlarr indexers correctly."""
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
        print(f"  HTTP {e.code}: {body}")
        return None

# Get full indexer detail for both indexers
for idx_id in [1, 2]:
    detail = api(f"{URL}/api/v1/indexer/{idx_id}?apikey={KEY}")
    if detail:
        print(f"\n=== Indexer {idx_id} Full JSON ===")
        print(json.dumps(detail, indent=2))
