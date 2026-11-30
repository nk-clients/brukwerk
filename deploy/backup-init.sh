#!/usr/bin/env bash
set -euo pipefail

host="${1:?IP сервера: bash deploy/backup-init.sh 203.0.113.10}"
root="$(cd "$(dirname "$0")/.." && pwd)"
repo="$(git -C "$root" remote get-url origin | sed -E 's#^.*github\.com[:/]##; s#\.git$##' | tr '[:upper:]' '[:lower:]')"
project="${repo##*/}"
server="deploy@$host"
dir="/srv/$project"

step() { printf '\n\033[1m%s\033[0m\n' "$1"; }

step "1. Скрипт копий на сервере"
scp -q "$root/deploy/backup.sh" "$server:$dir/backup.sh"
echo "$dir/backup.sh"

step "2. Доступ к хранилищу (backup.env на сервере)"
if ssh "$server" "test -f $dir/backup.env"; then
  echo "Уже есть — не трогаю. Пароль копий: ssh $server grep RESTIC_PASSWORD $dir/backup.env"
else
  echo "Cloudflare → R2 → хранилище ${project}-backup и ключ «Object Read & Write» только на него."
  read -rp "Endpoint S3 (https://….r2.cloudflarestorage.com): " endpoint
  endpoint="${endpoint%/}"
  [[ "$endpoint" == https://* ]] || { echo "Нужен адрес, начинающийся с https://" >&2; exit 1; }
  read -rp "Хранилище [${project}-backup]: " bucket
  bucket="${bucket:-${project}-backup}"
  read -rp "Access Key ID: " key_id
  read -rsp "Secret Access Key (не отображается): " secret; echo
  read -rp "Ссылка healthchecks.io для проверки (Enter — без неё): " ping_url
  password="$(openssl rand -base64 48 | tr -dc 'A-Za-z0-9' | head -c 40)"

  printf '%s\n' \
    "RESTIC_REPOSITORY=s3:$endpoint/$bucket" \
    "RESTIC_PASSWORD=$password" \
    "AWS_ACCESS_KEY_ID=$key_id" \
    "AWS_SECRET_ACCESS_KEY=$secret" \
    "AWS_DEFAULT_REGION=auto" \
    "BACKUP_PING_URL=$ping_url" \
    | ssh "$server" "umask 077 && cat > $dir/backup.env"

  printf '%s' "$password" | pbcopy
  echo
  echo "Пароль копий — в буфере обмена. Сохрани его в менеджер паролей СЕЙЧАС:"
  echo "без него копии не расшифровать, даже имея доступ к хранилищу."
  read -rp "Сохранил — нажми Enter… " _
  printf '' | pbcopy
fi

step "3. Хранилище копий"
ssh "$server" "bash $dir/backup.sh init"

step "4. Каждую ночь в 03:17"
ssh "$server" "(crontab -l 2>/dev/null | grep -v '$dir/backup.sh'; echo '17 3 * * * bash $dir/backup.sh run > /dev/null 2>&1') | crontab -"
ssh "$server" "crontab -l | grep backup.sh"

step "5. Первая копия"
ssh "$server" "bash $dir/backup.sh run"
ssh "$server" "bash $dir/backup.sh snapshots"

step "Готово"
echo "Список копий: ssh $server bash $dir/backup.sh snapshots"
echo "Журнал последней: ssh $server cat $dir/backup.log"
