<?php

namespace App\Providers;

// use App\Content\HomePage;
// use App\Content\ServiceFields;
use Illuminate\Support\ServiceProvider;

// use Nk\Admin\Extra\SiteFields;
// use Nk\Content\Pages\Pages;
// use Nk\Services\Services;

/**
 * Всё, что у этого клиента своё, — здесь, а не в пакетах (их код у клиента не правится):
 * страницы сайта, свои поля модулей, интеграции.
 *
 * Пример из boot() включается вместе со своим use выше: раскомментировали обе строки — код остаётся как есть.
 */
class AppServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        //
    }

    public function boot(): void
    {
        // Страницы сайта: структура — классом в app/Content, тексты — в админке («Сторінки»).
        // $this->app->make(Pages::class)->register(HomePage::class);
        // Политика, условия: класс от TextPage, образец — App\Content\PrivacyPage, страница на сайте — своя (pages/privacy.vue).

        // Услуги (nk/services): страница услуги и категории — только если они сверстаны на сайте.
        // $this->app->make(Services::class)->pages();
        // $this->app->make(Services::class)->categories();
        // Адрес на сайте другой — строкой: pages('/poslugy/{slug}') (так же у categories()).

        // Свои поля модулей (и что из модуля сайту не нужно) — класс на модуль в app/Content, по образцу ServiceFields.
        // SiteFields::register(ServiceFields::class);
    }
}
