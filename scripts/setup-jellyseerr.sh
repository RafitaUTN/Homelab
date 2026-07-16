#!/usr/bin/env bash
# Setup Jellyseerr initial config
set -euo pipefail

JELLYSEERR_HOST="http://172.20.0.94:5055"

echo "=== Jellyseerr Setup ==="

# Try to register admin user (Overseerr-style setup)
echo "Attempting to register admin user..."
REGISTER=$(curl -s -X POST "$JELLYSEERR_HOST/api/v1/auth/register" \
  -H "Content-Type: application/json" \
  -d '{"email":"admin@homelab.home","password":"maniako4.20","username":"admin"}')
echo "Register response: $REGISTER"

# If registered, login
if echo "$REGISTER" | grep -q "id"; then
  echo "Registration successful!"
  LOGIN=$(curl -s -c /tmp/js_cookies -X POST "$JELLYSEERR_HOST/api/v1/auth/login" \
    -H "Content-Type: application/json" \
    -d '{"email":"admin@homelab.home","password":"maniako4.20"}')
  echo "Login response: $LOGIN"
elif echo "$REGISTER" | grep -q "already"; then
  echo "Already registered, logging in..."
  LOGIN=$(curl -s -c /tmp/js_cookies -X POST "$JELLYSEERR_HOST/api/v1/auth/login" \
    -H "Content-Type: application/json" \
    -d '{"email":"admin@homelab.home","password":"maniako4.20"}')
  echo "Login response: $LOGIN"
fi

# Check if we have a session
if [ -f /tmp/js_cookies ] && [ -s /tmp/js_cookies ]; then
  echo "Session established! Checking settings..."
  curl -s -b /tmp/js_cookies "$JELLYSEERR_HOST/api/v1/settings/public" | python3 -c "
import sys,json
d = json.load(sys.stdin)
print(f\"Initialized: {d.get('initialized')}\")
" 2>/dev/null || echo "Could not parse response"
fi

echo "=== Done ==="
