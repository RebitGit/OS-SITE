<?php
declare(strict_types=1);
namespace App\Models;

use App\Core\Database;

final class UserDesktopSetting
{
    public static function get(int $userId): array
    {
        $row = Database::fetchOne('SELECT * FROM user_desktop_state WHERE user_id = ?', [$userId]);
        if (!$row) {
            Database::insert('INSERT IGNORE INTO user_desktop_state (user_id) VALUES (?)', [$userId]);
            $row = Database::fetchOne('SELECT * FROM user_desktop_state WHERE user_id = ?', [$userId]);
        }
        return $row ?: [];
    }

    public static function getPinned(int $userId): array
    {
        $row = Database::fetchOne('SELECT pinned_apps FROM user_desktop_state WHERE user_id = ?', [$userId]);
        $json = $row['pinned_apps'] ?? null;
        if (!$json) return ['files', 'terminal', 'editor', 'calculator'];
        $arr = json_decode($json, true);
        return is_array($arr) ? $arr : [];
    }

    public static function togglePin(int $userId, string $appKey): void
    {
        $pinned = self::getPinned($userId);
        if (in_array($appKey, $pinned, true)) {
            $pinned = array_values(array_filter($pinned, fn($k) => $k !== $appKey));
        } else {
            $pinned[] = $appKey;
        }
        Database::execute(
            'UPDATE user_desktop_state SET pinned_apps = ? WHERE user_id = ?',
            [json_encode($pinned), $userId]
        );
    }

    public static function getRecentFiles(int $userId, int $limit = 10): array
    {
        return Database::fetchAll(
            'SELECT id, name, extension, size_bytes, updated_at
             FROM user_files
             WHERE user_id = ? AND kind = "file" AND is_trashed = 0
             ORDER BY updated_at DESC LIMIT ' . (int) $limit,
            [$userId]
        );
    }
}
