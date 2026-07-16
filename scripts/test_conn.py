#!/usr/bin/env python3
"""Test Radarr → qBittorrent connection and check config."""
import subprocess, json

# Test login from Radarr container
r = subprocess.run(
    ["sudo", "docker", "exec", "radarr", "wget", "-q", "-O-",
     "--post-data=username=admin&password=maniako4.20",
     "--header=Content-Type: application/x-www-form-urlencoded",
     "http://172.20.0.90:8080/api/v2/auth/login"],
    capture_output=True, text=True, timeout=10
)
print(f"Login: stdout='{r.stdout}' stderr='{r.stderr[:200]}' rc={r.returncode}")

# Check qBittorrent config
r2 = subprocess.run(
    ["sudo", "docker", "exec", "qbittorrent", "cat", "/config/qBittorrent/qBittorrent.conf"],
    capture_output=True, text=True, timeout=10
)
print(f"\n=== qBittorrent Config ===")
for line in r2.stdout.split("\n"):
    if any(x in line.lower() for x in ["auth", "password", "webui", "ban", "ip", "address"]):
        print(f"  {line}")

# Check if there's an ip ban or auth issue
r3 = subprocess.run(
    ["sudo", "docker", "logs", "qbittorrent", "--tail", "30"],
    capture_output=True, text=True, timeout=10
)
print(f"\n=== qBittorrent Logs ===")
for line in r3.stdout.split("\n")[-30:]:
    if any(x in line.lower() for x in ["error", "fail", "auth", "login", "ban", "reject", "denied"]):
        print(f"  {line[:200]}")

# Also check if Radarr is even attempting to reach qB
r4 = subprocess.run(
    ["sudo", "docker", "logs", "radarr", "--tail", "50"],
    capture_output=True, text=True, timeout=10
)
print(f"\n=== Radarr Logs (last 50) ===")
for line in r4.stdout.split("\n")[-50:]:
    if any(x in line.lower() for x in ["qbittorrent", "downloadclient", "download", "grabbing", "push"]):
        print(f"  {line[:200]}")
