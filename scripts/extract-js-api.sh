#!/usr/bin/env bash
# Extract Jellyseerr setup API calls from JS
curl -s "http://172.20.0.94:5055/_next/static/chunks/pages/setup-13a20a98392f14a9.js" 2>&1 | grep -oP '(jellyfin|initialize|hostname|serverUrl)[^,}]+' | sort -u
