#!/usr/bin/env bash
# Test various Jellyfin login attempts
JF_HOST="http://172.20.0.81:8096"

echo "=== Testing Jellyfin Login ==="

# Test 1: admin / maniako4.20 (with Pw field)
echo "Test 1: admin / maniako4.20"
curl -s "$JF_HOST/Users/AuthenticateByName" -X POST \
  -H "Content-Type: application/json" \
  -d '{"Username":"admin","Pw":"maniako4.20"}' 2>&1
echo ""

# Test 2: admin / empty password
echo "Test 2: admin / empty"
curl -s "$JF_HOST/Users/AuthenticateByName" -X POST \
  -H "Content-Type: application/json" \
  -d '{"Username":"admin","Pw":""}' 2>&1
echo ""

# Test 3: rafa / maniako4.20
echo "Test 3: rafa / maniako4.20"
curl -s "$JF_HOST/Users/AuthenticateByName" -X POST \
  -H "Content-Type: application/json" \
  -d '{"Username":"rafa","Pw":"maniako4.20"}' 2>&1
echo ""

# Test 4: rafad / maniako4.20
echo "Test 4: rafad / maniako4.20"
curl -s "$JF_HOST/Users/AuthenticateByName" -X POST \
  -H "Content-Type: application/json" \
  -d '{"Username":"rafad","Pw":"maniako4.20"}' 2>&1
echo ""
