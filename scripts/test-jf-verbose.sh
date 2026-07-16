#!/usr/bin/env bash
# Test Jellyfin login - verbose
JF_HOST="http://172.20.0.81:8096"
echo "=== Jellyfin Login Test ==="
RESULT=$(curl -sv "$JF_HOST/Users/AuthenticateByName" \
  -X POST \
  -H "Content-Type: application/json" \
  -d '{"Username":"admin","Pw":"maniako4.20"}' 2>&1)
echo "$RESULT"
