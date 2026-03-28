#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [[ $# -ne 1 ]]; then
  echo "Usage: ./restore.sh <backup-folder-name-or-path>"
  exit 1
fi

REQUESTED_BACKUP="$1"
if [[ -d "${REQUESTED_BACKUP}" ]]; then
  BACKUP_PATH="$(cd "${REQUESTED_BACKUP}" && pwd)"
else
  BACKUP_PATH="${PROJECT_ROOT}/backups/${REQUESTED_BACKUP}"
fi

if [[ ! -d "${BACKUP_PATH}" ]]; then
  echo "Backup not found: ${REQUESTED_BACKUP}"
  exit 1
fi

cd "${PROJECT_ROOT}"

echo "[restore] stopping stack"
docker compose down >/dev/null

echo "[restore] cleaning current state"
rm -rf openhab/conf openhab/userdata openhab/addons
rm -rf influxdb/data grafana/data mosquitto/config mosquitto/data

mkdir -p openhab/conf openhab/userdata openhab/addons
mkdir -p influxdb/data grafana/data mosquitto/config mosquitto/data

echo "[restore] extracting backup archives"
tar -xzf "${BACKUP_PATH}/openhab-conf.tar.gz" -C "${PROJECT_ROOT}"
tar -xzf "${BACKUP_PATH}/openhab-userdata.tar.gz" -C "${PROJECT_ROOT}"
tar -xzf "${BACKUP_PATH}/openhab-addons.tar.gz" -C "${PROJECT_ROOT}"
tar -xzf "${BACKUP_PATH}/influxdb-data.tar.gz" -C "${PROJECT_ROOT}"
tar -xzf "${BACKUP_PATH}/grafana-data.tar.gz" -C "${PROJECT_ROOT}"
tar -xzf "${BACKUP_PATH}/mosquitto-config.tar.gz" -C "${PROJECT_ROOT}"
tar -xzf "${BACKUP_PATH}/mosquitto-data.tar.gz" -C "${PROJECT_ROOT}"

echo "[restore] starting stack"
docker compose up -d
echo "[restore] restore completed from ${BACKUP_PATH}"