<?php
declare(strict_types=1);
namespace App\Models;

use App\Core\Database;

final class UserDesktopState
{
    public static function get(int $userId): array
    {
        $row = Database::fetchOne('SELECT * FROM user_desktop_state WHERE user_id = ?', [$userId]);
        if (!$row) {
            Database::insert('INSERT IGNORE INTO user_desktop_state (user_id) VALUES (?)', [$userId]);
            $row = Database::fetchOne('SELECT * FROM user_desktop_state WHERE user_id = ?', [$userId]);
        }
        return $row;
    }

    public static function toggleStartMenu(int $userId): void
    {
        Database::execute(
            'UPDATE user_desktop_state SET startmenu_open = 1 - startmenu_open, notifcenter_open = 0 WHERE user_id = ?',
            [$userId]
        );
    }

    public static function toggleNotifCenter(int $userId): void
    {
        Database::execute(
            'UPDATE user_desktop_state SET notifcenter_open = 1 - notifcenter_open, startmenu_open = 0 WHERE user_id = ?',
            [$userId]
        );
    }

    public static function closeAll(int $userId): void
    {
        Database::execute(
            'UPDATE user_desktop_state SET startmenu_open = 0, notifcenter_open = 0 WHERE user_id = ?',
            [$userId]
        );
    }
}
