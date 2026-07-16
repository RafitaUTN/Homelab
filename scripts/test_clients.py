#!/usr/bin/env python3
"""Find correct download client ID and test it."""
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
        body = e.read().decode()[:600]
        print(f"  HTTP {e.code}: {body}")
        return None

# List all download clients
dcl = api(f"{URL}/downloadclient?apikey={KEY}")
print(f"Download clients: {len(dcl)}")
for dc in dcl:
    cid = dc.get("id")
    name = dc.get("name")
    impl = dc.get("implementation")
    print(f"  ID={cid} Name={name} Impl={impl}")
    # Test this client
    result = api(f"{URL}/downloadclient/test/{cid}?apikey={KEY}")
    print(f"    Test: {result}")

# Check Radarr logs
import subprocess
logs = subprocess.run(
    ["sudo", "docker", "logs", "radarr", "--tail", "30"],
    capture_output=True, text=True, timeout=10
)
print("\n=== Radarr Logs ===")
for line in logs.stdout.split("\n")[-30:]:
    if any(x in line.lower() for x in ["error", "warn", "qbittorrent", "download", "test", "unavailable"]):
        print(f"  {line[:200]}")
