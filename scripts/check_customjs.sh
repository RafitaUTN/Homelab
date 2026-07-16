#!/bin/bash
grep -o 'href="/api/config/custom[^"]*"' /tmp/response.html
echo "---script---"
grep -o 'src="/api/config/custom[^"]*"' /tmp/response.html
echo "---done---"
