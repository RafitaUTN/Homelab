#!/usr/bin/env bash
# ------------------------------------------------------------------
# restore.sh - Restore homelab from a backup
#   Usage: sudo ./scripts/restore.sh <backup-file>
#   Example: sudo ./scripts/restore.sh /opt/homelab/backups/homelab-backup-20250101-120000.tar.gz
# ------------------------------------------------------------------
set -euo pipefail

HOMELAB_DIR="/opt/homelab"

if [ $# -lt 1 ]; then
    echo "Usage: $0 <backup-file.tar.gz>"
    echo "Available backups:"
    ls -lh "$HOMELAB_DIR/backups/" 2>/dev/null || echo "  No backups found."
    exit 1
fi

BACKUP_FILE="$1"

if [ ! -f "$BACKUP_FILE" ]; then
    echo "ERROR: Backup file not found: $BACKUP_FILE"
    exit 1
fi

echo "[$(date +'%H:%M:%S')] Starting restore from $BACKUP_FILE..."

# Stop and remove current containers
cd "$HOMELAB_DIR"
docker compose down --volumes 2>/dev/null || true

# Remove current volumes/configs (keep backups)
echo "[$(date +'%H:%M:%S')] Removing current data..."
rm -rf "${HOMELAB_DIR:?}/volumes"
rm -rf "${HOMELAB_DIR:?}/configs"

# Extract backup
echo "[$(date +'%H:%M:%S')] Extracting backup..."
tar xzf "$BACKUP_FILE" -C "$HOMELAB_DIR"

# Restart containers
echo "[$(date +'%H:%M:%S')] Starting containers..."
docker compose up -d

echo "[$(date +'%H:%M:%S')] Restore complete."
echo "Check container status: docker compose ps"
