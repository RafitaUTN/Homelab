#!/usr/bin/env bash
# ------------------------------------------------------------------
# 01-system.sh - System preparation
#   - Updates packages
#   - Sets hostname
#   - Extends root filesystem with additional disk
#   - Installs base tools
# ------------------------------------------------------------------
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive
LOG="/var/log/homelab-setup.log"

echo "[$(date +'%H:%M:%S')] Starting system preparation..." | tee -a "$LOG"

# ------------------------------------------------------------------
# Hostname
# ------------------------------------------------------------------
hostnamectl set-hostname homelab
sed -i 's/127.0.0.1.*localhost/127.0.0.1 localhost homelab/' /etc/hosts

# ------------------------------------------------------------------
# Extend storage with additional disk (30 GB extra)
# Supports both LVM (standard for official Ubuntu boxes) and
# non-LVM (common for Bento boxes) layouts.
# ------------------------------------------------------------------
echo "[$(date +'%H:%M:%S')] Extending storage with additional disk..." | tee -a "$LOG"
NEW_DISK=""
for disk in /dev/sdb /dev/sdc /dev/sdd; do
    if [ -b "$disk" ] && [ ! -b "${disk}1" ] && [ "$(lsblk -ndo SIZE "$disk")" != "0" ]; then
        NEW_DISK="$disk"
        break
    fi
done

if [ -n "$NEW_DISK" ]; then
    echo "[$(date +'%H:%M:%S')] Found additional disk: $NEW_DISK" | tee -a "$LOG"
    # Create partition
    echo -e "n\np\n1\n\n\nw" | fdisk "$NEW_DISK" > /dev/null 2>&1
    PART="${NEW_DISK}1"

    # Check if LVM is in use
    if command -v vgs &>/dev/null && vgs --noheadings -o vg_name 2>/dev/null | grep -q .; then
        # LVM path: extend volume group and root LV
        echo "[$(date +'%H:%M:%S')] LVM detected. Extending volume group..." | tee -a "$LOG"
        pvcreate "$PART" >> "$LOG" 2>&1
        VG=$(vgs --noheadings -o vg_name | tr -d ' ')
        vgextend "$VG" "$PART" >> "$LOG" 2>&1
        # Find root LV (could be root, ubuntu-lv, etc.)
        LV_ROOT=$(df / --output=source | tail -1)
        if echo "$LV_ROOT" | grep -q "^/dev/mapper/"; then
            lvextend -l +100%FREE "$LV_ROOT" >> "$LOG" 2>&1
            resize2fs "$LV_ROOT" >> "$LOG" 2>&1
            echo "[$(date +'%H:%M:%S')] Root filesystem extended via LVM" | tee -a "$LOG"
        else
            echo "[$(date +'%H:%M:%S')] WARNING: Root filesystem not on LVM. Cannot extend." | tee -a "$LOG"
        fi
    else
        # Non-LVM path: format and mount as Docker storage
        echo "[$(date +'%H:%M:%S')] No LVM detected. Formatting disk for Docker storage..." | tee -a "$LOG"
        mkfs.ext4 -F "$PART" >> "$LOG" 2>&1
        mkdir -p /mnt/docker-storage
        mount "$PART" /mnt/docker-storage >> "$LOG" 2>&1
        # Move existing Docker data if any, then bind mount
        systemctl stop docker 2>/dev/null || true
        if [ -d /var/lib/docker ] && [ "$(ls -A /var/lib/docker 2>/dev/null)" ]; then
            cp -a /var/lib/docker/* /mnt/docker-storage/ 2>/dev/null || true
        fi
        rm -rf /var/lib/docker 2>/dev/null || true
        mkdir -p /var/lib/docker
        mount --bind /mnt/docker-storage /var/lib/docker
        # Add to fstab for persistence
        UUID=$(blkid -s UUID -o value "$PART")
        echo "UUID=$UUID /mnt/docker-storage ext4 defaults 0 2" >> /etc/fstab
        echo "/mnt/docker-storage /var/lib/docker none bind 0 0" >> /etc/fstab
        echo "[$(date +'%H:%M:%S')] Additional disk mounted at /var/lib/docker" | tee -a "$LOG"
    fi
else
    echo "[$(date +'%H:%M:%S')] No additional disk found (already partitioned or not attached)." | tee -a "$LOG"
fi

# ------------------------------------------------------------------
# Base packages
# ------------------------------------------------------------------
echo "[$(date +'%H:%M:%S')] Installing base packages..." | tee -a "$LOG"
apt-get update -qq >> "$LOG" 2>&1
apt-get upgrade -y -qq >> "$LOG" 2>&1
apt-get install -y -qq \
    curl \
    wget \
    gnupg \
    ca-certificates \
    lsb-release \
    net-tools \
    jq \
    unzip \
    git \
    htop \
    vim \
    ufw \
    fail2ban \
    tree \
    iotop \
    sysstat \
    software-properties-common \
    >> "$LOG" 2>&1

# Set timezone to America/Costa_Rica
timedatectl set-timezone America/Costa_Rica 2>/dev/null || true

# ------------------------------------------------------------------
# Disable systemd-resolved to avoid port 53 conflict with AdGuard Home
# ------------------------------------------------------------------
echo "[$(date +'%H:%M:%S')] Disabling systemd-resolved..." | tee -a "$LOG"
systemctl stop systemd-resolved 2>/dev/null || true
systemctl disable systemd-resolved 2>/dev/null || true
systemctl mask systemd-resolved 2>/dev/null || true

# Point /etc/resolv.conf to a working DNS server for the host
rm -f /etc/resolv.conf
echo "nameserver 8.8.8.8" > /etc/resolv.conf
echo "nameserver 1.1.1.1" >> /etc/resolv.conf

echo "[$(date +'%H:%M:%S')] System preparation complete." | tee -a "$LOG"
