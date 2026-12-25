<?php
declare(strict_types=1);
namespace App\Services;

use App\Core\Database;
use App\Models\UserFile;

final class StorageService
{
    public static function forUser(int $userId): array
    {
        $stats = UserFile::stats($userId);
        $limitMb = (int) ((require BASE_PATH . '/config/security.php')['storage']['limit_mb'] ?? 256);
        $limitBytes = $limitMb * 1024 * 1024;
        $used = $stats['size'];
        $free = max(0, $limitBytes - $used);
        return [
            'files' => $stats['files'],
            'folders' => $stats['folders'],
            'trash' => $stats['trash'],
            'used_bytes' => $used,
            'free_bytes' => $free,
            'limit_bytes' => $limitBytes,
            'percent_used' => $limitBytes > 0 ? round($used / $limitBytes * 100, 1) : 0,
        ];
    }

    public static function globalStats(): array
    {
        $u = (int) (Database::fetchOne("SELECT COUNT(*) AS c FROM users")['c'] ?? 0);
        $f = (int) (Database::fetchOne("SELECT COUNT(*) AS c FROM user_files WHERE kind = 'file' AND is_trashed = 0")['c'] ?? 0);
        $folders = (int) (Database::fetchOne("SELECT COUNT(*) AS c FROM user_files WHERE kind = 'folder' AND is_trashed = 0")['c'] ?? 0);
        $size = (int) (Database::fetchOne("SELECT COALESCE(SUM(size_bytes), 0) AS s FROM user_files WHERE is_trashed = 0")['s'] ?? 0);
        $notes = (int) (Database::fetchOne("SELECT COUNT(*) AS c FROM user_notes")['c'] ?? 0);
        $events = (int) (Database::fetchOne("SELECT COUNT(*) AS c FROM user_events")['c'] ?? 0);
        $images = (int) (Database::fetchOne("SELECT COUNT(*) AS c FROM gallery_images")['c'] ?? 0);
        $notifs = (int) (Database::fetchOne("SELECT COUNT(*) AS c FROM user_notifications")['c'] ?? 0);

        return [
            'users' => $u,
            'files' => $f,
            'folders' => $folders,
            'total_size' => $size,
            'notes' => $notes,
            'events' => $events,
            'images' => $images,
            'notifs' => $notifs,
        ];
    }

    public static function recentActivity(int $limit = 10): array
    {
        return Database::fetchAll(
            "SELECT a.*, u.username FROM user_activity_logs a
             LEFT JOIN users u ON u.id = a.user_id
             ORDER BY a.created_at DESC LIMIT " . (int) $limit
        );
    }
}
