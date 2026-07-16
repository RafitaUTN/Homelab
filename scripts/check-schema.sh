#!/usr/bin/env bash
sqlite3 /opt/homelab/volumes/nginx-proxy-manager/data/database.sqlite ".schema proxy_host"
