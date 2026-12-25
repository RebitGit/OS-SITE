<?php
declare(strict_types=1);
namespace App\Controllers\Admin;

use App\Core\Request;
use App\Core\Session;

final class LogsController
{
    public function logins(Request $request): void
    {
        $logins = \App\Core\Database::fetchAll(
            'SELECT * FROM user_login_history ORDER BY created_at DESC LIMIT 200'
        );
        $this->render('admin/logs', [
            'title' => 'Admin — Login History',
            'admin_active' => 'logs',
            'tab' => 'logins',
            'logins' => $logins,
            'activities' => [],
        ]);
    }

    public function activity(Request $request): void
    {
        $activities = \App\Core\Database::fetchAll(
            'SELECT * FROM user_activity_logs ORDER BY created_at DESC LIMIT 200'
        );
        $this->render('admin/logs', [
            'title' => 'Admin — Activity Log',
            'admin_active' => 'logs',
            'tab' => 'activity',
            'logins' => [],
            'activities' => $activities,
        ]);
    }

    public function adminOps(Request $request): void
    {
        $activities = \App\Core\Database::fetchAll(
            'SELECT * FROM user_activity_logs WHERE action LIKE "admin_%" ORDER BY created_at DESC LIMIT 200'
        );
        $this->render('admin/logs', [
            'title' => 'Admin — Admin Operations',
            'admin_active' => 'logs',
            'tab' => 'admin',
            'logins' => [],
            'activities' => $activities,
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
