<?php
declare(strict_types=1);
namespace App\Models;

use App\Core\Database;

final class UserNote
{
    public static function listForUser(int $userId, ?string $category = null, ?string $search = null): array
    {
        $sql = 'SELECT * FROM user_notes WHERE user_id = ?';
        $params = [$userId];
        if ($category && $category !== 'all') {
            $sql .= ' AND category = ?';
            $params[] = $category;
        }
        if ($search) {
            $sql .= ' AND (title LIKE ? OR body LIKE ?)';
            $like = '%' . $search . '%';
            $params[] = $like; $params[] = $like;
        }
        $sql .= ' ORDER BY is_pinned DESC, updated_at DESC';
        return Database::fetchAll($sql, $params);
    }

    public static function findForUser(int $userId, int $id): ?array
    {
        return Database::fetchOne('SELECT * FROM user_notes WHERE id = ? AND user_id = ?', [$id, $userId]);
    }

    public static function create(int $userId, array $data): int
    {
        return Database::insert(
            'INSERT INTO user_notes (user_id, title, body, category, color, is_pinned)
             VALUES (?, ?, ?, ?, ?, ?)',
            [
                $userId, $data['title'] ?? '', $data['body'] ?? '',
                $data['category'] ?? 'general', $data['color'] ?? '#6C8CFF',
                !empty($data['is_pinned']) ? 1 : 0,
            ]
        );
    }

    public static function update(int $userId, int $id, array $data): void
    {
        Database::execute(
            'UPDATE user_notes SET title = ?, body = ?, category = ?, color = ?, is_pinned = ?, updated_at = CURRENT_TIMESTAMP WHERE id = ? AND user_id = ?',
            [
                $data['title'] ?? '', $data['body'] ?? '',
                $data['category'] ?? 'general', $data['color'] ?? '#6C8CFF',
                !empty($data['is_pinned']) ? 1 : 0, $id, $userId,
            ]
        );
    }

    public static function delete(int $userId, int $id): void
    {
        Database::execute('DELETE FROM user_notes WHERE id = ? AND user_id = ?', [$id, $userId]);
    }

    public static function togglePin(int $userId, int $id): void
    {
        Database::execute('UPDATE user_notes SET is_pinned = 1 - is_pinned WHERE id = ? AND user_id = ?', [$id, $userId]);
    }

    public static function count(int $userId): int
    {
        return (int) (Database::fetchOne('SELECT COUNT(*) AS c FROM user_notes WHERE user_id = ?', [$userId])['c'] ?? 0);
    }
}
