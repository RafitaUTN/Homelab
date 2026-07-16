#!/bin/bash
# Check if sqlite3 is available
docker exec grafana which sqlite3 2>/dev/null || echo "no-sqlite3"

# Check python3
docker exec grafana python3 -c "import sqlite3; print('python-sqlite3-ok')" 2>/dev/null || echo "no-python-sqlite3"

# Try to install sqlite
docker exec grafana sh -c "apk add sqlite" 2>/dev/null && echo "apk-ok" || echo "apk-fail"
docker exec grafana sh -c "apt-get update -qq && apt-get install -y -qq sqlite3" 2>/dev/null && echo "apt-ok" || echo "apt-fail"
