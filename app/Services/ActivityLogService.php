<?php
declare(strict_types=1);
namespace App\Services;

use App\Core\Database;

final class ActivityLogService
{
    public static function log(
        ?int $userId,
        string $action,
        ?string $subjectType = null,
        ?int $subjectId = null,
        array $details = [],
        string $ip = ''
    ): void {
        try {
            Database::insert(
                'INSERT INTO user_activity_logs (user_id, action, subject_type, subject_id, details, ip_address)
                 VALUES (?, ?, ?, ?, ?, ?)',
                [
                    $userId,
                    $action,
                    $subjectType,
                    $subjectId,
                    $details ? json_encode($details, JSON_UNESCAPED_UNICODE) : null,
                    $ip,
                ]
            );
        } catch (\Throwable $e) {
            error_log('[ActivityLog] ' . $e->getMessage());
        }
    }
}
