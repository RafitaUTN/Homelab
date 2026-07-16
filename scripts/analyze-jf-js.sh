#!/usr/bin/env bash
# Find Jellyfin library enable API in JS
curl -s "http://172.20.0.94:5055/_next/static/chunks/33653-01b2b4442bf29895.js" > /tmp/jf_settings.js

echo "=== Library API calls ==="
grep -oP '(jellyfin|library|sync|enable)[^,;)]+' /tmp/jf_settings.js | grep -i -E '(api|post|get|put|library|sync)' | sort -u | head -30

echo ""
echo "=== POST/PUT calls ==="
grep -oP '\.(post|put|patch|get|delete)\("/api/v1[^"]+"' /tmp/jf_settings.js | sort -u

echo ""
echo "=== Library enable pattern ==="
grep -oP 'enable[^;]+' /tmp/jf_settings.js | head -5
