#!/usr/bin/env python3
"""Check which API endpoints work in qBittorrent v5.2.3."""
import http.cookiejar, urllib.request, urllib.parse

cj = http.cookiejar.CookieJar()
opener = urllib.request.build_opener(urllib.request.HTTPCookieProcessor(cj))
opener.open(urllib.request.Request(
    "http://172.20.0.90:8080/api/v2/auth/login",
    urllib.parse.urlencode({"username": "admin", "password": "maniako4.20"}).encode()
), timeout=10)

# Test various endpoints that Radarr might use
print("=== Testing API endpoints ===")
endpoints = [
    ("GET", "/api/v2/app/version"),
    ("GET", "/api/v2/torrents/info"),
    ("POST", "/api/v2/torrents/add"),
    ("POST", "/command/download"),  # Old qB v3 API
    ("POST", "/command/upload"),    # Old qB v3 API
]

for method, path in endpoints:
    url = f"http://172.20.0.90:8080{path}"
    try:
        if method == "GET":
            r = opener.open(urllib.request.Request(url), timeout=5)
        else:
            r = opener.open(urllib.request.Request(url, b"test=1"), timeout=5)
        print(f"  {method} {path}: {r.status} OK")
    except urllib.error.HTTPError as e:
        status = e.code
        reason = str(e.reason) if hasattr(e, 'reason') else ''
        print(f"  {method} {path}: {status} {e.read().decode()[:100]}")
    except Exception as e:
        print(f"  {method} {path}: ERROR {e}")

# Now let me check if adding the actual movie works (add it properly)
print("\n=== Adding actual movie magnet ===")
magnet = "magnet:?xt=urn:btih:5E0FB5D079F91918ABF0A36389B1448BE299F55E&dn=Avatar.The.Legend.of.Aang.The.Last.Airbender.2026.1080p.PMNTP.WEBRip.AAC2.0.H264-%5bLEAK%5d.mp4&tr=http%3a%2f%2ftracker.opentrackr.org%3a1337%2fannounce&tr=udp%3a%2f%2ftracker.auctor.tv%3a6969%2fannounce&tr=udp%3a%2f%2fopentracker.i2p.rocks%3a6969%2fannounce&tr=https%3a%2f%2fopentracker.i2p.rocks%3a443%2fannounce&tr=udp%3a%2f%2fopen.demonii.com%3a1337%2fannounce&tr=udp%3a%2f%2ftracker.openbittorrent.com%3a6969%2fannounce&tr=udp%3a%2f%2fwww.torrent.eu.org%3a451%2fannounce"

add_data = urllib.parse.urlencode({
    "urls": magnet,
    "category": "radarr",
    "savepath": "/downloads/torrents/radarr"
}).encode()
r = opener.open(urllib.request.Request("http://172.20.0.90:8080/api/v2/torrents/add", add_data), timeout=15)
import json
result = json.loads(r.read().decode())
print(f"  Result: {result}")

# Check torrents now
import json
torrents = json.loads(opener.open("http://172.20.0.90:8080/api/v2/torrents/info", timeout=10).read().decode())
print(f"\n  Torrents: {len(torrents)}")
for t in torrents:
    print(f"    {t.get('name')}: state={t.get('state')} progress={t.get('progress',0)*100:.0f}%")

print("\n✅ Movie added to qBittorrent!")
