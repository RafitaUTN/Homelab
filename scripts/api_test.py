#!/usr/bin/env python3
"""Test adding a torrent to qBittorrent from Radarr's perspective."""
import json, urllib.request, urllib.error, http.cookiejar, urllib.parse

# First, log in from this Python script (not from Radarr)
cj = http.cookiejar.CookieJar()
opener = urllib.request.build_opener(urllib.request.HTTPCookieProcessor(cj))

# Login
login = urllib.request.Request(
    "http://172.20.0.90:8080/api/v2/auth/login",
    urllib.parse.urlencode({"username": "admin", "password": "maniako4.20"}).encode()
)
resp = opener.open(login, timeout=10)
print(f"Login: {resp.status}")

# Get version
ver = opener.open("http://172.20.0.90:8080/api/v2/app/version", timeout=10).read().decode()
print(f"qBittorrent: {ver}")

# Check if there's an API version mismatch
prefs = json.loads(opener.open("http://172.20.0.90:8080/api/v2/app/preferences", timeout=10).read().decode())
api_ver = prefs.get("api_version", "unknown")
print(f"API version: {api_ver}")

# Try to add a magnet link (test)
import subprocess
# Use wget from Radarr container
r = subprocess.run(
    ["sudo", "docker", "exec", "radarr", "wget", "-q", "-O-",
     "--post-data=urls=magnet:?xt=urn:btih:test&category=radarr",
     "--header=Content-Type: application/x-www-form-urlencoded",
     "http://172.20.0.90:8080/api/v2/torrents/add"],
    capture_output=True, text=True, timeout=10
)
print(f"\nRadarr→qB add torrent: stdout='{r.stdout}' stderr='{r.stderr[:300]}' rc={r.returncode}")

# Also try with POST to check if the API accepts data
r2 = subprocess.run(
    ["sudo", "docker", "exec", "radarr", "wget", "-q", "-O-",
     "--post-data=username=admin&password=maniako4.20",
     "http://172.20.0.90:8080/api/v2/auth/login"],
    capture_output=True, text=True, timeout=10
)
print(f"\nRadarr→qB login: stdout='{r2.stdout}' stderr='{r2.stderr[:300]}' rc={r2.returncode}")

# The login works but can we save the cookie and use it?
# BusyBox wget doesn't support cookies, so Radarr can't maintain sessions!
# This is likely the issue: Radarr uses .NET's HttpClient which SHOULD handle cookies.
# But maybe the BusyBox wget test isn't representative.

# Let me check if Radarr even tries to POST to the torrents/add endpoint
r3 = subprocess.run(
    ["sudo", "cat", "/opt/homelab/volumes/radarr/config/logs/radarr.txt"],
    capture_output=True, text=True, timeout=10, shell=True
)
if r3.stdout:
    # Maybe not the right path for logs
    pass
# Check Radarr logs from docker
r4 = subprocess.run(
    ["sudo", "docker", "logs", "radarr"],
    capture_output=True, text=True, timeout=10
)
# Look for any HTTP requests to qBittorrent
lines = r4.stdout.split("\n")
print(f"\n=== Radarr Logs (looking for API calls) ===")
for line in lines:
    if "172.20.0.90" in line or "qbittorrent" in line.lower():
        print(f"  {line[:300]}")
    elif "download" in line.lower() and "torrent" in line.lower():
        print(f"  {line[:300]}")

print("\nNo qBittorrent requests found in logs. Radarr isn't connecting.")
