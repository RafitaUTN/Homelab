#!/usr/bin/env python3
"""Enable indexers in Radarr and Sonarr."""
import json, urllib.request, urllib.error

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
            try:
                return json.loads(body)
            except:
                return body
    except urllib.error.HTTPError as e:
        body = e.read().decode()[:400]
        print(f"  HTTP {e.code}: {body}")
        return None

for host, key, label in [
    ("http://172.20.0.91:7878/api/v3", "af8235e473494ba583d18f518bcaf424", "Radarr"),
    ("http://172.20.0.92:8989/api/v3", "c57ed32334994c549a6736f434ed6731", "Sonarr"),
]:
    print(f"\n=== {label} ===")
    idx = api(f"{host}/indexer?apikey={key}")
    for i in idx:
        iid = i.get("id")
        print(f"  {i.get('name')} (id={iid}): enable={i.get('enable')}")
        # Get full detail
        detail = api(f"{host}/indexer/{iid}?apikey={key}")
        if detail and not detail.get("enable"):
            detail["enable"] = True
            r = api(f"{host}/indexer/{iid}?apikey={key}", detail, method="PUT")
            if r:
                print(f"    Enabled: {r.get('enable')}")
            else:
                print(f"    Failed to enable")
        elif detail:
            print(f"    Already enabled")

print("\n=== Done ===")
