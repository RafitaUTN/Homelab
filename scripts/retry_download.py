#!/usr/bin/env python3
"""Retry stuck download in Radarr."""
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
        body = e.read().decode()[:500]
        print(f"  HTTP {e.code}: {body}")
        return None

# Get queue items
print("=== Queue ===")
q = api(f"{URL}/queue?apikey={KEY}")
for r in q.get('records', []):
    rid = r.get('id')
    movie_id = r.get('movieId')
    title = r.get('title')
    status = r.get('status')
    print(f"  ID={rid} MovieID={movie_id} Title={title} Status={status}")
    
    # Try to remove and re-add
    print(f"  Attempting to remove from queue...")
    # First check if download can be grabbed manually
    # Remove the failed entry
    result = api(f"{URL}/queue/{rid}?apikey={KEY}&blocklist=false&skipRedownload=true", method="DELETE")
    print(f"  Delete result: {result}")
    
    # Now trigger a search for this movie
    print(f"  Triggering search for movie {movie_id}...")
    result = api(f"{URL}/movie/{movie_id}?apikey={KEY}")
    if result and isinstance(result, dict):
        print(f"  Movie found: {result.get('title')}")
        # Trigger search
        result = api(f"{URL}/command?apikey={KEY}", {
            "name": "MoviesSearch",
            "movieIds": [movie_id]
        })
        print(f"  Search command: {result}")

print("\n=== Done ===")
