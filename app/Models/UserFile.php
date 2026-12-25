<?php
declare(strict_types=1);
namespace App\Models;

use App\Core\Database;

final class UserFile
{
    public static function find(int $id): ?array
    {
        return Database::fetchOne('SELECT * FROM user_files WHERE id = ?', [$id]);
    }

    public static function findForUser(int $id, int $userId): ?array
    {
        return Database::fetchOne(
            'SELECT * FROM user_files WHERE id = ? AND user_id = ?',
            [$id, $userId]
        );
    }

    public static function getRoot(int $userId): ?array
    {
        return Database::fetchOne(
            "SELECT * FROM user_files WHERE user_id = ? AND parent_id IS NULL AND kind = 'folder'",
            [$userId]
        );
    }

    public static function children(int $userId, ?int $parentId): array
    {
        if ($parentId === null) {
            return Database::fetchAll(
                'SELECT * FROM user_files WHERE user_id = ? AND parent_id IS NULL AND is_trashed = 0 ORDER BY kind DESC, name ASC',
                [$userId]
            );
        }
        return Database::fetchAll(
            'SELECT * FROM user_files WHERE user_id = ? AND parent_id = ? AND is_trashed = 0 ORDER BY kind DESC, name ASC',
            [$userId, $parentId]
        );
    }

    public static function trash(int $userId): array
    {
        return Database::fetchAll(
            'SELECT * FROM user_files WHERE user_id = ? AND is_trashed = 1 ORDER BY trashed_at DESC',
            [$userId]
        );
    }

    public static function createFolder(int $userId, ?int $parentId, string $name): int
    {
        return Database::insert(
            "INSERT INTO user_files (user_id, parent_id, kind, name) VALUES (?, ?, 'folder', ?)",
            [$userId, $parentId, $name]
        );
    }

    public static function createFile(
        int $userId,
        ?int $parentId,
        string $name,
        string $extension,
        string $mimeType,
        int $size,
        string $storageName
    ): int {
        return Database::insert(
            "INSERT INTO user_files
             (user_id, parent_id, kind, name, extension, mime_type, size_bytes, storage_name)
             VALUES (?, ?, 'file', ?, ?, ?, ?, ?)",
            [$userId, $parentId, $name, $extension, $mimeType, $size, $storageName]
        );
    }

    public static function rename(int $id, int $userId, string $newName, ?string $ext): void
    {
        Database::execute(
            'UPDATE user_files SET name = ?, extension = ?, updated_at = CURRENT_TIMESTAMP WHERE id = ? AND user_id = ?',
            [$newName, $ext, $id, $userId]
        );
    }

    public static function move(int $id, int $userId, ?int $newParentId): void
    {
        Database::execute(
            'UPDATE user_files SET parent_id = ?, updated_at = CURRENT_TIMESTAMP WHERE id = ? AND user_id = ?',
            [$newParentId, $id, $userId]
        );
    }

    public static function toTrash(int $id, int $userId): void
    {
        Database::execute(
            'UPDATE user_files SET is_trashed = 1, trashed_at = CURRENT_TIMESTAMP WHERE id = ? AND user_id = ?',
            [$id, $userId]
        );
    }

    public static function restore(int $id, int $userId): void
    {
        Database::execute(
            'UPDATE user_files SET is_trashed = 0, trashed_at = NULL WHERE id = ? AND user_id = ?',
            [$id, $userId]
        );
    }

    public static function purge(int $id, int $userId): ?string
    {
        $file = self::findForUser($id, $userId);
        if (!$file) return null;
        $storageName = $file['storage_name'];
        Database::execute('DELETE FROM user_files WHERE id = ? AND user_id = ?', [$id, $userId]);
        return $storageName;
    }

    public static function purgeAllTrashed(int $userId): array
    {
        $items = Database::fetchAll(
            "SELECT storage_name FROM user_files WHERE user_id = ? AND is_trashed = 1 AND kind = 'file'",
            [$userId]
        );
        Database::execute('DELETE FROM user_files WHERE user_id = ? AND is_trashed = 1', [$userId]);
        return array_column($items, 'storage_name');
    }

