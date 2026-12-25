<?php
declare(strict_types=1);
namespace App\Services;

use App\Core\Database;
use App\Models\UserApplication;

final class ApplicationService
{
    private static function cfg(): array
    {
        $app = require BASE_PATH . '/config/app.php';
        return $app['apps'] ?? [];
    }

    public static function open(int $userId, string $appKey): array
    {
        $cfg = self::cfg();
        if (!isset($cfg[$appKey])) {
            return ['ok' => false, 'error' => 'Unknown application'];
        }
        $meta = $cfg[$appKey];

        $existing = UserApplication::findByKey($userId, $appKey);
        if ($existing) {
            UserApplication::activate($userId, (int) $existing['id']);
            UserDesktopStateHelper::closeAll($userId);
            return ['ok' => true, 'id' => (int) $existing['id'], 'reused' => true];
        }

        $id = UserApplication::open($userId, $appKey, $meta['name'], (int) $meta['w'], (int) $meta['h']);
        UserApplication::activate($userId, $id);
        UserDesktopStateHelper::closeAll($userId);
        ActivityLogService::log($userId, 'app_opened', 'app', $id, ['app_key' => $appKey], $_SERVER['REMOTE_ADDR'] ?? '');
        return ['ok' => true, 'id' => $id, 'reused' => false];
    }

    public static function close(int $userId, int $id): void
    {
        UserApplication::close($userId, $id);
        ActivityLogService::log($userId, 'app_closed', 'app', $id, [], $_SERVER['REMOTE_ADDR'] ?? '');
    }

    public static function activate(int $userId, int $id): void
    {
        if (!UserApplication::find($userId, $id)) return;
        UserApplication::activate($userId, $id);
        UserDesktopStateHelper::closeAll($userId);
    }

    public static function minimize(int $userId, int $id): void
    {
        UserApplication::minimize($userId, $id);
    }

    public static function maximize(int $userId, int $id, int $w, int $h): void
    {
        UserApplication::maximize($userId, $id, $w, $h);
    }

    public static function restore(int $userId, int $id, int $w, int $h, int $x, int $y): void
    {
        UserApplication::restore($userId, $id, $w, $h, $x, $y);
    }
}

final class UserDesktopStateHelper
{
    public static function closeAll(int $userId): void
    {
        Database::execute(
            'UPDATE user_desktop_state SET startmenu_open = 0, notifcenter_open = 0 WHERE user_id = ?',
            [$userId]
        );
    }
}
