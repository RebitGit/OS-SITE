<?php
declare(strict_types=1);
namespace App\Models;

use App\Core\Database;

final class User
{
    public static function find(int $id): ?array
    {
        return Database::fetchOne('SELECT * FROM users WHERE id = ?', [$id]);
    }

    public static function findByEmail(string $email): ?array
    {
        return Database::fetchOne('SELECT * FROM users WHERE email = ?', [strtolower($email)]);
    }

    public static function findByUsername(string $username): ?array
    {
        return Database::fetchOne('SELECT * FROM users WHERE username = ?', [$username]);
    }

    public static function create(array $data): int
    {
        return Database::insert(
            'INSERT INTO users (username, email, password_hash, display_name, role, status, email_verified)
             VALUES (?, ?, ?, ?, ?, ?, ?)',
            [
                $data['username'],
                strtolower($data['email']),
                $data['password_hash'],
                $data['display_name'] ?? $data['username'],
                $data['role'] ?? 'user',
                $data['status'] ?? 'active',
                $data['email_verified'] ?? 0,
            ]
        );
    }

    public static function verifyPassword(array $user, string $password): bool
    {
        return password_verify($password, $user['password_hash']);
    }

    public static function updatePassword(int $id, string $newHash): void
    {
        Database::execute(
            'UPDATE users SET password_hash = ?, updated_at = CURRENT_TIMESTAMP WHERE id = ?',
            [$newHash, $id]
        );
    }

    public static function updateProfile(int $id, array $data): void
    {
        Database::execute(
            'UPDATE users SET display_name = ?, bio = ?, updated_at = CURRENT_TIMESTAMP WHERE id = ?',
            [
                $data['display_name'] ?? '',
                $data['bio'] ?? '',
                $id,
            ]
        );
    }

    public static function touchLogin(int $id): void
    {
        Database::execute('UPDATE users SET last_login_at = CURRENT_TIMESTAMP WHERE id = ?', [$id]);
    }

    public static function block(int $id): void
    {
        Database::execute('UPDATE users SET status = ? WHERE id = ?', ['blocked', $id]);
    }

    public static function unblock(int $id): void
    {
        Database::execute('UPDATE users SET status = ? WHERE id = ?', ['active', $id]);
    }

    public static function changeRole(int $id, string $role): void
    {
        Database::execute('UPDATE users SET role = ? WHERE id = ?', [$role, $id]);
    }

    public static function all(): array
    {
        return Database::fetchAll('SELECT * FROM users ORDER BY created_at DESC');
    }

    public static function count(): int
    {
        return (int) (Database::fetchOne('SELECT COUNT(*) AS c FROM users')['c'] ?? 0);
    }
}