    public static function nameExists(int $userId, ?int $parentId, string $name, ?int $excludeId = null): bool
    {
        if ($parentId === null) {
            $sql = 'SELECT id FROM user_files WHERE user_id = ? AND parent_id IS NULL AND name = ? AND is_trashed = 0';
            $params = [$userId, $name];
        } else {
            $sql = 'SELECT id FROM user_files WHERE user_id = ? AND parent_id = ? AND name = ? AND is_trashed = 0';
            $params = [$userId, $parentId, $name];
        }
        if ($excludeId !== null) {
            $sql .= ' AND id <> ?';
            $params[] = $excludeId;
        }
        return Database::fetchOne($sql, $params) !== null;
    }

    public static function isInside(int $maybeChildId, int $maybeAncestorId): bool
    {
        $current = self::find($maybeChildId);
        $guard = 0;
        while ($current && $guard < 100) {
            if ((int) $current['id'] === $maybeAncestorId) return true;
            if ($current['parent_id'] === null) return false;
            $current = self::find((int) $current['parent_id']);
            $guard++;
        }
        return false;
    }

    public static function breadcrumbs(int $userId, int $folderId): array
    {
        $path = [];
        $current = self::findForUser($folderId, $userId);
        $guard = 0;
        while ($current && $guard < 100) {
            array_unshift($path, $current);
            if ($current['parent_id'] === null) break;
            $current = self::find((int) $current['parent_id']);
            $guard++;
        }
        return $path;
    }

    public static function search(int $userId, string $query, string $type = 'all'): array
    {
        $like = '%' . $query . '%';
        $sql = 'SELECT * FROM user_files WHERE user_id = ? AND is_trashed = 0 AND name LIKE ?';
        $params = [$userId, $like];
        if ($type === 'folder') {
            $sql .= " AND kind = 'folder'";
        } elseif ($type === 'file') {
            $sql .= " AND kind = 'file'";
        }
        $sql .= ' ORDER BY kind DESC, name ASC LIMIT 200';
        return Database::fetchAll($sql, $params);
    }

    public static function childrenFiltered(int $userId, ?int $parentId, string $type, string $sort): array
    {
        $items = self::children($userId, $parentId);

        if ($type === 'folder') {
            $items = array_values(array_filter($items, fn($i) => $i['kind'] === 'folder'));
        } elseif ($type === 'file') {
            $items = array_values(array_filter($items, fn($i) => $i['kind'] === 'file'));
        }

        usort($items, function ($a, $b) use ($sort) {
            switch ($sort) {
                case 'name_desc': return strcasecmp($b['name'], $a['name']);
                case 'size_asc':  return (int) $a['size_bytes'] <=> (int) $b['size_bytes'];
                case 'size_desc': return (int) $b['size_bytes'] <=> (int) $a['size_bytes'];
                case 'date_asc':  return strcmp($a['created_at'], $b['created_at']);
                case 'date_desc': return strcmp($b['created_at'], $a['created_at']);
                default:          return strcasecmp($a['name'], $b['name']);
            }
        });
        return $items;
    }

    public static function stats(int $userId): array
    {
        $folders = (int) (Database::fetchOne(
            "SELECT COUNT(*) AS c FROM user_files WHERE user_id = ? AND kind = 'folder' AND is_trashed = 0",
            [$userId]
        )['c'] ?? 0);
        $files = (int) (Database::fetchOne(
            "SELECT COUNT(*) AS c FROM user_files WHERE user_id = ? AND kind = 'file' AND is_trashed = 0",
            [$userId]
        )['c'] ?? 0);
        $size = (int) (Database::fetchOne(
            'SELECT COALESCE(SUM(size_bytes), 0) AS s FROM user_files WHERE user_id = ? AND is_trashed = 0',
            [$userId]
        )['s'] ?? 0);
        $trash = (int) (Database::fetchOne(
            'SELECT COUNT(*) AS c FROM user_files WHERE user_id = ? AND is_trashed = 1',
            [$userId]
        )['c'] ?? 0);
        return [
            'folders' => $folders,
            'files'   => $files,
            'size'    => $size,
            'trash'   => $trash,
        ];
    }
}
