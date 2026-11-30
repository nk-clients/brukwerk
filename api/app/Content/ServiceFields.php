<?php

namespace App\Content;

use Nk\Admin\Extra\SiteFields;
// use Nk\Admin\Resources\Fields\Image;
// use Nk\Admin\Resources\Fields\Text;
use Nk\Services\Services;

/**
 * Свои поля услуги на этом сайте — в форме админки и в extra у API. Подключение — в AppServiceProvider:
 * SiteFields::register(ServiceFields::class). Так же для категорий: CategoryFields (ServiceCategories::class).
 */
class ServiceFields extends SiteFields
{
    public static string $module = Services::class;

    public function without(): array
    {
        return [];
    }

    public function sections(): array
    {
        return [];
    }

    public function fields(): array
    {
        return [
            // Text::make('result')->label('Результат')->translatable(),
            // Image::make('cover')->label('Головне фото'),
            // Image::make('gallery')->label('Галерея')->multiple(20),
        ];
    }
}
