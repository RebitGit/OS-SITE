<?php
declare(strict_types=1);
namespace App\Models;

use App\Core\Database;

final class EditorDocument
{
    public static function openTabs(int $userId): array
    {
        return Database::fetchAll(
            'SELECT * FROM editor_documents WHERE user_id = ? AND is_open_tab = 1 ORDER BY tab_order ASC',
            [$userId]
        );
    }

    public static function findForUser(int $userId, int $id): ?array
    {
        return Database::fetchOne(
            'SELECT * FROM editor_documents WHERE id = ? AND user_id = ?',
            [$id, $userId]
        );
    }

    public static function openFromFile(int $userId, array $file, string $content): int
    {
        $existing = Database::fetchOne(
            'SELECT id FROM editor_documents WHERE user_id = ? AND file_id = ? AND is_open_tab = 1',
            [$userId, (int) $file['id']]
        );
        if ($existing) {
            Database::execute(
                'UPDATE editor_documents SET content = ?, is_dirty = 0, updated_at = CURRENT_TIMESTAMP WHERE id = ?',
                [$content, (int) $existing['id']]
            );
            return (int) $existing['id'];
        }
        $order = (int) (Database::fetchOne(
            'SELECT COALESCE(MAX(tab_order), 0) AS m FROM editor_documents WHERE user_id = ?',
            [$userId]
        )['m'] ?? 0) + 1;
        return Database::insert(
            'INSERT INTO editor_documents (user_id, file_id, title, content, is_open_tab, tab_order)
             VALUES (?, ?, ?, ?, 1, ?)',
            [$userId, (int) $file['id'], $file['name'], $content, $order]
        );
    }

    public static function createNew(int $userId, string $title = 'Untitled.txt'): int
    {
        $order = (int) (Database::fetchOne(
            'SELECT COALESCE(MAX(tab_order), 0) AS m FROM editor_documents WHERE user_id = ?',
            [$userId]
        )['m'] ?? 0) + 1;
        return Database::insert(
            'INSERT INTO editor_documents (user_id, file_id, title, content, is_open_tab, tab_order)
             VALUES (?, NULL, ?, "", 1, ?)',
            [$userId, $title, $order]
        );
    }

    public static function save(int $userId, int $id, string $content): void
    {
        $doc = self::findForUser($userId, $id);
        if (!$doc) return;
        Database::execute(
            'UPDATE editor_documents SET content = ?, is_dirty = 0, updated_at = CURRENT_TIMESTAMP WHERE id = ? AND user_id = ?',
            [$content, $id, $userId]
        );

        if ($doc['file_id'] !== null) {
            $file = UserFile::findForUser((int) $doc['file_id'], $userId);
            if ($file && $file['kind'] === 'file' && $file['storage_name']) {
                $bytes = \App\Services\FileSystemService::write($userId, $file['storage_name'], $content);
                Database::execute(
                    'UPDATE user_files SET size_bytes = ?, updated_at = CURRENT_TIMESTAMP WHERE id = ?',
                    [$bytes, (int) $file['id']]
                );
            }
        }
    }

    /** Переименовать документ (меняет title и имя связанного файла в ФС). */
    public static function rename(int $userId, int $id, string $newTitle): void
    {
        $doc = self::findForUser($userId, $id);
        if (!$doc) return;
        $newTitle = trim($newTitle);
        if ($newTitle === '') $newTitle = 'Untitled.txt';
        if (!\Path::isSafeName($newTitle)) return;

        Database::execute(
            'UPDATE editor_documents SET title = ?, updated_at = CURRENT_TIMESTAMP WHERE id = ? AND user_id = ?',
            [$newTitle, $id, $userId]
        );

        // Если связан с файлом — переименовать и его
        if ($doc['file_id'] !== null) {
            $file = UserFile::findForUser((int) $doc['file_id'], $userId);
            if ($file) {
                $ext = \Path::extension($newTitle);
                Database::execute(
                    'UPDATE user_files SET name = ?, extension = ?, updated_at = CURRENT_TIMESTAMP WHERE id = ? AND user_id = ?',
                    [$newTitle, $ext ?: null, (int) $file['id'], $userId]
                );
            }
        }
    }

    /** Сохранить как новый файл в ФС. */
    public static function saveAs(int $userId, int $docId, string $title, string $content): int
    {
        $doc = self::findForUser($userId, $docId);
        if (!$doc) return 0;

        $title = trim($title);
        if ($title === '') $title = 'Untitled.txt';
        if (!\Path::isSafeName($title)) return 0;

        // Найти корневую папку
        $root = UserFile::getRoot($userId);
        if (!$root) return 0;

        // Уникальное имя
        $name = $title;
        if (UserFile::nameExists($userId, (int) $root['id'], $name)) {
            $ext = \Path::extension($name);
            $base = $ext !== '' ? substr($name, 0, -strlen($ext) - 1) : $name;
            for ($i = 1; $i < 100; $i++) {
                $cand = $base . ' (' . $i . ')' . ($ext !== '' ? '.' . $ext : '');
                if (!UserFile::nameExists($userId, (int) $root['id'], $cand)) {
                    $name = $cand;
                    break;
                }
            }
        }

        // Создать файл в ФС
        $ext = \Path::extension($name);
        $storageName = \Str::uuid4();
        $bytes = \App\Services\FileSystemService::write($userId, $storageName, $content);
        $fileId = UserFile::createFile(
            $userId, (int) $root['id'], $name, $ext, 'text/plain', $bytes, $storageName
        );

        // Обновить документ — теперь он связан с новым файлом
        Database::execute(
            'UPDATE editor_documents SET file_id = ?, title = ?, content = ?, updated_at = CURRENT_TIMESTAMP WHERE id = ? AND user_id = ?',
            [$fileId, $name, $content, $docId, $userId]
        );

        return $fileId;
    }

    public static function closeTab(int $userId, int $id): void
    {
        Database::execute('DELETE FROM editor_documents WHERE id = ? AND user_id = ?', [$id, $userId]);
    }

    /** Все текстовые файлы пользователя (для «Открыть»). */
    public static function listAvailableFiles(int $userId): array
    {
        return Database::fetchAll(
            "SELECT id, name, extension, size_bytes, updated_at
             FROM user_files
             WHERE user_id = ? AND kind = 'file' AND is_trashed = 0
               AND (extension IN ('txt','md','log','csv','json','xml','html','css','js','php','ini','yml','yaml') OR extension IS NULL)
             ORDER BY name ASC LIMIT 100",
            [$userId]
        );
    }
}
