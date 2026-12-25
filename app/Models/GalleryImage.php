<?php
declare(strict_types=1);
namespace App\Models;

use App\Core\Database;

final class GalleryImage
{
    public static function listForUser(int $userId, ?string $category = null, string $sort = 'date_desc'): array
    {
        $sql = 'SELECT * FROM gallery_images WHERE user_id = ?';
        $params = [$userId];
        if ($category && $category !== 'all') {
            $sql .= ' AND category = ?';
            $params[] = $category;
        }
        $order = match($sort) {
            'name_asc' => 'original_name ASC',
            'name_desc' => 'original_name DESC',
            'size_desc' => 'size_bytes DESC',
            default => 'created_at DESC',
        };
        $sql .= ' ORDER BY ' . $order;
        return Database::fetchAll($sql, $params);
    }

    public static function findForUser(int $userId, int $id): ?array
    {
        return Database::fetchOne('SELECT * FROM gallery_images WHERE id = ? AND user_id = ?', [$id, $userId]);
    }

    public static function create(int $userId, array $data): int
    {
        return Database::insert(
            'INSERT INTO gallery_images (user_id, title, description, category, original_name, storage_name, mime_type, size_bytes, width, height)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
            [
                $userId, $data['title'] ?? '', $data['description'] ?? '',
                $data['category'] ?? 'general', $data['original_name'],
                $data['storage_name'], $data['mime_type'], $data['size_bytes'],
                $data['width'] ?? null, $data['height'] ?? null,
            ]
        );
    }

    public static function delete(int $userId, int $id): ?string
    {
        $img = self::findForUser($userId, $id);
        if (!$img) return null;
        Database::execute('DELETE FROM gallery_images WHERE id = ? AND user_id = ?', [$id, $userId]);
        return $img['storage_name'];
    }

    public static function count(int $userId): int
    {
        return (int) (Database::fetchOne('SELECT COUNT(*) AS c FROM gallery_images WHERE user_id = ?', [$userId])['c'] ?? 0);
    }
}
