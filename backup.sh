#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_ROOT="${PROJECT_ROOT}/backups"
TIMESTAMP="$(date +%Y%m%d_%H%M%S)"
BACKUP_PATH="${BACKUP_ROOT}/${TIMESTAMP}"
RETENTION_DAYS=7
SERVICES=(openhab influxdb grafana mosquitto)

if [[ -f "${PROJECT_ROOT}/.env" ]]; then
  set -a
  # shellcheck disable=SC1091
  source "${PROJECT_ROOT}/.env"
  set +a
  RETENTION_DAYS="${BACKUP_RETENTION_DAYS:-7}"
fi

mkdir -p "${BACKUP_PATH}"
cd "${PROJECT_ROOT}"

cleanup() {
  docker compose start "${SERVICES[@]}" >/dev/null 2>&1 || true
}

trap cleanup EXIT

echo "[backup] stopping services for consistent snapshot"
docker compose stop "${SERVICES[@]}" >/dev/null

echo "[backup] archiving OpenHAB configuration and data"
tar -czf "${BACKUP_PATH}/openhab-conf.tar.gz" openhab/conf
tar -czf "${BACKUP_PATH}/openhab-userdata.tar.gz" openhab/userdata
tar -czf "${BACKUP_PATH}/openhab-addons.tar.gz" openhab/addons

echo "[backup] archiving persistence services"
tar -czf "${BACKUP_PATH}/influxdb-data.tar.gz" influxdb/data
tar -czf "${BACKUP_PATH}/grafana-data.tar.gz" grafana/data
tar -czf "${BACKUP_PATH}/mosquitto-config.tar.gz" mosquitto/config
tar -czf "${BACKUP_PATH}/mosquitto-data.tar.gz" mosquitto/data

cat > "${BACKUP_PATH}/manifest.txt" <<EOF
timestamp=${TIMESTAMP}
created_at=$(date -Iseconds)
retention_days=${RETENTION_DAYS}
compose_project=${COMPOSE_PROJECT_NAME:-openhab_automation_lab}
EOF

find "${BACKUP_ROOT}" -mindepth 1 -maxdepth 1 -type d -mtime +"${RETENTION_DAYS}" -exec rm -rf {} +

echo "[backup] backup created at ${BACKUP_PATH}"