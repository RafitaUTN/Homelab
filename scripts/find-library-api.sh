#!/usr/bin/env bash
# Find library enable API
curl -s "http://172.20.0.94:5055/_next/static/chunks/33653-01b2b4442bf29895.js" 2>&1 | grep -oP 'library[^;]+' | head -20
echo "==="
curl -s "http://172.20.0.94:5055/_next/static/chunks/51451-437983e547e579d6.js" 2>&1 | grep -oP 'library[^;]+' | head -20
echo "==="
curl -s "http://172.20.0.94:5055/_next/static/chunks/pages/setup-13a20a98392f14a9.js" 2>&1 | grep -oP 'library[^;}{]+' | head -20
