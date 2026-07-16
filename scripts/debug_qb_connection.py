#!/usr/bin/env python3
"""Check Radarr download client schema and test qBittorrent connection."""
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

# Get download client schema
print("=== Download Client Schema ===")
schema = api(f"{URL}/downloadclient/schema?apikey={KEY}")
if schema:
    for s in schema:
        if s.get("implementation") in ("QBittorrent", "Transmission", "Deluge", "UTorrent"):
            print(f"  Impl: {s.get('implementation')} Name: {s.get('implementationName')}")
            for f in s.get("fields", []):
                print(f"    Field: {f.get('name')} ({f.get('type')}) default={f.get('value')}")

# Check if qBittorrent is actually reachable with credentials
print("\n=== Direct qBittorrent Test ===")
import http.cookiejar, urllib.parse
cj = http.cookiejar.CookieJar()
opener = urllib.request.build_opener(urllib.request.HTTPCookieProcessor(cj))

# Login
login_req = urllib.request.Request(
    "http://172.20.0.90:8080/api/v2/auth/login",
    urllib.parse.urlencode({"username": "admin", "password": "maniako4.20"}).encode()
)
try:
    resp = opener.open(login_req, timeout=10)
    print(f"  Login: {resp.status} (cookies: {len(cj)})")
except Exception as e:
    print(f"  Login failed: {e}")

# Test version
try:
    ver = opener.open("http://172.20.0.90:8080/api/v2/app/version", timeout=10).read().decode()
    print(f"  Version: {ver}")
except Exception as e:
    print(f"  Version failed: {e}")

# Test from Radarr container
import subprocess
r = subprocess.run(
    ["sudo", "docker", "exec", "radarr", "wget", "-q", "-O-", "--timeout=5",
     "--post-data=username=admin&password=maniako4.20",
     "http://172.20.0.90:8080/api/v2/auth/login"],
    capture_output=True, text=True, timeout=10
)
print(f"\n  Radarr→qBittorrent login: rc={r.returncode}")
print(f"  stderr: {r.stderr[:300]}")

# Check Radarr logs for qBittorrent
r2 = subprocess.run(
    ["sudo", "docker", "logs", "radarr", "--tail", "50"],
    capture_output=True, text=True, timeout=10
)
print(f"\n=== Radarr Logs (recent) ===")
for line in r2.stdout.split("\n")[-30:]:
    if any(x in line.lower() for x in ["error", "warn", "qbittorrent", "download", "unavailable"]):
        print(f"  {line[:200]}")
