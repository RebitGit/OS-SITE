<?php
declare(strict_types=1);
namespace App\Controllers\Admin;

use App\Core\Request;
use App\Core\Session;
use App\Services\StorageService;

final class SystemController
{
    public function index(Request $request): void
    {
        $cfg = require BASE_PATH . '/config/app.php';
        $stats = StorageService::globalStats();
        $this->render('admin/system', [
            'title' => 'Admin — System',
            'admin_active' => 'system',
            'version' => $cfg['version'] ?? '1.0.0',
            'stats' => $stats,
            'php_version' => PHP_VERSION,
            'sapi' => PHP_SAPI,
            'db_version' => (string) (\App\Core\Database::fetchOne('SELECT VERSION() AS v')['v'] ?? '—'),
            'env' => $cfg['env'] ?? 'production',
            'debug' => !empty($cfg['debug']),
        ]);
    }

    private function render(string $template, array $data): void
    {
        $data['user'] = \App\Models\User::find((int) Session::get('user_id'));
        extract($data, EXTR_SKIP);
        ob_start();
        require BASE_PATH . '/resources/views/' . $template . '.php';
        $content = ob_get_clean();
        $data['content'] = $content;
        extract($data, EXTR_SKIP);
        require BASE_PATH . '/resources/views/layouts/admin.php';
    }
}
