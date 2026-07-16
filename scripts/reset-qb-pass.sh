#!/usr/bin/env bash
QB_HOST="http://172.20.0.90:8080"
COOKIE="/tmp/qb_reset"
rm -f "$COOKIE"
# Login with current pass
curl -s -c "$COOKIE" --data "username=admin&password=maniako4.20" "$QB_HOST/api/v2/auth/login" > /dev/null
# Re-set password explicitly
curl -s -b "$COOKIE" --data 'json={"web_ui_password":"maniako4.20"}' "$QB_HOST/api/v2/app/setPreferences" > /dev/null
echo "Password re-set to: maniako4.20"
