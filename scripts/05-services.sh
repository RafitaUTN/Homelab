#!/usr/bin/env bash
# ------------------------------------------------------------------
# 05-services.sh - Deploy Docker Compose services
#   - Creates homelab directory structure
#   - Copies docker-compose.yml, .env, and configs from /vagrant
#   - Creates Docker network
#   - Deploys all containers
# ------------------------------------------------------------------
set -euo pipefail

LOG="/tmp/homelab-services.log"
HOMELAB_DIR="/opt/homelab"

echo "[$(date +'%H:%M:%S')] Deploying Docker services..." | tee -a "$LOG"

# ------------------------------------------------------------------
# Create homelab directories
# ------------------------------------------------------------------
sudo mkdir -p "$HOMELAB_DIR"
sudo mkdir -p "$HOMELAB_DIR/configs/adguard"
sudo mkdir -p "$HOMELAB_DIR/configs/grafana"
sudo mkdir -p "$HOMELAB_DIR/configs/wireguard"
sudo mkdir -p "$HOMELAB_DIR/configs/portainer"
sudo mkdir -p "$HOMELAB_DIR/configs/uptime-kuma"
sudo mkdir -p "$HOMELAB_DIR/configs/homepage/logs"
sudo mkdir -p "$HOMELAB_DIR/volumes/adguard/work"
sudo mkdir -p "$HOMELAB_DIR/volumes/adguard/conf"
sudo mkdir -p "$HOMELAB_DIR/volumes/grafana"
sudo mkdir -p "$HOMELAB_DIR/volumes/wireguard"
sudo mkdir -p "$HOMELAB_DIR/volumes/portainer"
sudo mkdir -p "$HOMELAB_DIR/volumes/uptime-kuma"
sudo mkdir -p "$HOMELAB_DIR/volumes/nginx-proxy-manager/data"
sudo mkdir -p "$HOMELAB_DIR/volumes/nginx-proxy-manager/letsencrypt"
sudo mkdir -p "$HOMELAB_DIR/volumes/threadfin"
sudo mkdir -p "$HOMELAB_DIR/volumes/jellyfin/config"
sudo mkdir -p "$HOMELAB_DIR/volumes/jellyfin/cache"
sudo mkdir -p "$HOMELAB_DIR/volumes/jellyfin/media"
sudo mkdir -p "$HOMELAB_DIR/volumes/downloads"
sudo mkdir -p "$HOMELAB_DIR/volumes/qbittorrent/config"
sudo mkdir -p "$HOMELAB_DIR/volumes/radarr"
sudo mkdir -p "$HOMELAB_DIR/volumes/sonarr"
sudo mkdir -p "$HOMELAB_DIR/volumes/prowlarr"
sudo mkdir -p "$HOMELAB_DIR/volumes/jellyseerr"
sudo mkdir -p "$HOMELAB_DIR/logs"
sudo mkdir -p "$HOMELAB_DIR/backups"

# ------------------------------------------------------------------
# Copy compose and env files from Vagrant synced folder
# ------------------------------------------------------------------
if [ -d "/vagrant" ]; then
    sudo cp /vagrant/docker-compose.yml "$HOMELAB_DIR/"
    sudo cp /vagrant/.env "$HOMELAB_DIR/"

    # Copy all config files recursively
    sudo cp -r /vagrant/configs/* "$HOMELAB_DIR/configs/"

    echo "[$(date +'%H:%M:%S')] Files copied from /vagrant" | tee -a "$LOG"
else
    echo "[$(date +'%H:%M:%S')] WARNING: /vagrant not found. Using existing files in $HOMELAB_DIR." | tee -a "$LOG"
fi

# ------------------------------------------------------------------
# Set ownership
# ------------------------------------------------------------------
sudo chown -R vagrant:vagrant "$HOMELAB_DIR"

# ------------------------------------------------------------------
# Create Docker network for homelab services
# ------------------------------------------------------------------
sudo docker network inspect homelab-net >/dev/null 2>&1 || \
    sudo docker network create \
        --driver bridge \
        --subnet 172.20.0.0/16 \
        --gateway 172.20.0.1 \
        --label "project=homelab" \
        homelab-net

echo "[$(date +'%H:%M:%S')] Docker network 'homelab-net' created" | tee -a "$LOG"

# ------------------------------------------------------------------
# Deploy containers
# ------------------------------------------------------------------
cd "$HOMELAB_DIR"

# Load .env if it exists
if [ -f .env ]; then
    set -a
    source .env
    set +a
fi

# Stop and remove existing containers to avoid conflicts
sudo docker compose down >> "$LOG" 2>&1

sudo docker compose pull >> "$LOG" 2>&1
sudo docker compose up -d --remove-orphans >> "$LOG" 2>&1

echo "[$(date +'%H:%M:%S')] Containers deployed:" | tee -a "$LOG"
sudo docker compose ps --format "table {{.Name}}\t{{.Status}}\t{{.Ports}}" | tee -a "$LOG"

# ------------------------------------------------------------------
# Wait for services to be healthy
# ------------------------------------------------------------------
echo "[$(date +'%H:%M:%S')] Waiting for services to be ready..." | tee -a "$LOG"
sleep 10

# Check health status
for i in $(seq 1 12); do
    ALL_HEALTHY=true
    while IFS= read -r line; do
        name=$(echo "$line" | awk '{print $1}')
        status=$(echo "$line" | awk '{print $2}')
        if [ "$status" != "healthy" ] && [ "$status" != "running" ]; then
            # Some containers use "running" instead of "healthy" if no healthcheck
            if [ "$status" != "running" ]; then
                ALL_HEALTHY=false
            fi
        fi
    done < <(sudo docker ps --format "{{.Names}} {{.Status}}")
    if [ "$ALL_HEALTHY" = true ]; then
        break
    fi
    echo "[$(date +'%H:%M:%S')] Waiting... ($i/12)" | tee -a "$LOG"
    sleep 5
done

sudo docker ps --format "table {{.Names}}\t{{.Status}}" | tee -a "$LOG"

echo "[$(date +'%H:%M:%S')] Service deployment complete." | tee -a "$LOG"
