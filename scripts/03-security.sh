#!/usr/bin/env bash
# ------------------------------------------------------------------
# 03-security.sh - Security hardening
#   - Configures UFW firewall
#   - Hardens SSH configuration
#   - Prepares Fail2ban (config file only, not enabled)
#   - Ensures no root password login
# ------------------------------------------------------------------
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive
LOG="/var/log/homelab-setup.log"

echo "[$(date +'%H:%M:%S')] Configuring security..." | tee -a "$LOG"

# ------------------------------------------------------------------
# UFW - Uncomplicated Firewall
# Policy: deny incoming, allow outgoing
# ------------------------------------------------------------------
ufw default deny incoming >> "$LOG" 2>&1
ufw default allow outgoing >> "$LOG" 2>&1

# Allow SSH from LAN
ufw allow from 192.168.10.0/24 to any port 22 proto tcp comment 'SSH from LAN' >> "$LOG" 2>&1

# Allow SSH from Vagrant NAT network (for provisioning)
ufw allow from 10.0.2.0/24 to any port 22 proto tcp comment 'SSH from Vagrant NAT' >> "$LOG" 2>&1

# Docker services ports (only from LAN)
# Portainer HTTPS
ufw allow from 192.168.10.0/24 to any port 9443 proto tcp comment 'Portainer HTTPS' >> "$LOG" 2>&1
# AdGuard Home web
ufw allow from 192.168.10.0/24 to any port 8080 proto tcp comment 'AdGuard Home Web' >> "$LOG" 2>&1
# AdGuard Home DNS (TCP)
ufw allow from 192.168.10.0/24 to any port 53 proto tcp comment 'AdGuard DNS TCP' >> "$LOG" 2>&1
# AdGuard Home DNS (UDP)
ufw allow from 192.168.10.0/24 to any port 53 proto udp comment 'AdGuard DNS UDP' >> "$LOG" 2>&1
# AdGuard Home DNS-over-TLS
ufw allow from 192.168.10.0/24 to any port 853 proto tcp comment 'AdGuard DoT' >> "$LOG" 2>&1
# AdGuard Home DHCP (optional)
ufw allow from 192.168.10.0/24 to any port 67 proto udp comment 'AdGuard DHCP' >> "$LOG" 2>&1
# Grafana
ufw allow from 192.168.10.0/24 to any port 3000 proto tcp comment 'Grafana' >> "$LOG" 2>&1
# Uptime Kuma
ufw allow from 192.168.10.0/24 to any port 3001 proto tcp comment 'Uptime Kuma' >> "$LOG" 2>&1
# Nginx Proxy Manager - HTTP (redirect to HTTPS)
ufw allow from 192.168.10.0/24 to any port 80 proto tcp comment 'NPM HTTP' >> "$LOG" 2>&1
# Nginx Proxy Manager - HTTPS
ufw allow from 192.168.10.0/24 to any port 443 proto tcp comment 'NPM HTTPS' >> "$LOG" 2>&1
# Nginx Proxy Manager - Admin UI
ufw allow from 192.168.10.0/24 to any port 81 proto tcp comment 'NPM Admin' >> "$LOG" 2>&1
# Homepage dashboard
ufw allow from 192.168.10.0/24 to any port 3002 proto tcp comment 'Homepage' >> "$LOG" 2>&1
# Threadfin IPTV proxy
ufw allow from 192.168.10.0/24 to any port 34400 proto tcp comment 'Threadfin' >> "$LOG" 2>&1
# Jellyfin media server
ufw allow from 192.168.10.0/24 to any port 8096 proto tcp comment 'Jellyfin HTTP' >> "$LOG" 2>&1
ufw allow from 192.168.10.0/24 to any port 8920 proto tcp comment 'Jellyfin HTTPS' >> "$LOG" 2>&1
# WireGuard (UDP) - commented by default; uncomment when port is forwarded on router
# ufw allow from any to any port 51820 proto udp comment 'WireGuard' >> "$LOG" 2>&1

# Allow Docker's internal networks
ufw allow from 172.17.0.0/16 comment 'Docker default bridge' >> "$LOG" 2>&1
ufw allow from 172.20.0.0/16 comment 'Docker homelab-net' >> "$LOG" 2>&1

# Change UFW default forward policy to ACCEPT (required by Docker)
sed -i 's/DEFAULT_FORWARD_POLICY="DROP"/DEFAULT_FORWARD_POLICY="ACCEPT"/' /etc/default/ufw

# Enable UFW (non-interactive)
ufw --force enable >> "$LOG" 2>&1
echo "[$(date +'%H:%M:%S')] UFW enabled with rules for LAN 192.168.10.0/24" | tee -a "$LOG"

# ------------------------------------------------------------------
# SSH Hardening
# ------------------------------------------------------------------
SSHD_CONFIG="/etc/ssh/sshd_config.d/99-homelab.conf"
cat > "$SSHD_CONFIG" << 'SSHEOF'
# Managed by homelab provisioning
# Security hardening for SSH

# Disable root login via SSH
PermitRootLogin no

# Disable password authentication (key-based only)
PasswordAuthentication no
ChallengeResponseAuthentication no
UsePAM no

# Use only key-based authentication
PubkeyAuthentication yes
AuthorizedKeysFile .ssh/authorized_keys

# Restrict key exchange, ciphers, and MACs
KexAlgorithms curve25519-sha256@libssh.org,diffie-hellman-group-exchange-sha256
Ciphers chacha20-poly1305@openssh.com,aes256-gcm@openssh.com,aes128-gcm@openssh.com
MACs hmac-sha2-256-etm@openssh.com,hmac-sha2-512-etm@openssh.com

# Reduce login grace time and retries
LoginGraceTime 60
MaxAuthTries 3
MaxSessions 10

# Disable X11 forwarding
X11Forwarding no

# Allow only vagrant user and specific users
AllowUsers vagrant
SSHEOF

# Apply permissions
chmod 600 "$SSHD_CONFIG"

# Ensure SSH privilege separation directory exists
mkdir -p /run/sshd

# Verify SSH config is valid (use sudo for permission to read all configs)
if sudo sshd -t 2>&1; then
    systemctl restart ssh >> "$LOG" 2>&1
    echo "[$(date +'%H:%M:%S')] SSH hardened successfully" | tee -a "$LOG"
else
    echo "[$(date +'%H:%M:%S')] ERROR: Invalid SSH configuration. Removing custom config." | tee -a "$LOG"
    rm -f "$SSHD_CONFIG"
    systemctl restart ssh >> "$LOG" 2>&1
fi

# ------------------------------------------------------------------
# Fail2ban - Prepare configuration (jail enabled but not fully tuned)
# ------------------------------------------------------------------
cat > /etc/fail2ban/jail.local << 'FAIL2BANEOF'
[DEFAULT]
# Ban hosts for 1 hour
bantime = 1h
# Find failures within last 10 minutes
findtime = 10m
# Max 3 retries before ban
maxretry = 3
# Ignore internal networks
ignoreip = 127.0.0.1/8 ::1 192.168.10.0/24 10.0.2.0/24

[sshd]
enabled = true
port = ssh
logpath = %(sshd_log)s
backend = %(sshd_backend)s
FAIL2BANEOF

systemctl enable fail2ban >> "$LOG" 2>&1
systemctl start fail2ban >> "$LOG" 2>&1
echo "[$(date +'%H:%M:%S')] Fail2ban configured and started" | tee -a "$LOG"

echo "[$(date +'%H:%M:%S')] Security configuration complete." | tee -a "$LOG"
