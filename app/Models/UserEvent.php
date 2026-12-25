<?php
declare(strict_types=1);
namespace App\Models;

use App\Core\Database;

final class UserEvent
{
    public static function forMonth(int $userId, int $year, int $month): array
    {
        $start = sprintf('%04d-%02d-01 00:00:00', $year, $month);
        $end = date('Y-m-t 23:59:59', strtotime($start));
        return Database::fetchAll(
            'SELECT * FROM user_events WHERE user_id = ? AND starts_at BETWEEN ? AND ? ORDER BY starts_at ASC',
            [$userId, $start, $end]
        );
    }

    public static function upcoming(int $userId, int $limit = 10): array
    {
        return Database::fetchAll(
            'SELECT * FROM user_events WHERE user_id = ? AND starts_at >= NOW() ORDER BY starts_at ASC LIMIT ' . (int) $limit,
            [$userId]
        );
    }

    public static function all(int $userId): array
    {
        return Database::fetchAll('SELECT * FROM user_events WHERE user_id = ? ORDER BY starts_at DESC LIMIT 200', [$userId]);
    }

    public static function findForUser(int $userId, int $id): ?array
    {
        return Database::fetchOne('SELECT * FROM user_events WHERE id = ? AND user_id = ?', [$id, $userId]);
    }

    public static function create(int $userId, array $data): int
    {
        return Database::insert(
            'INSERT INTO user_events (user_id, title, description, category, starts_at, ends_at, all_day)
             VALUES (?, ?, ?, ?, ?, ?, ?)',
            [
                $userId, $data['title'], $data['description'] ?? null,
                $data['category'] ?? 'general', $data['starts_at'],
                $data['ends_at'] ?? null, !empty($data['all_day']) ? 1 : 0,
            ]
        );
    }

    public static function update(int $userId, int $id, array $data): void
    {
        Database::execute(
            'UPDATE user_events SET title = ?, description = ?, category = ?, starts_at = ?, ends_at = ?, all_day = ?, updated_at = CURRENT_TIMESTAMP WHERE id = ? AND user_id = ?',
            [
                $data['title'], $data['description'] ?? null,
                $data['category'] ?? 'general', $data['starts_at'],
                $data['ends_at'] ?? null, !empty($data['all_day']) ? 1 : 0,
                $id, $userId,
            ]
        );
    }

    public static function delete(int $userId, int $id): void
    {
        Database::execute('DELETE FROM user_events WHERE id = ? AND user_id = ?', [$id, $userId]);
    }

    public static function count(int $userId): int
    {
        return (int) (Database::fetchOne('SELECT COUNT(*) AS c FROM user_events WHERE user_id = ?', [$userId])['c'] ?? 0);
    }
}
