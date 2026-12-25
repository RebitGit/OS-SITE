<?php
declare(strict_types=1);
namespace App\Models;

use App\Core\Database;

final class PasswordResetToken
{
    public static function create(int $userId, string $rawToken, int $ttlMinutes): void
    {
        $hash = hash('sha256', $rawToken);
        Database::execute('DELETE FROM password_reset_tokens WHERE user_id = ? AND used_at IS NULL', [$userId]);
        Database::insert(
            'INSERT INTO password_reset_tokens (user_id, token_hash, expires_at)
             VALUES (?, ?, DATE_ADD(NOW(), INTERVAL ? MINUTE))',
            [$userId, $hash, $ttlMinutes]
        );
    }

    public static function findValid(string $rawToken): ?array
    {
        $hash = hash('sha256', $rawToken);
        return Database::fetchOne(
            'SELECT * FROM password_reset_tokens
             WHERE token_hash = ? AND used_at IS NULL AND expires_at > NOW()',
            [$hash]
        );
    }

    public static function markUsed(int $id): void
    {
        Database::execute('UPDATE password_reset_tokens SET used_at = NOW() WHERE id = ?', [$id]);
    }
}
