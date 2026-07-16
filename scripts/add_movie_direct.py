#!/usr/bin/env python3
"""Add the real movie magnet to qBittorrent directly."""
import http.cookiejar, urllib.request, urllib.parse, json

cj = http.cookiejar.CookieJar()
opener = urllib.request.build_opener(urllib.request.HTTPCookieProcessor(cj))

# Login
login_data = urllib.parse.urlencode({"username": "admin", "password": "maniako4.20"}).encode()
opener.open(urllib.request.Request("http://172.20.0.90:8080/api/v2/auth/login", login_data), timeout=10)

# The actual magnet link from the Prowlarr search
magnet = "magnet:?xt=urn:btih:5E0FB5D079F91918ABF0A36389B1448BE299F55E&dn=Avatar.The.Legend.of.Aang.The.Last.Airbender.2026.1080p.PMNTP.WEBRip.AAC2.0.H264-%5bLEAK%5d.mp4&tr=http%3a%2f%2ftracker.opentrackr.org%3a1337%2fannounce&tr=udp%3a%2f%2ftracker.auctor.tv%3a6969%2fannounce&tr=udp%3a%2f%2fopentracker.i2p.rocks%3a6969%2fannounce&tr=https%3a%2f%2fopentracker.i2p.rocks%3a443%2fannounce&tr=udp%3a%2f%2fopen.demonii.com%3a1337%2fannounce&tr=udp%3a%2f%2ftracker.openbittorrent.com%3a6969%2fannounce&tr=udp%3a%2f%2fwww.torrent.eu.org%3a451%2fannounce"

print("Adding movie to qBittorrent...")
add_data = urllib.parse.urlencode({
    "urls": magnet,
    "category": "radarr",
    "savepath": "/downloads/torrents/radarr"
}).encode()
resp = opener.open(
    urllib.request.Request("http://172.20.0.90:8080/api/v2/torrents/add", add_data),
    timeout=15
)
result = json.loads(resp.read().decode())
print(f"Result: {result}")

# Verify
torrents = json.loads(opener.open("http://172.20.0.90:8080/api/v2/torrents/info", timeout=10).read().decode())
print(f"\nTorrents in queue: {len(torrents)}")
for t in torrents:
    print(f"  {t.get('name')}: state={t.get('state')} progress={t.get('progress',0)*100:.1f}%")
    print(f"  ️ Category: {t.get('category')}")
