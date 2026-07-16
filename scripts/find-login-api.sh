#!/usr/bin/env bash
# Find login endpoints
curl -s "http://172.20.0.94:5055/_next/static/chunks/pages/_app-4dad0ad9576d510e.js" 2>&1 | grep -oP '\("/api/v1/auth/[^"]+"' | sort -u
