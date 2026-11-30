#!/usr/bin/env bash
# Выкатить версию на сервере: bash deploy.sh [тег образа, по умолчанию latest]. Запускается из /srv/<проект>.
# Скачивает образы, применяет миграции, перезапускает только изменившиеся сервисы и перечитывает Caddyfile.
# Версию запоминает в .env (IMAGE_TAG): docker compose up -d после правки .env не откатит её на latest.
# Откат: bash deploy.sh sha-<коммит>; миграции назад не откатываются.
set -euo pipefail
cd "$(dirname "$0")"

if [[ ! -f .env ]]; then
  echo "Нет .env: cp .env.example .env и заполнить" >&2
  exit 1
fi

tag="${1:-latest}"
if grep -q '^IMAGE_TAG=' .env; then
  sed -i "s/^IMAGE_TAG=.*/IMAGE_TAG=$tag/" .env
else
  printf '\nIMAGE_TAG=%s\n' "$tag" >> .env
fi

docker compose pull --quiet app site
docker compose up -d --wait mysql
docker compose run --rm --no-deps app php artisan migrate --force
docker compose up -d --remove-orphans --wait --wait-timeout 180
docker compose exec -T caddy caddy reload --config /etc/caddy/Caddyfile
docker image prune -f > /dev/null

docker compose ps --format 'table {{.Service}}\t{{.Image}}\t{{.Status}}'
