#!/usr/bin/env bash
# Verify qBittorrent password
QB_HOST="http://172.20.0.90:8080"
COOKIE="/tmp/qb_check"

rm -f "$COOKIE"
RESULT=$(curl -s -c "$COOKIE" --data "username=admin&password=maniako4.20" "$QB_HOST/api/v2/auth/login")
if [ -z "$RESULT" ]; then
  echo "OK - Password correct"
  VERSION=$(curl -s -b "$COOKIE" "$QB_HOST/api/v2/app/version")
  echo "Version: $VERSION"
else
  echo "FAIL - $RESULT"
fi
