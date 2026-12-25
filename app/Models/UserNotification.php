<?php
declare(strict_types=1);
namespace App\Models;

use App\Core\Database;

final class UserNotification
{
    public static function push(
        int $userId,
        string $type,
        string $title,
        string $body = '',
        string $level = 'info'
    ): int {
        return Database::insert(
            'INSERT INTO user_notifications (user_id, type, title, body, level)
             VALUES (?, ?, ?, ?, ?)',
            [$userId, $type, $title, $body, $level]
        );
    }

    public static function listForUser(int $userId, int $limit = 50): array
    {
        return Database::fetchAll(
            'SELECT * FROM user_notifications WHERE user_id = ? ORDER BY created_at DESC LIMIT ' . (int) $limit,
            [$userId]
        );
    }

    public static function unreadCount(int $userId): int
    {
        $row = Database::fetchOne(
            'SELECT COUNT(*) AS c FROM user_notifications WHERE user_id = ? AND is_read = 0',
            [$userId]
        );
        return (int) ($row['c'] ?? 0);
    }

    public static function markRead(int $userId, int $id): void
    {
        Database::execute(
            'UPDATE user_notifications SET is_read = 1 WHERE id = ? AND user_id = ?',
            [$id, $userId]
        );
    }

    public static function markAllRead(int $userId): void
    {
        Database::execute('UPDATE user_notifications SET is_read = 1 WHERE user_id = ?', [$userId]);
    }

    public static function delete(int $userId, int $id): void
    {
        Database::execute('DELETE FROM user_notifications WHERE id = ? AND user_id = ?', [$id, $userId]);
    }
}
