#!/usr/bin/env bash
# Первая настройка сервера под проект — один раз, со своего компьютера, из корня проекта:
#   bash deploy/init.sh <IP сервера> <домен>        например: bash deploy/init.sh 203.0.113.10 clinic.ua
# Сервер уже подготовлен scripts/server-setup.sh платформы (пользователь deploy, Docker).
# Делает: ключ для GitHub Actions, папку /srv/<проект>, .env с паролями, вход сервера в GHCR;
# в конце по очереди кладёт в буфер обмена значения секретов для GitHub.
# Повторный запуск безопасен: готовое (ключ, .env, строку в authorized_keys) не трогает.
set -euo pipefail

host="${1:?IP сервера: bash deploy/init.sh 203.0.113.10 clinic.ua}"
domain="${2:?Домен сайта: bash deploy/init.sh 203.0.113.10 clinic.ua}"
root="$(cd "$(dirname "$0")/.." && pwd)"
repo="$(git -C "$root" remote get-url origin | sed -E 's#^.*github\.com[:/]##; s#\.git$##' | tr '[:upper:]' '[:lower:]')"
project="${repo##*/}"
server="deploy@$host"
dir="/srv/$project"
key="$HOME/.ssh/$project-deploy"

secret() { openssl rand -base64 48 | tr -dc 'A-Za-z0-9' | head -c 32; }
step() { printf '\n\033[1m%s\033[0m\n' "$1"; }

step "1. Ключ, которым GitHub Actions входит на сервер"
if [[ -f "$key" ]]; then
  echo "Уже есть: $key"
else
  ssh-keygen -q -t ed25519 -N "" -C "github-actions $repo" -f "$key"
  echo "Создан: $key"
fi

step "2. Папка $dir и ключ на сервере (sudo спросит пароль deploy)"
pub="$(cat "$key.pub")"
ssh -t "$server" "sudo install -d -o deploy -g deploy $dir && { grep -qxF '$pub' ~/.ssh/authorized_keys || echo '$pub' >> ~/.ssh/authorized_keys; }"

step "3. .env на сервере"
if ssh "$server" "test -f $dir/.env"; then
  echo "Уже есть — не трогаю. Посмотреть: ssh $server cat $dir/.env"
else
  read -rp "Название сайта (для писем и админки): " name
  name="$(printf '%s' "$name" | tr -d '"#\\')"
  db="${project//-/_}"
  sed -e "s#^PROJECT=.*#PROJECT=$project#" \
      -e "s#^IMAGE_PREFIX=.*#IMAGE_PREFIX=$repo#" \
      -e "s#^SITE_DOMAIN=.*#SITE_DOMAIN=$domain#" \
      -e "s#^DB_ROOT_PASSWORD=.*#DB_ROOT_PASSWORD=$(secret)#" \
      -e "s#^APP_NAME=.*#APP_NAME=\"${name//&/\\&}\"#" \
      -e "s#^APP_KEY=.*#APP_KEY=base64:$(openssl rand -base64 32)#" \
      -e "s#^APP_URL=.*#APP_URL=https://$domain#" \
      -e "s#^DB_DATABASE=.*#DB_DATABASE=$db#" \
      -e "s#^DB_USERNAME=.*#DB_USERNAME=$db#" \
      -e "s#^DB_PASSWORD=.*#DB_PASSWORD=$(secret)#" \
      -e "s#^NK_SITE_URL=.*#NK_SITE_URL=https://$domain#" \
      -e "s#^MAIL_MAILER=.*#MAIL_MAILER=log#" \
      -e "s#<домен>#$domain#g" \
      "$root/deploy/.env.example" | ssh "$server" "umask 077 && cat > $dir/.env"
  echo "Создан. Пароли и APP_KEY сгенерированы; SMTP — потом (сейчас письма идут в лог)."
  echo "Сохрани копию в менеджер паролей: ssh $server cat $dir/.env"
fi

step "4. Сервер скачивает образы из GHCR"
if ssh "$server" "grep -q ghcr.io ~/.docker/config.json 2>/dev/null"; then
  echo "Уже вошёл в ghcr.io"
else
  echo "Нужен classic-токен GitHub только с правом read:packages:"
  echo "  github.com → Settings → Developer settings → Personal access tokens → Tokens (classic)"
  read -rp "Твой логин на GitHub: " login
  read -rsp "Токен (не отображается): " token; echo
  printf '%s' "$token" | ssh "$server" "docker login ghcr.io -u '$login' --password-stdin"
fi

step "5. Секреты репозитория"
echo "Открой https://github.com/$repo/settings/secrets/actions → New repository secret."
echo "Каждое значение по очереди окажется в буфере обмена: вставь его (⌘V) в секрет с этим именем."

copy() {
  printf '%s' "$2" | pbcopy
  read -rp "  $1 — в буфере. Добавь секрет и нажми Enter… " _
}
copy DEPLOY_HOST "$host"
copy DEPLOY_KNOWN_HOSTS "$(ssh-keyscan -q -t ed25519 "$host")"
copy DEPLOY_SSH_KEY "$(cat "$key")"
if [[ -f "$root/api/auth.json" ]]; then
  copy NK_PACKAGES_TOKEN "$(jq -r '."github-oauth"."github.com"' "$root/api/auth.json")"
else
  echo "  NK_PACKAGES_TOKEN — токен с чтением репозиториев nk-* (как в api/auth.json), добавь сам"
fi
printf '' | pbcopy

step "Готово"
echo "Первая выкатка: git push в main или Actions → Deploy → Run workflow."
echo "Потом — первый владелец: ssh -t $server 'cd $dir && docker compose exec app php artisan nk:install'"
