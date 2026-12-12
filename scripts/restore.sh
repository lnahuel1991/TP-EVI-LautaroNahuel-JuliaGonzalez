#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

export MSYS_NO_PATHCONV=1
HOST_PWD="$(pwd -W 2>/dev/null || pwd)"

BACKUP_DIR="backups"
SQL_FILE="$BACKUP_DIR/backup.sql"
CONF_ARCHIVE="$BACKUP_DIR/bookstack_config.tar.gz"

if [ ! -f .env ]; then
  echo "Error: no se encontró .env en la raíz del proyecto." >&2
  exit 1
fi

if [ ! -s "$SQL_FILE" ] || [ ! -s "$CONF_ARCHIVE" ]; then
  echo "Error: faltan $SQL_FILE o $CONF_ARCHIVE." >&2
  exit 1
fi

set -a
# shellcheck disable=SC1091
source .env
set +a

echo "[1/6] Eliminando contenedores y volúmenes actuales (simulación de pérdida total)..."
docker compose down -v

SECONDS=0

echo "[2/6] Creando redes y volúmenes vacíos..."
docker compose up --no-start

VOLUME_NAME=$(docker volume ls --filter "name=bookstack_config" --format '{{.Name}}' | head -n1)
if [ -z "$VOLUME_NAME" ]; then
  echo "Error: no se encontró el volumen bookstack_config tras crear el stack." >&2
  exit 1
fi

echo "[3/6] Restaurando archivos y configuración en $VOLUME_NAME..."
docker run --rm \
  -v "${VOLUME_NAME}:/data" \
  -v "${HOST_PWD}/${BACKUP_DIR}:/backup:ro" \
  alpine tar xzf /backup/bookstack_config.tar.gz -C /data

echo "[4/6] Iniciando MySQL y esperando healthcheck..."
docker compose up -d --wait db

echo "[5/6] Importando base de datos MySQL..."
docker compose exec -T db mysql -u"$MYSQL_USER" -p"$MYSQL_PASSWORD" "$MYSQL_DATABASE" < "$SQL_FILE"
docker compose exec -T db mysql -u"$MYSQL_USER" -p"$MYSQL_PASSWORD" "$MYSQL_DATABASE" \
  -e "SELECT id, type, name FROM entities;"

echo "[6/6] Levantando todos los servicios y esperando healthchecks..."
docker compose up -d --wait

if docker compose logs bookstack 2>&1 | grep -q "Address family not supported"; then
  echo "Detectado host sin IPv6: ajustando Nginx interno de BookStack..."
  docker compose exec bookstack sed -i '/listen \[::\]/d' /config/nginx/site-confs/default.conf
  docker compose restart bookstack
fi

echo "Recuperación completa en $SECONDS segundos."
docker compose ps
