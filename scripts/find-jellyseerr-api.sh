#!/usr/bin/env bash
# Find Jellyseerr API endpoints from JS bundles
curl -sL http://172.20.0.94:5055/setup 2>&1 | grep -oE '_next/static/[^"]+' | sort -u | while read js; do
  echo "Fetching: $js"
  curl -s "http://172.20.0.94:5055/$js" 2>&1 | grep -oE '/api/v[0-9]+/[a-zA-Z/]+' | sort -u
done
