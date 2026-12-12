#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

if [ ! -f .env ]; then
  echo "Error: no se encontró .env en la raíz del proyecto." >&2
  exit 1
fi

set -a
# shellcheck disable=SC1091
source .env
set +a

export MSYS_NO_PATHCONV=1
HOST_PWD="$(pwd -W 2>/dev/null || pwd)"

BACKUP_DIR="backups"
mkdir -p "$BACKUP_DIR"

VOLUME_NAME=$(docker volume ls --filter "name=bookstack_config" --format '{{.Name}}' | head -n1)
if [ -z "$VOLUME_NAME" ]; then
  echo "Error: no se encontró el volumen bookstack_config." >&2
  exit 1
fi

echo "[1/2] Respaldando base de datos MySQL ($MYSQL_DATABASE)..."
docker compose exec -T db mysqldump --no-tablespaces \
  -u"$MYSQL_USER" -p"$MYSQL_PASSWORD" "$MYSQL_DATABASE" > "$BACKUP_DIR/backup.sql"

echo "[2/2] Respaldando volumen de BookStack ($VOLUME_NAME)..."
docker run --rm \
  -v "${VOLUME_NAME}:/data:ro" \
  -v "${HOST_PWD}/${BACKUP_DIR}:/backup" \
  alpine tar czf /backup/bookstack_config.tar.gz -C /data .

if [ ! -s "$BACKUP_DIR/backup.sql" ] || [ ! -s "$BACKUP_DIR/bookstack_config.tar.gz" ]; then
  echo "Error: alguno de los archivos de respaldo quedó vacío." >&2
  exit 1
fi

echo "Respaldo completado:"
ls -lh "$BACKUP_DIR/backup.sql" "$BACKUP_DIR/bookstack_config.tar.gz"
