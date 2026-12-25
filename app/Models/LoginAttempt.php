<?php
declare(strict_types=1);
namespace App\Models;

use App\Core\Database;

final class LoginAttempt
{
    public static function record(string $email, string $ip): void
    {
        Database::insert(
            'INSERT INTO login_attempts (email, ip_address) VALUES (?, ?)',
            [strtolower($email), $ip]
        );
    }

    public static function countRecent(string $email, string $ip, int $windowSeconds): int
    {
        $row = Database::fetchOne(
            'SELECT COUNT(*) AS c FROM login_attempts
             WHERE email = ? AND ip_address = ?
               AND attempted_at > DATE_SUB(NOW(), INTERVAL ? SECOND)',
            [strtolower($email), $ip, $windowSeconds]
        );
        return (int) ($row['c'] ?? 0);
    }

    public static function clear(string $email, string $ip): void
    {
        Database::execute(
            'DELETE FROM login_attempts WHERE email = ? AND ip_address = ?',
            [strtolower($email), $ip]
        );
    }
}
