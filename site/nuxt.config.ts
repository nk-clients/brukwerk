// Сайт клиента. Всё общее — данные из API, языки в адресе, SEO, sitemap, редиректы из админки —
// приходит из слоя @nk/nuxt; здесь только дизайн. Адрес API — NK_API_URL, сайта — NUXT_PUBLIC_SITE_URL.
export default defineNuxtConfig({
  extends: ['@nk/nuxt'],
  compatibilityDate: '2026-10-01',
  devtools: { enabled: false },
  runtimeConfig: {
    nk: {
      // Страницы из кода сайта для sitemap.xml; услуги, текстовые страницы и прочие записи — из API
      sitemapPages: ['/'],
    },
  },
  app: {
    head: {
      meta: [{ name: 'viewport', content: 'width=device-width, initial-scale=1' }],
    },
  },
})
