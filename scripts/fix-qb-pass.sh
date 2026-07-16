#!/bin/bash
TEMP_PASS='HYjWdhB2V'
NEW_PASS='admin123'

# Login to qBittorrent with temp password
curl -s -c /tmp/qb_cookies.txt -b /tmp/qb_cookies.txt \
  --header 'Referer: http://localhost:8080' \
  --data "username=admin&password=$TEMP_PASS" \
  http://localhost:8080/api/v2/auth/login

echo ""

# Change password
curl -s -c /tmp/qb_cookies.txt -b /tmp/qb_cookies.txt \
  --header 'Referer: http://localhost:8080' \
  --data "new_password=$NEW_PASS&current_password=$TEMP_PASS" \
  http://localhost:8080/api/v2/account/changePassword

echo ""
echo "Password changed to: $NEW_PASS"
