# syntax=docker/dockerfile:1
# API и админка клиента: FrankenPHP + расширения платформы. Тот же образ — для очереди и планировщика.
#   dev  — для разработки: код монтируется из папки (compose.yaml), пакеты ставит composer setup;
#   prod — для сервера: код, пакеты nk/* и админка внутри образа. Сборка (из папки api):
#          docker build -f docker/Dockerfile --target prod --secret id=composer_auth,src=auth.json -t <проект>-api .
FROM dunglas/frankenphp:1-php8.5 AS base

RUN apt-get update \
    && apt-get install -y --no-install-recommends git unzip ffmpeg \
    && rm -rf /var/lib/apt/lists/*

RUN install-php-extensions pdo_mysql intl zip gd bcmath pcntl exif opcache

COPY --from=composer:2 /usr/bin/composer /usr/bin/composer

# Фото уменьшаются в браузере (до 20 МБ); видео файлом — до 200 МБ (nk.video_max_mb), ffmpeg перекодирует его в MP4
RUN printf 'upload_max_filesize=201M\npost_max_size=205M\nmemory_limit=512M\n' > "$PHP_INI_DIR/conf.d/uploads.ini"

ENV SERVER_NAME=":80" \
    SERVER_ROOT="/app/public"

WORKDIR /app

FROM base AS dev

FROM base AS prod

# Код в образе не меняется: opcache не проверяет файлы на каждом запросе
RUN cp "$PHP_INI_DIR/php.ini-production" "$PHP_INI_DIR/php.ini" \
    && printf 'opcache.validate_timestamps=0\nopcache.memory_consumption=128\nexpose_php=Off\n' > "$PHP_INI_DIR/conf.d/prod.ini"

# Пакеты отдельным слоем: без изменений composer.lock пересборка их не качает заново.
# Токен к приватным nk-* — секрет сборки: в образе не остаётся
COPY composer.json composer.lock ./
RUN --mount=type=secret,id=composer_auth,target=/app/auth.json \
    --mount=type=cache,target=/root/.composer/cache \
    composer install --no-dev --no-scripts --no-autoloader --prefer-dist --no-interaction --no-progress

COPY . .

RUN composer dump-autoload --optimize --classmap-authoritative --no-dev --no-interaction \
    && php artisan nk:admin:publish \
    && php artisan storage:link

# Не root: порт 8080 (80 без root недоступен), снаружи всё равно Caddy
RUN chown -R www-data:www-data storage bootstrap/cache /config/caddy /data/caddy
USER www-data
ENV SERVER_NAME=":8080"
EXPOSE 8080

COPY --chmod=755 docker/entrypoint.sh /usr/local/bin/nk-entrypoint
ENTRYPOINT ["nk-entrypoint"]
CMD ["--config", "/etc/frankenphp/Caddyfile", "--adapter", "caddyfile"]
