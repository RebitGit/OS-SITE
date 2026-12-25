<?php
declare(strict_types=1);
namespace App\Models;

use App\Core\Database;

final class UserSession
{
    public static function register(int $userId, string $sessionId, string $ip, string $ua): void
    {
        Database::execute('DELETE FROM user_sessions WHERE session_id = ?', [$sessionId]);
        Database::insert(
            'INSERT INTO user_sessions (user_id, session_id, ip_address, user_agent, last_activity)
             VALUES (?, ?, ?, ?, CURRENT_TIMESTAMP)',
            [$userId, $sessionId, $ip, $ua]
        );
    }

    public static function touch(string $sessionId): void
    {
        Database::execute('UPDATE user_sessions SET last_activity = CURRENT_TIMESTAMP WHERE session_id = ?', [$sessionId]);
    }

    public static function isActive(int $userId, string $sessionId): bool
    {
        $row = Database::fetchOne(
            'SELECT id FROM user_sessions WHERE user_id = ? AND session_id = ?',
            [$userId, $sessionId]
        );
        return $row !== null;
    }

    public static function listForUser(int $userId): array
    {
        return Database::fetchAll(
            'SELECT * FROM user_sessions WHERE user_id = ? ORDER BY last_activity DESC',
            [$userId]
        );
    }

    public static function revoke(int $userId, int $id): void
    {
        Database::execute('DELETE FROM user_sessions WHERE id = ? AND user_id = ?', [$id, $userId]);
    }

    public static function revokeBySessionId(int $userId, string $sessionId): void
    {
        Database::execute('DELETE FROM user_sessions WHERE user_id = ? AND session_id = ?', [$userId, $sessionId]);
    }

    public static function revokeAllExcept(int $userId, string $currentSessionId): void
    {
        Database::execute('DELETE FROM user_sessions WHERE user_id = ? AND session_id <> ?', [$userId, $currentSessionId]);
    }
}
