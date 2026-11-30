<?php

namespace App\Content;

use Nk\Content\Pages\TextPage;

/**
 * Политика конфиденциальности: текст меняет владелец в «Сторінки». Подключение — в AppServiceProvider.
 * Условия и «Про нас» — таким же классом: свой $key, $label и $path.
 */
class PrivacyPage extends TextPage
{
    public static string $key = 'privacy';

    public static string|array $label = 'Політика конфіденційності';

    public static ?string $path = '/privacy';
}
