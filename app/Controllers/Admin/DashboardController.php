<?php
declare(strict_types=1);
namespace App\Controllers\Admin;

use App\Core\Request;
use App\Core\Session;
use App\Services\StorageService;

final class DashboardController
{
    public function index(Request $request): void
    {
        $stats = StorageService::globalStats();
        $activity = StorageService::recentActivity(10);
        $this->render('admin/dashboard', [
            'title' => 'Admin — Dashboard',
            'admin_active' => 'dashboard',
            'stats' => $stats,
            'activity' => $activity,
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
