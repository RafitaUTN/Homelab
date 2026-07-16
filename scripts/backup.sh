#!/usr/bin/env bash
# ------------------------------------------------------------------
# backup.sh - Backup all homelab volumes and configurations
#   Usage: sudo ./scripts/backup.sh
#   Creates timestamped backups in the backups/ directory
# ------------------------------------------------------------------
set -euo pipefail

HOMELAB_DIR="/opt/homelab"
BACKUP_DIR="$HOMELAB_DIR/backups"
DATE=$(date +"%Y%m%d-%H%M%S")
BACKUP_FILE="$BACKUP_DIR/homelab-backup-$DATE.tar.gz"
LOG_FILE="$BACKUP_DIR/backup-$DATE.log"

echo "[$(date +'%H:%M:%S')] Starting homelab backup..." | tee "$LOG_FILE"

# Ensure backup directory exists
mkdir -p "$BACKUP_DIR"

# Stop containers to ensure data consistency
echo "[$(date +'%H:%M:%S')] Stopping containers..." | tee -a "$LOG_FILE"
cd "$HOMELAB_DIR"
docker compose stop >> "$LOG_FILE" 2>&1

# Create backup archive
echo "[$(date +'%H:%M:%S')] Creating backup archive..." | tee -a "$LOG_FILE"
tar czf "$BACKUP_FILE" \
    --exclude="backups" \
    --exclude="logs" \
    -C "$HOMELAB_DIR" \
    volumes/ \
    configs/ \
    docker-compose.yml \
    .env \
    2>> "$LOG_FILE"

# Restart containers
echo "[$(date +'%H:%M:%S')] Restarting containers..." | tee -a "$LOG_FILE"
docker compose up -d >> "$LOG_FILE" 2>&1

# Verify backup
if [ -f "$BACKUP_FILE" ]; then
    SIZE=$(du -h "$BACKUP_FILE" | cut -f1)
    echo "[$(date +'%H:%M:%S')] Backup complete: $BACKUP_FILE ($SIZE)" | tee -a "$LOG_FILE"

    # Keep only last 7 backups
    echo "[$(date +'%H:%M:%S')] Cleaning old backups (keeping last 7)..." | tee -a "$LOG_FILE"
    ls -t "$BACKUP_DIR"/homelab-backup-*.tar.gz 2>/dev/null | tail -n +8 | xargs -r rm -f
else
    echo "[$(date +'%H:%M:%S')] ERROR: Backup failed!" | tee -a "$LOG_FILE"
    exit 1
fi

echo "[$(date +'%H:%M:%S')] Backup finished successfully." | tee -a "$LOG_FILE"
