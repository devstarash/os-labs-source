#!/bin/bash
# Развёртывание ownCloud 10.13.2 в Docker Compose (MariaDB + PHP 7.4-FPM + NGINX).
# Фактически выполненные шаги зафиксированы в logs/01_build.log..07_status.log.
set -euo pipefail
COMPOSE_DIR="$(cd "$(dirname "$0")/../compose" && pwd)"
cd "$COMPOSE_DIR"
if [ ! -f owncloud-10.13.2.tar.bz2 ] && [ ! -d www/owncloud/apps ]; then
  curl -L -o owncloud-10.13.2.tar.bz2 https://download.owncloud.com/server/stable/owncloud-10.13.2.tar.bz2
  tar xjf owncloud-10.13.2.tar.bz2 -C www
  rm -f owncloud-10.13.2.tar.bz2
fi
sudo chown -R 33:33 www/owncloud
sudo chmod -R u+rwX,g+rX,o+rX www/owncloud
docker compose build
docker compose up -d
sleep 10
docker exec -u www-data oc-php php occ maintenance:install \
  --database=mysql --database-host=db --database-name=owncloud \
  --database-user=owncloud --database-pass=owncloudpass \
  --admin-user=admin --admin-pass='AdminPass123!' \
  --data-dir=/var/www/owncloud/data
