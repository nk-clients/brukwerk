#!/bin/sh
# Запуск боевого образа: кеши Laravel собираются с настройками сервера (.env), потом — сервер, очередь или планировщик
set -e

php artisan optimize --no-ansi -q

exec docker-php-entrypoint "$@"
