<?php
declare(strict_types=1);

namespace App\Controllers;

use App\Core\Request;
use App\Core\Response;

class BrowserController
{
    /** GET /browser — запустить Chromium */
    public function index(Request $request): void
    {
        $url = trim((string) ($request->query('url') ?? ''));
        if ($url === '') $url = 'https://ya.ru';
        if (!preg_match('#^https?://#i', $url)) $url = 'https://' . $url;

        $this->launchChromium($url);
        Response::redirect('/desktop');
    }

    /** GET /browser/image — заглушка */
    public function image(Request $request): void { http_response_code(404); exit; }

    /** GET /browser/css — заглушка */
    public function css(Request $request): void { http_response_code(404); exit; }

    /** Запуск Chromium на DISPLAY=:0 */
    private function launchChromium(string $url): void
    {
        // Пробуем разные варианты DISPLAY
        $displays = [$_SERVER['DISPLAY'] ?? ':0', ':0', ':99'];
        $display = ':0';
        foreach ($displays as $d) {
            if ($d && is_dir('/tmp/.X11-unix/X' . ltrim($d, ':'))) {
                $display = $d;
                break;
            }
        }

        $cmd = sprintf(
            'DISPLAY=%s nohup chromium --no-sandbox --new-window %s >/tmp/chromium.log 2>&1 &',
            escapeshellarg($display),
            escapeshellarg($url)
        );
        @exec($cmd);
    }
}
