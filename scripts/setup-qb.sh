#!/bin/bash
COOKIE="/tmp/qb_cookies.txt"
curl -s -c "$COOKIE" -b "$COOKIE" --header 'Referer: http://localhost:8080' --data 'username=admin&password=admin123' http://localhost:8080/api/v2/auth/login
curl -s -c "$COOKIE" -b "$COOKIE" --header 'Referer: http://localhost:8080' --data 'json={"save_path":"/downloads/torrents/","temp_path":"/downloads/torrents/incomplete"}' http://localhost:8080/api/v2/app/setPreferences
echo "qBittorrent configured"
