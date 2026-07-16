#!/usr/bin/env python3
"""Check qBittorrent torrents and download paths."""
import json, urllib.request, urllib.error, http.cookiejar

QB_URL = "http://172.20.0.90:8080"
USER = "admin"
PASS = "maniako4.20"

# Setup cookie jar
cj = http.cookiejar.CookieJar()
opener = urllib.request.build_opener(urllib.request.HTTPCookieProcessor(cj))

def api(url, data=None):
    if data:
        req = urllib.request.Request(url, urllib.parse.urlencode(data).encode())
    else:
        req = urllib.request.Request(url)
    try:
        with opener.open(req, timeout=10) as r:
            body = r.read().decode()
            try: return json.loads(body) if body.strip() else body
            except: return body
    except Exception as e:
        return f"Error: {e}"

import urllib.parse

# Login
login = api(f"{QB_URL}/api/v2/auth/login", {"username": USER, "password": PASS})
print(f"Login response: '{login}'")
print(f"Cookies: {list(cj)}")

# Check version
ver = api(f"{QB_URL}/api/v2/app/version")
print(f"Version: {ver}")

# Check torrents
torrents = api(f"{QB_URL}/api/v2/torrents/info")
if isinstance(torrents, list):
    print(f"\nTorrents: {len(torrents)}")
    for t in torrents:
        print(f"  {t.get('name')}: state={t.get('state')}, progress={t.get('progress',0)*100:.0f}%, category={t.get('category')}")
else:
    print(f"Torrents response: {str(torrents)[:500]}")

# Check categories
cats = api(f"{QB_URL}/api/v2/torrents/categories")
print(f"\nCategories: {cats}")

# Check save path
prefs = api(f"{QB_URL}/api/v2/app/preferences")
if isinstance(prefs, dict):
    print(f"\nDefault save path: {prefs.get('save_path')}")
    print(f"Temp path: {prefs.get('temp_path')}")
else:
    print(f"\nPrefs: {str(prefs)[:500]}")
