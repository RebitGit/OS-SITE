<?php
declare(strict_types=1);
namespace App\Models;

use App\Core\Database;

final class UserApplication
{
    public static function listOpen(int $userId): array
    {
        return Database::fetchAll(
            'SELECT * FROM user_applications WHERE user_id = ? ORDER BY z_index ASC, id ASC',
            [$userId]
        );
    }

    public static function find(int $userId, int $id): ?array
    {
        return Database::fetchOne(
            'SELECT * FROM user_applications WHERE id = ? AND user_id = ?',
            [$id, $userId]
        );
    }

    public static function findByKey(int $userId, string $appKey): ?array
    {
        return Database::fetchOne(
            'SELECT * FROM user_applications WHERE user_id = ? AND app_key = ?',
            [$userId, $appKey]
        );
    }

    public static function open(int $userId, string $appKey, string $title, int $w, int $h): int
    {
        $z = self::nextZIndex($userId);
        return Database::insert(
            'INSERT INTO user_applications
             (user_id, app_key, title, position_x, position_y, size_w, size_h, is_minimized, is_active, z_index)
             VALUES (?, ?, ?, ?, ?, ?, ?, 0, 0, ?)',
            [$userId, $appKey, $title, 80 + ($z * 12), 80 + ($z * 12), $w, $h, $z]
        );
    }

    public static function close(int $userId, int $id): void
    {
        Database::execute('DELETE FROM user_applications WHERE id = ? AND user_id = ?', [$id, $userId]);
    }

    public static function activate(int $userId, int $id): void
    {
        Database::execute('UPDATE user_applications SET is_active = 0 WHERE user_id = ?', [$userId]);
        $z = self::nextZIndex($userId);
        Database::execute(
            'UPDATE user_applications SET is_active = 1, is_minimized = 0, z_index = ? WHERE id = ? AND user_id = ?',
            [$z, $id, $userId]
        );
    }

    public static function maximize(int $userId, int $id, int $w, int $h): void
    {
        Database::execute(
            'UPDATE user_applications SET size_w = ?, size_h = ?, position_x = 0, position_y = 0 WHERE id = ? AND user_id = ?',
            [$w, $h, $id, $userId]
        );
    }

    public static function restore(int $userId, int $id, int $w, int $h, int $x, int $y): void
    {
        Database::execute(
            'UPDATE user_applications SET size_w = ?, size_h = ?, position_x = ?, position_y = ? WHERE id = ? AND user_id = ?',
            [$w, $h, $x, $y, $id, $userId]
        );
    }

    public static function minimize(int $userId, int $id): void
    {
        Database::execute(
            'UPDATE user_applications SET is_minimized = 1, is_active = 0 WHERE id = ? AND user_id = ?',
            [$id, $userId]
        );
    }

    public static function deactivateAll(int $userId): void
    {
        Database::execute('UPDATE user_applications SET is_active = 0 WHERE user_id = ?', [$userId]);
    }

    private static function nextZIndex(int $userId): int
    {
        $row = Database::fetchOne(
            'SELECT COALESCE(MAX(z_index), 0) AS m FROM user_applications WHERE user_id = ?',
            [$userId]
        );
        return ((int) ($row['m'] ?? 0)) + 1;
    }
}
