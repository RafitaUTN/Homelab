#!/usr/bin/env python3
"""Test qBittorrent availability from Radarr container."""
import json, urllib.request, urllib.error, subprocess

# Check Radarr download client config
print("=== Radarr Download Client Config ===")
dc = json.loads(urllib.request.urlopen(
    "http://172.20.0.91:7878/api/v3/downloadclient?apikey=af8235e473494ba583d18f518bcaf424",
    timeout=10
).read().decode())
for c in dc:
    print(f"  Name: {c.get('name')}")
    for f in c.get("fields", []):
        if f.get("name") in ["host", "port", "username", "password", "movieCategory"]:
            val = f.get("value", "?")
            if f.get("name") == "password":
                val = "****"
            print(f"    {f.get('name')}: {val}")

# Test connection from Radarr container to qBittorrent
print("\n=== Radarr Container → qBittorrent ===")
r = subprocess.run(
    ["sudo", "docker", "exec", "radarr", "wget", "-q", "-O-", "--timeout=5", 
     "http://172.20.0.90:8080/api/v2/app/version"],
    capture_output=True, text=True, timeout=10
)
print(f"  stdout: {r.stdout}")
print(f"  stderr: {r.stderr[:200] if r.stderr else '(none)'}")
print(f"  return code: {r.returncode}")

# Test qBittorrent login
print("\n=== qBittorrent Login Test ===")
import urllib.parse
data = urllib.parse.urlencode({"username": "admin", "password": "maniako4.20"}).encode()
req = urllib.request.Request("http://172.20.0.90:8080/api/v2/auth/login", data)
resp = urllib.request.urlopen(req, timeout=10)
print(f"  Login status: {resp.status}")
print(f"  Headers: {dict(resp.headers)}")
