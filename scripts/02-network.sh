#!/usr/bin/env bash
# ------------------------------------------------------------------
# 02-network.sh - Network configuration via Netplan
#   - Disables NetworkManager (not used; systemd-networkd is default)
#   - Identifies NAT and Bridged interfaces
#   - Sets static IP 192.168.10.100/24 on bridged interface
#   - Keeps NAT interface as DHCP for internet access
# ------------------------------------------------------------------
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive
LOG="/var/log/homelab-setup.log"

echo "[$(date +'%H:%M:%S')] Configuring network..." | tee -a "$LOG"

# ------------------------------------------------------------------
# Identify interfaces
# VirtualBox adapter ordering:
#   Adapter 1 (NAT)       → enp0s3 (or ens3, eth0)
#   Adapter 2 (Bridged)   → enp0s8 (or ens4, eth1)
# ------------------------------------------------------------------
NAT_IFACE=""
BRIDGED_IFACE=""

for candidate_nat in enp0s3 ens3 eth0; do
    if [ -d "/sys/class/net/$candidate_nat" ]; then
        NAT_IFACE="$candidate_nat"
        break
    fi
done

for candidate_br in enp0s8 ens4 eth1 enp0s9 eth2; do
    if [ -d "/sys/class/net/$candidate_br" ]; then
        BRIDGED_IFACE="$candidate_br"
        break
    fi
done

echo "[$(date +'%H:%M:%S')] NAT interface: ${NAT_IFACE:-NOT FOUND}" | tee -a "$LOG"
echo "[$(date +'%H:%M:%S')] Bridged interface: ${BRIDGED_IFACE:-NOT FOUND}" | tee -a "$LOG"

# ------------------------------------------------------------------
# If we only found one interface, use it for both roles
# ------------------------------------------------------------------
if [ -n "$NAT_IFACE" ] && [ -z "$BRIDGED_IFACE" ]; then
    BRIDGED_IFACE="$NAT_IFACE"
    echo "[$(date +'%H:%M:%S')] Only one interface found. Using $NAT_IFACE for both NAT and static IP." | tee -a "$LOG"
fi

# ------------------------------------------------------------------
# Write Netplan configuration
# ------------------------------------------------------------------
if [ -n "$BRIDGED_IFACE" ]; then
    cat > /etc/netplan/01-netcfg.yaml << NETEOF
network:
  version: 2
  renderer: networkd
  ethernets:
    $BRIDGED_IFACE:
      dhcp4: false
      addresses:
        - 192.168.10.100/24
      routes:
        - to: default
          via: 192.168.10.1
          metric: 200
      nameservers:
        addresses:
          - 192.168.10.1
        search:
          - home.lab
NETEOF

    # Keep the NAT interface with DHCP if it's different from bridged
    if [ -n "$NAT_IFACE" ] && [ "$NAT_IFACE" != "$BRIDGED_IFACE" ]; then
        # We need a second Netplan file for the NAT interface
        cat > /etc/netplan/02-nat.yaml << NETEOF2
network:
  version: 2
  renderer: networkd
  ethernets:
    $NAT_IFACE:
      dhcp4: true
NETEOF2
    fi
else
    # Fallback: configure first available interface statically
    FIRST_IFACE=$(ls /sys/class/net/ | grep -v lo | head -1)
    if [ -z "$FIRST_IFACE" ]; then
        echo "[$(date +'%H:%M:%S')] ERROR: No network interfaces found!" | tee -a "$LOG"
        exit 1
    fi
    cat > /etc/netplan/01-netcfg.yaml << NETEOF3
network:
  version: 2
  renderer: networkd
  ethernets:
    $FIRST_IFACE:
      dhcp4: false
      addresses:
        - 192.168.10.100/24
      routes:
        - to: default
          via: 192.168.10.1
          metric: 200
      nameservers:
        addresses:
          - 192.168.10.1
        search:
          - home.lab
NETEOF3
    echo "[$(date +'%H:%M:%S')] WARNING: Using $FIRST_IFACE as static (fallback)" | tee -a "$LOG"
fi

# Remove any default netplan configs
rm -f /etc/netplan/50-cloud-init.yaml /etc/netplan/99-config.yaml 2>/dev/null || true

# Apply Netplan
netplan apply >> "$LOG" 2>&1

echo "[$(date +'%H:%M:%S')] Network configuration complete." | tee -a "$LOG"
