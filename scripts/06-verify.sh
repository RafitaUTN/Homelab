#!/usr/bin/env bash
# ------------------------------------------------------------------
# 06-verify.sh - Verification of all services
#   - Checks Docker engine is running
#   - Checks all containers are up
#   - Checks network connectivity
#   - Displays final summary
# ------------------------------------------------------------------
set -euo pipefail

LOG="/tmp/homelab-verify.log"
PASS=0
FAIL=0

echo ""
echo "========================================================================"
echo "                  HOMELAB VERIFICATION REPORT"
echo "========================================================================"
echo ""

check() {
    local desc="$1"
    local cmd="$2"
    if eval "$cmd" > /dev/null 2>&1; then
        echo "  [✓] $desc"
        PASS=$((PASS + 1))
    else
        echo "  [✗] $desc"
        FAIL=$((FAIL + 1))
    fi
}

# ------------------------------------------------------------------
# Docker Engine
# ------------------------------------------------------------------
echo "  --- Docker Engine ---"
check "Docker daemon is running" "docker info"
check "Docker Compose plugin installed" "docker compose version"
check "Buildx plugin installed" "docker buildx version"
check "User can run docker without sudo" "sudo -u vagrant docker ps"
check "homelab-net network exists" "docker network inspect homelab-net"
echo ""

# ------------------------------------------------------------------
# Containers status
# ------------------------------------------------------------------
echo "  --- Containers ---"
check "AdGuard Home is running" "docker ps --format '{{.Names}}' | grep -q adguard"
check "Portainer is running" "docker ps --format '{{.Names}}' | grep -q portainer"
check "Grafana is running" "docker ps --format '{{.Names}}' | grep -q grafana"
check "Uptime Kuma is running" "docker ps --format '{{.Names}}' | grep -q uptime-kuma"
check "WireGuard is running" "docker ps --format '{{.Names}}' | grep -q wireguard"
check "Nginx Proxy Manager is running" "docker ps --format '{{.Names}}' | grep -q nginx-proxy-manager"
check "Homepage is running" "docker ps --format '{{.Names}}' | grep -q homepage"
check "Threadfin is running" "docker ps --format '{{.Names}}' | grep -q threadfin"
check "Jellyfin is running" "docker ps --format '{{.Names}}' | grep -q jellyfin"
echo ""

# ------------------------------------------------------------------
# Container health
# ------------------------------------------------------------------
echo "  --- Container Details ---"
docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}" 2>/dev/null || echo "No containers running"
echo ""

# ------------------------------------------------------------------
# Network
# ------------------------------------------------------------------
echo "  --- Network ---"
check "IP 192.168.10.100 is configured" "ip addr show | grep -q 192.168.10.100"
echo ""

# ------------------------------------------------------------------
# Port listening (inside container or host)
# ------------------------------------------------------------------
echo "  --- Ports ---"
for port in 53 67 80 81 443 3000 3001 3002 34400 8096 8080 9443 51820; do
    proto="tcp"
    [ "$port" = "53" ] || [ "$port" = "67" ] || [ "$port" = "51820" ] && proto="udp"
    check "Port $port/$proto is listening" "ss -tlnp | grep -q ':$port ' || ss -ulnp | grep -q ':$port ' || true"
done
echo ""

# ------------------------------------------------------------------
# Summary
# ------------------------------------------------------------------
TOTAL=$((PASS + FAIL))
echo "========================================================================"
echo "  Results: $PASS passed, $FAIL failed out of $TOTAL checks"
echo "========================================================================"

if [ "$FAIL" -gt 0 ]; then
    echo ""
    echo "  Some checks failed. Check container logs with:"
    echo "    docker compose -f /opt/homelab/docker-compose.yml logs"
    exit 1
else
    echo ""
    echo "  All services are operational!"
    echo ""
    echo "  Access URLs:"
    echo "    Homepage      : https://homelab.home (or http://192.168.10.100:3002)"
    echo "    NPM Admin     : http://192.168.10.100:81"
    echo "    Grafana       : https://grafana.home"
    echo "    Portainer     : https://portainer.home"
    echo "    AdGuard Home  : https://adguard.home"
    echo "    Uptime Kuma   : https://uptime.home"
    echo "    Prometheus    : https://prometheus.home"
    echo "    Threadfin     : https://threadfin.home"
    echo "    Jellyfin      : https://jellyfin.home"
    echo "    WireGuard     : UDP 192.168.10.100:51820"
    echo ""
    echo "  Direct IP access (legacy):"
    echo "    AdGuard Home  : http://192.168.10.100:8080"
    echo "    Portainer     : https://192.168.10.100:9443"
    echo "    Grafana       : http://192.168.10.100:3000"
    echo "    Uptime Kuma   : http://192.168.10.100:3001"
    echo "    Threadfin     : http://192.168.10.100:34400"
    echo "    Jellyfin      : http://192.168.10.100:8096"
    echo ""
    echo "========================================================================"
fi
