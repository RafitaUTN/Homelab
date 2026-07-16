#!/usr/bin/env python3
"""Try adding a test torrent to qBittorrent via API with proper cookie handling."""
import http.cookiejar, urllib.request, urllib.parse, json

# Full cookie-based login test
cj = http.cookiejar.CookieJar()
opener = urllib.request.build_opener(urllib.request.HTTPCookieProcessor(cj))

# Login
login_data = urllib.parse.urlencode({"username": "admin", "password": "maniako4.20"}).encode()
login_req = urllib.request.Request(
    "http://172.20.0.90:8080/api/v2/auth/login",
    login_data
)
resp = opener.open(login_req, timeout=10)
print(f"Login: {resp.status}")
print(f"Cookies: {list(cj)}")

# Now test adding a torrent - use a real magnet from one of the releases
# First, let me check what Radarr found for the movie
radarr_key = "af8235e473494ba583d18f518bcaf424"
radarr_movie = json.loads(urllib.request.urlopen(
    "http://172.20.0.91:7878/api/v3/movie/1?apikey=" + radarr_key, timeout=10
).read().decode())
tmdb_id = radarr_movie.get("tmdbId", 0)
title = radarr_movie.get("title", "?")
print(f"\nMovie: {title} (TMDB: {tmdb_id})")

# Search for this movie via Prowlarr
prowlarr_key = "7c9c75aadeb448d7b5a807c799018d69"
# Use TPB indexer (id=3 in Prowlarr) to search
try:
    search_url = f"http://172.20.0.93:9696/3/api?t=movie&q={urllib.parse.quote(title)}&apikey={prowlarr_key}"
    search_resp = urllib.request.urlopen(search_url, timeout=15).read().decode()
    print(f"\nProwlarr search response (first 1000 chars):")
    print(search_resp[:1000])
except Exception as e:
    print(f"Search failed: {e}")

# Now let's try to add a magnet to qBittorrent using the cookie
# Use a random hash that doesn't exist to test the API
add_data = urllib.parse.urlencode({
    "urls": "magnet:?xt=urn:btih:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa&dn=Test&tr=udp://tracker.openbittorrent.com:80",
    "category": "radarr",
    "savepath": "/downloads/torrents/radarr"
}).encode()
add_req = urllib.request.Request(
    "http://172.20.0.90:8080/api/v2/torrents/add",
    add_data
)
try:
    add_resp = opener.open(add_req, timeout=10)
    print(f"\nAdd torrent: {add_resp.status} {add_resp.read().decode()}")
except urllib.error.HTTPError as e:
    print(f"\nAdd torrent failed: HTTP {e.code}: {e.read().decode()[:300]}")
except Exception as e:
    print(f"\nAdd torrent failed: {e}")

# Clean up the test torrent
try:
    del_data = urllib.parse.urlencode({
        "hashes": "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
        "deleteFiles": "true"
    }).encode()
    del_req = urllib.request.Request(
        "http://172.20.0.90:8080/api/v2/torrents/delete",
        del_data
    )
    del_resp = opener.open(del_req, timeout=10)
    print(f"Delete test torrent: {del_resp.status}")
except:
    pass

print("\nDone")
