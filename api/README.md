# API и админка сайта клиента

Laravel + модули NK Platform. Админка — `/admin`, API для сайта — `/api/v1`.
Кода админки и модулей здесь нет: они приходят пакетами `nk/*` и обновляются через `composer update`.

## Первый запуск

```bash
cp .env.example .env                       # название, бренд, основной язык (NK_LOCALES)
docker compose up -d                       # app :8000, queue, scheduler, mysql, mailpit :8025 (письма)
docker compose exec app composer config --auth github-oauth.github.com <токен>   # пакеты с GitHub: один раз
docker compose exec app composer setup     # пакеты + php artisan nk:install (владелец, название сайта)
```

Админка: http://localhost:8000/admin

## Откуда пакеты

Из приватных репозиториев `nk-*` на GitHub (`repositories` в `composer.json`), по версии (`^0.1`).
Токен GitHub с чтением этих репозиториев — в `auth.json` (не в git). Новый модуль платформы —
ещё строка `https://github.com/…/nk-модуль` в `repositories`. Обновиться — `composer update`.

## Модули

База — `nk/core`, `nk/admin`, `nk/content`. Остальные — те, что нужны сайту:

```bash
docker compose exec app composer require nk/services
docker compose exec app php artisan nk:install   # миграции и права новых модулей
```

## Своё для клиента

`app/Providers/AppServiceProvider.php` — страницы сайта (классы в `app/Content`), свои поля модулей, интеграции.
Код пакетов не правится никогда.

## На сервере

- очередь: `php artisan queue:work` (письма), планировщик: cron `* * * * * php artisan schedule:run`;
- PHP `upload_max_filesize` ≥ 21M;
- `php artisan storage:link` (делает nk:install).
