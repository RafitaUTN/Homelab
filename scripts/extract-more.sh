#!/usr/bin/env bash
# Extract more context from Jellyseerr setup JS
JS=$(curl -s "http://172.20.0.94:5055/_next/static/chunks/pages/setup-13a20a98392f14a9.js")
echo "$JS" | grep -oP '\.post\("[^"]+"[^;]+' | head -20
echo "---"
echo "$JS" | grep -oP 'auth/jellyfin[^;]+' | head -5
echo "---"
echo "$JS" | grep -oP 'settings/initialize[^;]+' | head -5
echo "---"
echo "$JS" | grep -oP 'jellyfin[a-zA-Z,":{} ]+' | grep -oP '"[a-zA-Z]+"[^}]+' | head -10
