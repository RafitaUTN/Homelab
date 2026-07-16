#!/usr/bin/env bash
# ------------------------------------------------------------------
# 04-docker.sh - Docker Engine + Docker Compose Plugin + Buildx
#   - Installs from official Docker repository
#   - Configures vagrant user to run without sudo
#   - Installs Docker Compose Plugin (docker compose v2)
#   - Installs Buildx plugin
# ------------------------------------------------------------------
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive
LOG="/var/log/homelab-setup.log"

echo "[$(date +'%H:%M:%S')] Installing Docker..." | tee -a "$LOG"

# ------------------------------------------------------------------
# Remove old or unofficial packages
# ------------------------------------------------------------------
for pkg in docker.io docker-doc docker-compose docker-compose-v2 podman-docker containerd runc; do
    apt-get remove -y "$pkg" 2>/dev/null || true
done

# ------------------------------------------------------------------
# Set up Docker's official apt repository
# ------------------------------------------------------------------
install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
chmod a+r /etc/apt/keyrings/docker.asc

# Add repository (for noble 24.04)
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu noble stable" > /etc/apt/sources.list.d/docker.list

apt-get update -qq >> "$LOG" 2>&1

# ------------------------------------------------------------------
# Install Docker Engine, CLI, containerd, and plugins
# ------------------------------------------------------------------
apt-get install -y -qq \
    docker-ce \
    docker-ce-cli \
    containerd.io \
    docker-buildx-plugin \
    docker-compose-plugin \
    >> "$LOG" 2>&1

echo "[$(date +'%H:%M:%S')] Docker packages installed" | tee -a "$LOG"

# ------------------------------------------------------------------
# Configure Docker daemon for better performance and logging
# ------------------------------------------------------------------
mkdir -p /etc/docker
cat > /etc/docker/daemon.json << 'DOCKEREOF'
{
  "exec-opts": ["native.cgroupdriver=systemd"],
  "log-driver": "json-file",
  "log-opts": {
    "max-size": "10m",
    "max-file": "3"
  },
  "storage-driver": "overlay2",
  "ipv6": false,
  "experimental": false,
  "live-restore": true
}
DOCKEREOF

# ------------------------------------------------------------------
# Fix Go DNS resolver for Docker daemon (VirtualBox NAT workaround)
# Docker's Go DNS resolver uses raw UDP with EDNS0, causing
# fragmentation issues on VirtualBox NAT. Force cgo/libc resolver.
# ------------------------------------------------------------------
mkdir -p /etc/systemd/system/docker.service.d
cat > /etc/systemd/system/docker.service.d/env.conf << 'DNSFIX'
[Service]
Environment=GODEBUG=netdns=cgo
DNSFIX

# ------------------------------------------------------------------
# Enable and start Docker
# ------------------------------------------------------------------
systemctl daemon-reload
systemctl enable docker >> "$LOG" 2>&1
systemctl start docker >> "$LOG" 2>&1

# ------------------------------------------------------------------
# Add vagrant user to docker group (no sudo needed)
# ------------------------------------------------------------------
usermod -aG docker vagrant
echo "[$(date +'%H:%M:%S')] User 'vagrant' added to docker group" | tee -a "$LOG"

# ------------------------------------------------------------------
# Verify installation
# ------------------------------------------------------------------
docker --version >> "$LOG" 2>&1
docker compose version >> "$LOG" 2>&1
docker buildx version >> "$LOG" 2>&1

echo "[$(date +'%H:%M:%S')] Docker installation complete." | tee -a "$LOG"
