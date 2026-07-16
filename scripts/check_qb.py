#!/usr/bin/env python3
"""Check qBittorrent and download paths for the movie."""
import json, urllib.request, urllib.error

QB_URL = "http://172.20.0.90:8080"
QB_USER = "admin"
QB_PASS = "maniako4.20"

def api(url, data=None, method="GET"):
    req = urllib.request.Request(url)
    if data is not None:
        if isinstance(data, dict):
            req.data = urllib.parse.urlencode(data).encode()
        else:
            req.data = data
        req.add_header("Content-Type", "application/x-www-form-urlencoded")
    if method.upper() != "GET":
        req.method = method.upper()
    try:
        with urllib.request.urlopen(req, timeout=15) as r:
            return r.read().decode()
    except Exception as e:
        return str(e)

import urllib.parse

# Login
s = api(f"{QB_URL}/api/v2/auth/login", {"username": QB_USER, "password": QB_PASS})
print(f"Login: {s}")

# Check torrents
torrents = api(f"{QB_URL}/api/v2/torrents/info")
if torrents:
    data = json.loads(torrents)
    print(f"\nTorrents: {len(data)}")
    for t in data:
        print(f"  Name: {t.get('name')}")
        print(f"  State: {t.get('state')}")
        print(f"  Progress: {t.get('progress', 0)*100:.1f}%")
        print(f"  Save Path: {t.get('save_path')}")
        print(f"  Category: {t.get('category')}")
        print(f"  Size: {t.get('total_size', 0)//1048576} MB")
        print(f"  Added: {t.get('added_on')}")
        print()
else:
    print("No torrents")

# Check categories
cats = api(f"{QB_URL}/api/v2/torrents/categories")
print(f"Categories: {cats}")

# Check global transfer info
info = api(f"{QB_URL}/api/v2/transfer/info")
print(f"Transfer info: {info}")
