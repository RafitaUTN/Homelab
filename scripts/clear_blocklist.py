#!/usr/bin/env python3
"""Clear blocklist, verify download client, trigger fresh search."""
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
        body = e.read().decode()[:400]
        return {"error": f"HTTP {e.code}", "msg": body}

# 1. Clear blocklist
print("=== Blocklist ===")
bl = api(f"{URL}/blocklist?apikey={KEY}")
print(f"  Blocklisted: {bl.get('totalRecords', 0)}")
for r in bl.get("records", []):
    bid = r.get("id")
    title = r.get("sourceTitle", "?")
    print(f"  Removing blocklist {bid}: {title}")
    api(f"{URL}/blocklist/{bid}?apikey={KEY}", method="DELETE")

# 2. Check download client is there
print("\n=== Download Client ===")
dcl = api(f"{URL}/downloadclient?apikey={KEY}")
for dc in dcl:
    print(f"  ID={dc.get('id')} {dc.get('name')} ({dc.get('implementation')})")

# 3. Check current queue
print("\n=== Queue ===")
q = api(f"{URL}/queue?apikey={KEY}")
print(f"  Items: {q.get('totalRecords', 0)}")

# 4. Check movie state
print("\n=== Movies ===")
movies = api(f"{URL}/movie?apikey={KEY}")
for m in movies:
    print(f"  ID={m.get('id')} {m.get('title')} ({m.get('year')}) status={m.get('status')} hasFile={m.get('hasFile')}")

# 5. Trigger search
print("\n=== Trigger Search ===")
cmd = api(f"{URL}/command?apikey={KEY}", {
    "name": "MoviesSearch",
    "movieIds": [1]
})
print(f"  Search: {cmd.get('name') if cmd else 'FAIL'} (id={cmd.get('id') if cmd else 'N/A'})")

# Wait
import time
print("  Waiting 15 seconds...")
time.sleep(15)

# Check result
q2 = api(f"{URL}/queue?apikey={KEY}")
print(f"\n  Queue after: {q2.get('totalRecords', 0)} items")
for r in q2.get("records", []):
    print(f"    {r.get('title')}: status={r.get('status')} dlid={r.get('downloadId','none')}")

print("\n=== DONE ===")
