<?php
declare(strict_types=1);
namespace App\Core;

use RuntimeException;

final class View
{
    public static function render(string $template, array $data = [], ?string $layout = null): void
    {
        $content = self::renderTemplate($template, $data);

        if ($layout !== null) {
            $layoutFile = BASE_PATH . '/resources/views/layouts/' . $layout . '.php';
            if (!is_file($layoutFile)) {
                throw new RuntimeException("Layout not found: {$layout}");
            }
            $data['content'] = $content;
            extract($data, EXTR_SKIP);
            require $layoutFile;
        } else {
            echo $content;
        }
    }

    private static function renderTemplate(string $template, array $data): string
    {
        $file = BASE_PATH . '/resources/views/' . $template . '.php';
        if (!is_file($file)) {
            throw new RuntimeException("View not found: {$template}");
        }
        extract($data, EXTR_SKIP);
        ob_start();
        require $file;
        return (string) ob_get_clean();
    }

    public static function escape(mixed $v): string
    {
        return htmlspecialchars((string) $v, ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8');
    }
}
