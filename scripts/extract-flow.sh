#!/usr/bin/env bash
# Extract full setup flow from JS
curl -s "http://172.20.0.94:5055/_next/static/chunks/pages/setup-13a20a98392f14a9.js" > /tmp/setup.js
# Find the setup function
grep -oP 'await[^;]+' /tmp/setup.js | head -20
echo "==="
grep -oP 'post\("[^"]+"[^)]+\)' /tmp/setup.js
echo "==="
grep -oP '\.post\("/api/v1/auth/jellyfin[^;]+' /tmp/setup.js
