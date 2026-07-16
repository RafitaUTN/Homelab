#!/usr/bin/env python3
"""Check Radarr queue and history."""
import json, urllib.request, urllib.error

KEY = "af8235e473494ba583d18f518bcaf424"
URL = "http://172.20.0.91:7878/api/v3"

def api(url):
    try:
        with urllib.request.urlopen(url, timeout=10) as r:
            return json.loads(r.read().decode())
    except Exception as e:
        return {"error": str(e)}

# Queue
print("=== Queue ===")
q = api(f"{URL}/queue?apikey={KEY}&page=1&pageSize=10")
print(f"Total records: {q.get('totalRecords', 0)}")
for r in q.get('records', []):
    print(f"  Movie: {r.get('title', '?')}")
    print(f"  Status: {r.get('status', '?')}")
    print(f"  Size: {r.get('size', 0)//1048576} MB")
    print(f"  Protocol: {r.get('protocol', '?')}")
    print(f"  Download ID: {r.get('downloadId', 'none')}")
    print(f"  Output Path: {r.get('outputPath', '?')}")
    print(f"  Error Message: {r.get('errorMessage', 'none')}")
    print()

# History
print("=== History (last 10) ===")
h = api(f"{URL}/history?apikey={KEY}&page=1&pageSize=10&sortDirection=descending")
for r in h.get('records', []):
    st = r.get('sourceTitle', '?')
    ev = r.get('eventType', '?')
    dt = r.get('date', '?')
    print(f"  {st}: event={ev} date={dt}")
    if ev == "downloadFailed":
        msg = r.get('data', {}).get('message', '?')
        print(f"    Fail reason: {msg}")
