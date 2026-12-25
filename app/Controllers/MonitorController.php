<?php
declare(strict_types=1);
namespace App\Controllers;

use App\Core\Request;
use App\Core\Session;
use App\Services\StorageService;
use App\Models\UserNote;
use App\Models\UserEvent;
use App\Models\UserNotification;
use App\Models\GalleryImage;

final class MonitorController
{
    public function index(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $storage = StorageService::forUser($userId);
        $global = StorageService::globalStats();
        $activity = StorageService::recentActivity(15);
        $myNotes = UserNote::count($userId);
        $myEvents = UserEvent::count($userId);
        $myImages = GalleryImage::count($userId);
        $unread = UserNotification::unreadCount($userId);

        $this->render('applications/monitor/index', [
            'title' => 'System Monitor',
            'storage' => $storage,
            'global' => $global,
            'activity' => $activity,
            'myNotes' => $myNotes,
            'myEvents' => $myEvents,
            'myImages' => $myImages,
            'unread' => $unread,
        ]);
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
