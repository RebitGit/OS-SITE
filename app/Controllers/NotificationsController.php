<?php
declare(strict_types=1);
namespace App\Controllers;

use App\Core\Request;
use App\Core\Response;
use App\Core\Session;
use App\Models\UserNotification;

final class NotificationsController
{
    public function index(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $notifications = UserNotification::listForUser($userId, 100);
        $this->render('notifications/index', [
            'title' => 'Notifications',
            'notifications' => $notifications,
        ]);
    }

    public function markRead(Request $request, string $id): void
    {
        $userId = (int) Session::get('user_id');
        UserNotification::markRead($userId, (int) $id);
        app_redirect($request, '/notifications');
    }

    public function markAllRead(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        UserNotification::markAllRead($userId);
        app_redirect($request, '/desktop');
    }

    public function delete(Request $request, string $id): void
    {
        $userId = (int) Session::get('user_id');
        UserNotification::delete($userId, (int) $id);
        app_redirect($request, '/notifications');
    }

    private function render(string $template, array $data): void
    {
        $userId = (int) Session::get('user_id');
        $data['user'] = \App\Models\User::find($userId);
        $data['state'] = \App\Models\UserDesktopState::get($userId);
        $data['settings'] = \App\Models\UserSetting::getByUser($userId);
        $data['openApps'] = \App\Models\UserApplication::listOpen($userId);
        $data['notifCount'] = \App\Models\UserNotification::unreadCount($userId);
        $data['apps'] = (require BASE_PATH . '/config/app.php')['apps'] ?? [];
        $data['serverTime'] = date('H:i');
        $data['serverDate'] = date('d.m.Y');

        $templateFile = BASE_PATH . '/resources/views/' . $template . '.php';
        extract($data, EXTR_SKIP);
        ob_start();
        require $templateFile;
        $content = ob_get_clean();
        $data['content'] = $content;
        extract($data, EXTR_SKIP);
        require BASE_PATH . '/resources/views/layouts/app.php';
    }
}
