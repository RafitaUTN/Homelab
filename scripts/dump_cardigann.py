#!/usr/bin/env python3
"""Get full Cardigann schema to understand required fields."""
import json, urllib.request, urllib.error

URL = "http://172.20.0.93:9696"
KEY = "7c9c75aadeb448d7b5a807c799018d69"

def api(url):
    req = urllib.request.Request(url)
    try:
        with urllib.request.urlopen(req, timeout=15) as r:
            return json.loads(r.read().decode())
    except Exception as e:
        print(f"Error: {e}")
        return None

schema = api(f"{URL}/api/v1/indexer/schema?apikey={KEY}")
if schema:
    for s in schema:
        if s.get("implementation") == "Cardigann":
            # Print ALL fields
            print(json.dumps(s, indent=2))
            break
else:
    print("Failed to get schema")
