#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

RESTIC_IMAGE=restic/restic:0.17.3

usage() {
  cat >&2 <<'TEXT'
Резервные копии: база и загруженные файлы → restic → хранилище S3 (Cloudflare R2). Настройки — backup.env рядом.
  bash backup.sh run                  копия сейчас (так же запускает cron каждую ночь)
  bash backup.sh snapshots            список копий
  bash backup.sh check                проверить целостность хранилища
  bash backup.sh restore [копия]      вернуть базу и файлы из копии (по умолчанию — последней)
TEXT
  exit 1
}

[[ -f .env && -f backup.env ]] || { echo "Нет .env или backup.env: сначала deploy/backup-init.sh с компьютера" >&2; exit 1; }
project="$(sed -n 's/^PROJECT=//p' .env)"
[[ -n "$project" ]] || { echo "В .env нет PROJECT" >&2; exit 1; }
ping_url="$(sed -n 's/^BACKUP_PING_URL=//p' backup.env)"

restic() {
  local mounts=()
  [[ "$(uname)" == Linux && -e /etc/localtime ]] && mounts+=(-v /etc/localtime:/etc/localtime:ro)
  while [[ "${1:-}" == -v ]]; do
    mounts+=("$1" "$2")
    shift 2
  done
  docker run --rm -i --env-file backup.env --hostname "$project" \
    -v "${project}_backup_cache:/root/.cache/restic" ${mounts[@]+"${mounts[@]}"} \
    "$RESTIC_IMAGE" "$@"
}

ping() {
  [[ -n "$ping_url" ]] || return 0
  curl -fsS -m 10 --retry 3 -o /dev/null "$ping_url$1" "${@:2}" || true
}

dump() {
  docker compose exec -T mysql sh -c \
    'MYSQL_PWD="$MYSQL_ROOT_PASSWORD" exec mysqldump -uroot --single-transaction --quick --routines --triggers --no-tablespaces --databases "$MYSQL_DATABASE"'
}

backup() {
  work="$PWD/.backup"
  rm -rf "$work"
  install -d -m 700 "$work"
  trap 'rm -rf "$work"' EXIT

  echo "== $(date '+%F %T') база"
  dump > "$work/database.sql"
  tail -n 1 "$work/database.sql" | grep -q 'Dump completed' || { echo "Дамп базы оборвался" >&2; exit 1; }
  echo "   $(du -h "$work/database.sql" | cut -f1)"

  echo "== $(date '+%F %T') копия в хранилище"
  restic -v "$work:/backup/database:ro" -v "${project}_storage:/backup/storage:ro" backup --host "$project" /backup

  echo "== $(date '+%F %T') старые копии: 7 дней, 4 недели, 6 месяцев"
  restic forget --host "$project" --keep-daily 7 --keep-weekly 4 --keep-monthly 6 --prune

  echo "== $(date '+%F %T') готово"
}

restore() {
  local snapshot="${1:-latest}"
  echo "Вернуть базу и загруженные файлы проекта ${project} из копии «${snapshot}»."
  echo "Всё, что изменилось после этой копии (заявки, правки, фото), пропадёт."
  read -rp "Для подтверждения введите имя проекта (${project}): " answer
  [[ "$answer" == "$project" ]] || { echo "Отменено"; exit 1; }

  docker compose stop app queue scheduler

  echo "== база"
  restic dump --host "$project" "$snapshot" /backup/database/database.sql \
    | docker compose exec -T mysql sh -c 'MYSQL_PWD="$MYSQL_ROOT_PASSWORD" exec mysql -uroot'

  echo "== файлы"
  restic -v "${project}_storage:/restore/backup/storage" restore --host "$project" "$snapshot" --target /restore --include /backup/storage

  docker compose up -d --wait app queue scheduler
  echo "== готово"
}

case "${1:-}" in
  run)
    exec 9>.backup.lock
    flock -n 9 || { echo "Копия уже делается" >&2; exit 1; }
    ping /start
    set +e
    bash "$PWD/$(basename "$0")" _backup 2>&1 | tee backup.log
    status=${PIPESTATUS[0]}
    set -e
    if ((status == 0)); then
      ping ""
    else
      ping /fail --data-binary @backup.log
      exit "$status"
    fi
    ;;
  _backup) backup ;;
  init) restic cat config > /dev/null 2>&1 || restic init ;;
  snapshots) restic snapshots --host "$project" ;;
  check) restic check ;;
  restore) restore "${2:-}" ;;
  *) usage ;;
esac
