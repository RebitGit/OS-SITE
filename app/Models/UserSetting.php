<?php
declare(strict_types=1);
namespace App\Models;

use App\Core\Database;

final class UserSetting
{
    public static function getByUser(int $userId): ?array
    {
        return Database::fetchOne('SELECT * FROM user_settings WHERE user_id = ?', [$userId]);
    }

    public static function createDefault(int $userId): void
    {
        Database::insert('INSERT IGNORE INTO user_settings (user_id) VALUES (?)', [$userId]);
    }

    public static function update(int $userId, array $data): void
    {
        $allowed = [
            'theme', 'accent_color', 'secondary_accent', 'wallpaper',
            'ui_opacity', 'ui_scale', 'taskbar_position',
            'notif_toast_enabled', 'notif_sound_enabled', 'notif_history_limit',
            'show_clock_seconds', 'auto_lock_minutes',
        ];
        $set = [];
        $params = [];
        foreach ($allowed as $col) {
            if (array_key_exists($col, $data)) {
                $set[] = "$col = ?";
                $params[] = $data[$col];
            }
        }
        if (empty($set)) return;
        $params[] = $userId;
        Database::execute(
            'UPDATE user_settings SET ' . implode(', ', $set) . ', updated_at = CURRENT_TIMESTAMP WHERE user_id = ?',
            $params
        );
    }
}
