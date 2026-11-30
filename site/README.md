# Сайт клиента

Nuxt 4 + слой `@nk/nuxt`. Здесь только дизайн: страницы, компоненты, стили.
Данные, языки в адресе, SEO, `sitemap.xml`, `robots.txt` и редиректы из админки — из `@nk/nuxt`
(его README — список composables).

```bash
cp .env.example .env    # NK_API_URL — API клиента
pnpm install
pnpm dev                # http://localhost:3000
```

- Тексты интерфейса (кнопки, меню, подвал) — не в вёрстке: страница «Загальні тексти» в админке
  (класс в API клиента, `usePage('common')`) — тогда новый язык владелец переводит сам.
- Страницы из кода сайта, которые должны попасть в sitemap, — `runtimeConfig.nk.sitemapPages`.
- Языки: адрес `/en/…` работает сам; переключатель — `useSiteLocales()` + `useSwitchLocalePath()`.
