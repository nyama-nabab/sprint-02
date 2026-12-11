#!/bin/bash
set -euo pipefail

DEST="/srv/sauvegardes/$(/usr/bin/date +%Y-%m-%d)"
/usr/bin/mkdir -p "$DEST"
/usr/bin/tar -czf "$DEST/backup-sonagri.tar.gz" /srv/sonagri /etc
echo "[$(/usr/bin/date '+%Y-%m-%d %H:%M:%S')] Sauvegarde réussie dans $DEST/backup-sonagri.tar.gz"
