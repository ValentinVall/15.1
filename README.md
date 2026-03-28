# OpenHAB Deployment Automation Lab

Самостійний проєкт для практичної роботи 15.1, побудований навколо автоматизованого деплою OpenHAB ecosystem через Docker Compose та Ansible.

## Що реалізовано

- Multi-container stack: OpenHAB, InfluxDB, Grafana, Mosquitto.
- Persistent storage через bind mounts для конфігурації та даних.
- Custom Docker network з DNS service discovery між контейнерами.
- Health checks і restart policies для всіх сервісів.
- Bash scripts для backup і restore.
- Ansible playbook для автоматизованого розгортання і планових резервних копій через cron.
- Provisioning Grafana datasource і стартового dashboard.

## Обрана стратегія automation

У цьому варіанті використано Ansible як Configuration Management tool. Terraform свідомо не застосовується, оскільки за умовою достатньо Ansible або Terraform на вибір.

## Architecture Diagram

```mermaid
flowchart LR
    User[Browser / Operator] --> OH[OpenHAB]
    User --> GF[Grafana]
    MQTTDevices[MQTT Devices / Simulators] --> MQ[Mosquitto]
    MQ --> OH
    OH --> IFX[InfluxDB]
    GF --> IFX
    Backup[backup.sh + cron] --> BStore[(Backups)]
    Backup --> OH
    Backup --> IFX
    Backup --> GF
    Backup --> MQ
```

## Структура проєкту

```text
project/
├── docker-compose.yml
├── .env.example
├── backup.sh
├── restore.sh
├── ansible/
│   ├── group_vars/
│   ├── inventory/
│   ├── playbooks/
│   ├── requirements.yml
│   └── templates/
├── grafana/
│   ├── dashboards/
│   ├── data/
│   └── provisioning/
├── influxdb/
│   └── data/
├── mosquitto/
│   ├── config/
│   └── data/
└── openhab/
    ├── addons/
    ├── conf/
    └── userdata/
```

## Quick Start

1. Створіть конфігурацію: `cp .env.example .env`.
2. Відредагуйте `.env`, особливо `DOCKER_INFLUXDB_INIT_ADMIN_TOKEN`, паролі та порти.
3. Запустіть стек: `docker compose up -d`.
4. Перевірте стан контейнерів: `docker compose ps`.
5. Відкрийте сервіси:
   - OpenHAB: `http://localhost:8080`
   - InfluxDB: `http://localhost:8086`
   - Grafana: `http://localhost:3000`

## Ansible Deployment

1. Вкажіть хост у `ansible/inventory/hosts.ini`.
2. За потреби змініть змінні в `ansible/group_vars/all.yml`.
3. Встановіть колекції: `ansible-galaxy collection install -r ansible/requirements.yml`.
4. Запустіть деплой:

```bash
ansible-playbook -i ansible/inventory/hosts.ini ansible/playbooks/deploy.yml
```

Playbook:

- встановлює Docker Engine і Docker Compose plugin;
- копіює проєкт на target host;
- генерує `.env` із шаблону;
- піднімає стек через Docker Compose;
- налаштовує nightly backup у cron.

## Backup Procedure

Резервування виконує snapshot усіх bind-mounted даних. Для консистентності скрипт короткочасно зупиняє сервіси, архівує каталоги і повертає стек у робочий стан.

```bash
./backup.sh
```

Результат зберігається в `backups/<timestamp>/` і містить:

- OpenHAB `conf`, `userdata`, `addons`;
- InfluxDB data;
- Grafana data;
- Mosquitto `config` і `data`;
- `manifest.txt` з метаданими backup.

Ротація керується змінною `BACKUP_RETENTION_DAYS` у `.env`.

## Restore Procedure

1. Подивіться доступні snapshots у каталозі `backups/`.
2. Запустіть відновлення:

```bash
./restore.sh 20260328_020000
```

Скрипт зупиняє стек, очищає поточні дані, розпаковує snapshot і запускає сервіси повторно.

## Port Exposure Strategy

- `8080` -> OpenHAB UI
- `8443` -> OpenHAB HTTPS
- `8086` -> InfluxDB API
- `3000` -> Grafana UI
- `1883` -> MQTT broker

Внутрішня взаємодія сервісів відбувається через Docker network `openhab_automation`, тому всередині stack використовується DNS за назвами сервісів: `openhab`, `influxdb`, `grafana`, `mosquitto`.

## Troubleshooting

- Якщо OpenHAB не стартує, перевірте `docker compose logs openhab` і права доступу до `openhab/userdata`.
- Якщо Grafana не бачить InfluxDB, перевірте токен у `.env` і datasource provisioning.
- Якщо Ansible не копіює проєкт, переконайтеся, що на control node встановлено `rsync`.
- Якщо backup не запускається з cron, перевірте `/var/log/openhab-backup.log` на target host.
- Якщо Mosquitto не проходить healthcheck, переконайтеся, що порт `1883` вільний.

## What To Submit

Цей репозиторій уже містить усі артефакти, які відповідають вимогам варіанту Docker Compose Stack:

- `docker-compose.yml`
- `.env.example`
- `backup.sh`
- `restore.sh`
- `README.md`