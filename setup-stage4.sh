#!/usr/bin/env bash
set -e

echo "🚀 NEXUS OS — Этап 4: NEXUS Files"
echo ""

# ============================================================
# 1. app/Models/UserFile.php
# ============================================================
cat > app/Models/UserFile.php <<'PHPEOF'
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
            'SELECT * FROM user_files WHERE user_id = ? AND parent_id IS NULL AND kind = "folder"',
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
            'INSERT INTO user_files (user_id, parent_id, kind, name) VALUES (?, ?, "folder", ?)',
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
            'INSERT INTO user_files
             (user_id, parent_id, kind, name, extension, mime_type, size_bytes, storage_name)
             VALUES (?, ?, "file", ?, ?, ?, ?, ?)',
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
            'SELECT storage_name FROM user_files WHERE user_id = ? AND is_trashed = 1 AND kind = "file"',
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
        // Проверка, что maybeChildId не является потомком maybeAncestorId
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
            $sql .= ' AND kind = "folder"';
        } elseif ($type === 'file') {
            $sql .= ' AND kind = "file"';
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
            'SELECT COUNT(*) AS c FROM user_files WHERE user_id = ? AND kind = "folder" AND is_trashed = 0',
            [$userId]
        )['c'] ?? 0);
        $files = (int) (Database::fetchOne(
            'SELECT COUNT(*) AS c FROM user_files WHERE user_id = ? AND kind = "file" AND is_trashed = 0',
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
PHPEOF

# ============================================================
# 2. app/Services/FileSystemService.php
# ============================================================
cat > app/Services/FileSystemService.php <<'PHPEOF'
<?php
declare(strict_types=1);
namespace App\Services;

use App\Core\Database;
use App\Exceptions\StorageException;
use App\Models\UserFile;

final class FileSystemService
{
    /** Абсолютный путь к папке пользователя в хранилище. */
    public static function userStorageDir(int $userId): string
    {
        $dir = BASE_PATH . '/storage/user_files/' . $userId;
        if (!is_dir($dir)) {
            @mkdir($dir, 0775, true);
        }
        return $dir;
    }

    /** Абсолютный путь к файлу по storage_name. */
    public static function filePath(int $userId, string $storageName): string
    {
        if (!preg_match('/^[a-f0-9-]{36}$/', $storageName)) {
            throw new StorageException('Invalid storage name');
        }
        return self::userStorageDir($userId) . '/' . $storageName;
    }

    /** Прочитать содержимое файла. */
    public static function read(int $userId, array $file): string
    {
        if ($file['kind'] !== 'file' || empty($file['storage_name'])) {
            throw new StorageException('Not a file');
        }
        $path = self::filePath($userId, $file['storage_name']);
        if (!is_file($path)) {
            return '';
        }
        $content = file_get_contents($path);
        if ($content === false) {
            throw new StorageException('Failed to read file');
        }
        return $content;
    }

    /** Записать содержимое (создать/перезаписать). */
    public static function write(int $userId, string $storageName, string $content): int
    {
        $path = self::filePath($userId, $storageName);
        $bytes = file_put_contents($path, $content);
        if ($bytes === false) {
            throw new StorageException('Failed to write file');
        }
        return $bytes;
    }

    /** Удалить физический файл с диска. */
    public static function deletePhysical(int $userId, ?string $storageName): void
    {
        if (!$storageName) return;
        try {
            $path = self::filePath($userId, $storageName);
            if (is_file($path)) {
                @unlink($path);
            }
        } catch (\Throwable $e) {
            error_log('[FS] ' . $e->getMessage());
        }
    }

    /** Создать папку. */
    public static function createFolder(int $userId, ?int $parentId, string $name): array
    {
        $name = trim($name);
        if (!\Path::isSafeName($name)) {
            throw new StorageException('Недопустимое имя папки');
        }
        if ($parentId !== null) {
            $parent = UserFile::findForUser($parentId, $userId);
            if (!$parent || $parent['kind'] !== 'folder' || (int) $parent['is_trashed'] === 1) {
                throw new StorageException('Родительская папка не найдена');
            }
        }
        if (UserFile::nameExists($userId, $parentId, $name)) {
            throw new StorageException('Папка с таким именем уже существует');
        }
        $id = UserFile::createFolder($userId, $parentId, $name);
        return UserFile::find($id);
    }

    /** Создать текстовый файл с содержимым. */
    public static function createTextFile(int $userId, ?int $parentId, string $name, string $content = ''): array
    {
        $name = trim($name);
        if (!\Path::isSafeName($name)) {
            throw new StorageException('Недопустимое имя файла');
        }
        if ($parentId !== null) {
            $parent = UserFile::findForUser($parentId, $userId);
            if (!$parent || $parent['kind'] !== 'folder' || (int) $parent['is_trashed'] === 1) {
                throw new StorageException('Родительская папка не найдена');
            }
        }
        if (UserFile::nameExists($userId, $parentId, $name)) {
            throw new StorageException('Файл с таким именем уже существует');
        }
        $ext = \Path::extension($name);
        $storageName = \Str::uuid4();
        $bytes = self::write($userId, $storageName, $content);
        $id = UserFile::createFile($userId, $parentId, $name, $ext, 'text/plain', $bytes, $storageName);
        return UserFile::find($id);
    }

    /** Переименовать. */
    public static function rename(int $userId, int $fileId, string $newName): array
    {
        $file = UserFile::findForUser($fileId, $userId);
        if (!$file) throw new StorageException('Файл не найден');

        $newName = trim($newName);
        if (!\Path::isSafeName($newName)) {
            throw new StorageException('Недопустимое имя');
        }
        if (UserFile::nameExists($userId, $file['parent_id'] !== null ? (int) $file['parent_id'] : null, $newName, $fileId)) {
            throw new StorageException('Имя уже занято');
        }

        $ext = $file['kind'] === 'file' ? \Path::extension($newName) : null;
        UserFile::rename($fileId, $userId, $newName, $ext);
        return UserFile::find($fileId);
    }

    /** Копировать файл/папку. */
    public static function copy(int $userId, int $fileId): array
    {
        $file = UserFile::findForUser($fileId, $userId);
        if (!$file) throw new StorageException('Файл не найден');

        $parentId = $file['parent_id'] !== null ? (int) $file['parent_id'] : null;
        $baseName = $file['name'];
        $newName = self::generateCopyName($userId, $parentId, $baseName);

        if ($file['kind'] === 'folder') {
            $newId = UserFile::createFolder($userId, $parentId, $newName);
            self::copyFolderContents($userId, $fileId, $newId);
            return UserFile::find($newId);
        }

        // Файл: копируем байты в новый UUID
        $newStorage = \Str::uuid4();
        $srcPath = self::filePath($userId, $file['storage_name'] ?? '');
        $dstPath = self::filePath($userId, $newStorage);
        if (!is_file($srcPath)) {
            throw new StorageException('Исходный файл не найден на диске');
        }
        if (!copy($srcPath, $dstPath)) {
            throw new StorageException('Не удалось скопировать файл');
        }
        $newId = UserFile::createFile(
            $userId, $parentId, $newName, $file['extension'] ?? '', $file['mime_type'] ?? '', (int) $file['size_bytes'], $newStorage
        );
        return UserFile::find($newId);
    }

    private static function copyFolderContents(int $userId, int $srcFolderId, int $dstFolderId): void
    {
        $children = UserFile::children($userId, $srcFolderId);
        foreach ($children as $child) {
            $newName = self::generateCopyName($userId, $dstFolderId, $child['name']);
            if ($child['kind'] === 'folder') {
                $newSub = UserFile::createFolder($userId, $dstFolderId, $newName);
                self::copyFolderContents($userId, (int) $child['id'], $newSub);
            } else {
                $newStorage = \Str::uuid4();
                $srcPath = self::filePath($userId, $child['storage_name'] ?? '');
                $dstPath = self::filePath($userId, $newStorage);
                if (is_file($srcPath)) {
                    copy($srcPath, $dstPath);
                }
                UserFile::createFile(
                    $userId, $dstFolderId, $newName, $child['extension'] ?? '',
                    $child['mime_type'] ?? '', (int) $child['size_bytes'], $newStorage
                );
            }
        }
    }

    private static function generateCopyName(int $userId, ?int $parentId, string $name): string
    {
        if (!UserFile::nameExists($userId, $parentId, $name)) {
            return $name;
        }
        $ext = \Path::extension($name);
        $base = $ext !== '' ? substr($name, 0, -strlen($ext) - 1) : $name;
        for ($i = 1; $i < 100; $i++) {
            $candidate = $base . ' (копия' . ($i > 1 ? ' ' . $i : '') . ')' . ($ext !== '' ? '.' . $ext : '');
            if (!UserFile::nameExists($userId, $parentId, $candidate)) {
                return $candidate;
            }
        }
        return $base . ' ' . \Str::random(4);
    }

    /** Переместить в другую папку. */
    public static function move(int $userId, int $fileId, int $targetFolderId): void
    {
        $file = UserFile::findForUser($fileId, $userId);
        if (!$file) throw new StorageException('Файл не найден');

        $target = UserFile::findForUser($targetFolderId, $userId);
        if (!$target || $target['kind'] !== 'folder' || (int) $target['is_trashed'] === 1) {
            throw new StorageException('Целевая папка не найдена');
        }
        if ($file['kind'] === 'folder' && UserFile::isInside($targetFolderId, $fileId)) {
            throw new StorageException('Нельзя переместить папку в саму себя');
        }
        if (UserFile::nameExists($userId, $targetFolderId, $file['name'], $fileId)) {
            throw new StorageException('В целевой папке уже есть файл с таким именем');
        }
        UserFile::move($fileId, $userId, $targetFolderId);
    }

    /** В корзину. */
    public static function toTrash(int $userId, int $fileId): void
    {
        $file = UserFile::findForUser($fileId, $userId);
        if (!$file) throw new StorageException('Файл не найден');
        if ($file['parent_id'] === null) {
            throw new StorageException('Нельзя удалить корневую папку');
        }
        UserFile::toTrash($fileId, $userId);
    }

    /** Восстановить из корзины. */
    public static function restore(int $userId, int $fileId): void
    {
        $file = UserFile::findForUser($fileId, $userId);
        if (!$file || (int) $file['is_trashed'] !== 1) {
            throw new StorageException('Файл не в корзине');
        }
        UserFile::restore($fileId, $userId);
    }

    /** Удалить окончательно (файл + байты). */
    public static function purge(int $userId, int $fileId): void
    {
        $file = UserFile::findForUser($fileId, $userId);
        if (!$file || (int) $file['is_trashed'] !== 1) {
            throw new StorageException('Файл не в корзине');
        }
        $storageName = UserFile::purge($fileId, $userId);
        self::deletePhysical($userId, $storageName);
    }

    /** Очистить корзину. */
    public static function emptyTrash(int $userId): int
    {
        $storageNames = UserFile::purgeAllTrashed($userId);
        foreach ($storageNames as $name) {
            self::deletePhysical($userId, $name);
        }
        return count($storageNames);
    }
}
PHPEOF

# ============================================================
# 3. app/Services/UploadService.php
# ============================================================
cat > app/Services/UploadService.php <<'PHPEOF'
<?php
declare(strict_types=1);
namespace App\Services;

use App\Exceptions\StorageException;
use App\Models\UserFile;

final class UploadService
{
    /**
     * Загрузить файл в папку пользователя.
     * Возвращает созданную запись user_files.
     */
    public static function upload(int $userId, ?int $parentId, array $file): array
    {
        $security = require BASE_PATH . '/config/security.php';
        $cfg = $security['upload'];

        if (($file['error'] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_OK) {
            throw new StorageException('Ошибка загрузки: код ' . ($file['error'] ?? '?'));
        }

        $maxBytes = $cfg['max_size_mb'] * 1024 * 1024;
        if ($file['size'] > $maxBytes) {
            throw new StorageException('Файл слишком большой (макс. ' . $cfg['max_size_mb'] . ' МБ)');
        }

        $originalName = trim((string) $file['name']);
        if (!\Path::isSafeName($originalName)) {
            throw new StorageException('Недопустимое имя файла');
        }

        $ext = \Path::extension($originalName);
        if ($ext === '') {
            throw new StorageException('Файл без расширения');
        }
        if (in_array($ext, $cfg['forbidden_ext'], true)) {
            throw new StorageException('Это расширение запрещено');
        }
        if (!in_array($ext, $cfg['allowed_ext'], true)) {
            throw new StorageException('Расширение .' . $ext . ' не разрешено');
        }

        // Реальный MIME через finfo
        $finfo = new \finfo(FILEINFO_MIME_TYPE);
        $mime = $finfo->file($file['tmp_name']) ?: 'application/octet-stream';

        // Проверка: если картинка — должна быть картинкой
        if (in_array($ext, ['png', 'jpg', 'jpeg', 'gif', 'webp'], true)) {
            if (!in_array($mime, $cfg['allowed_image_mime'], true)) {
                throw new StorageException('Файл не является корректным изображением');
            }
        }

        // Проверка на дубликат имени
        if ($parentId !== null) {
            $parent = UserFile::findForUser($parentId, $userId);
            if (!$parent || $parent['kind'] !== 'folder' || (int) $parent['is_trashed'] === 1) {
                throw new StorageException('Папка не найдена');
            }
        }
        $name = $originalName;
        if (UserFile::nameExists($userId, $parentId, $name)) {
            $name = self::uniqueName($userId, $parentId, $name);
        }

        // Сохраняем в storage с UUID
        $storageName = \Str::uuid4();
        $destPath = FileSystemService::userStorageDir($userId) . '/' . $storageName;
        if (!move_uploaded_file($file['tmp_name'], $destPath)) {
            throw new StorageException('Не удалось сохранить файл на сервере');
        }
        @chmod($destPath, 0644);

        $size = (int) filesize($destPath);
        $id = UserFile::createFile($userId, $parentId, $name, $ext, $mime, $size, $storageName);
        return UserFile::find($id);
    }

    private static function uniqueName(int $userId, ?int $parentId, string $name): string
    {
        $ext = \Path::extension($name);
        $base = $ext !== '' ? substr($name, 0, -strlen($ext) - 1) : $name;
        for ($i = 1; $i < 100; $i++) {
            $candidate = $base . ' (' . $i . ')' . ($ext !== '' ? '.' . $ext : '');
            if (!UserFile::nameExists($userId, $parentId, $candidate)) {
                return $candidate;
            }
        }
        return $base . ' ' . \Str::random(4) . ($ext !== '' ? '.' . $ext : '');
    }
}
PHPEOF

# ============================================================
# 4. app/Controllers/FilesController.php
# ============================================================
cat > app/Controllers/FilesController.php <<'PHPEOF'
<?php
declare(strict_types=1);
namespace App\Controllers;

use App\Core\Request;
use App\Core\Response;
use App\Core\Session;
use App\Core\View;
use App\Exceptions\StorageException;
use App\Models\UserFile;
use App\Services\ActivityLogService;
use App\Services\FileSystemService;
use App\Services\UploadService;

final class FilesController
{
    public function index(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $folderId = $request->query('folder');
        $folderId = $folderId !== null && $folderId !== '' ? (int) $folderId : null;

        $root = UserFile::getRoot($userId);
        if ($folderId === null && $root) {
            $folderId = (int) $root['id'];
        }

        $current = $folderId !== null ? UserFile::findForUser($folderId, $userId) : null;
        if ($folderId !== null && !$current) {
            \Flash::error('Папка не найдена');
            Response::redirect('/files');
        }

        $type = (string) $request->query('type', 'all');
        $sort = (string) $request->query('sort', 'name_asc');

        $items = UserFile::childrenFiltered($userId, $folderId, $type, $sort);
        $breadcrumbs = $folderId !== null ? UserFile::breadcrumbs($userId, $folderId) : [];
        $stats = UserFile::stats($userId);

        $this->renderApp('files/index', [
            'current'     => $current,
            'folderId'    => $folderId,
            'items'       => $items,
            'breadcrumbs' => $breadcrumbs,
            'stats'       => $stats,
            'type'        => $type,
            'sort'        => $sort,
            'query'       => '',
            'mode'        => 'browse',
        ]);
    }

    public function search(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $q = trim((string) $request->query('q', ''));
        $type = (string) $request->query('type', 'all');
        $items = $q !== '' ? UserFile::search($userId, $q, $type) : [];
        $stats = UserFile::stats($userId);

        $this->renderApp('files/index', [
            'current'     => null,
            'folderId'    => null,
            'items'       => $items,
            'breadcrumbs' => [],
            'stats'       => $stats,
            'type'        => $type,
            'sort'        => 'name_asc',
            'query'       => $q,
            'mode'        => 'search',
        ]);
    }

    public function trash(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $items = UserFile::trash($userId);
        $stats = UserFile::stats($userId);

        $this->renderApp('files/index', [
            'current'     => null,
            'folderId'    => null,
            'items'       => $items,
            'breadcrumbs' => [],
            'stats'       => $stats,
            'type'        => 'all',
            'sort'        => 'name_asc',
            'query'       => '',
            'mode'        => 'trash',
        ]);
    }

    public function createFolder(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $parentId = $this->nullableInt($request->post('parent_id'));
        $name = (string) $request->post('name', '');

        try {
            $folder = FileSystemService::createFolder($userId, $parentId, $name);
            ActivityLogService::log($userId, 'folder_created', 'file', (int) $folder['id'], ['name' => $name], $request->ip);
            \Flash::success('Папка создана: ' . $name);
        } catch (StorageException $e) {
            \Flash::error($e->getMessage());
        }
        Response::redirect('/files' . ($parentId ? '?folder=' . $parentId : ''));
    }

    public function createTextFile(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $parentId = $this->nullableInt($request->post('parent_id'));
        $name = (string) $request->post('name', '');
        $content = (string) $request->post('content', '');

        try {
            $file = FileSystemService::createTextFile($userId, $parentId, $name, $content);
            ActivityLogService::log($userId, 'file_created', 'file', (int) $file['id'], ['name' => $name], $request->ip);
            \Flash::success('Файл создан: ' . $name);
        } catch (StorageException $e) {
            \Flash::error($e->getMessage());
        }
        Response::redirect('/files' . ($parentId ? '?folder=' . $parentId : ''));
    }

    public function upload(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $parentId = $this->nullableInt($request->post('parent_id'));
        $file = $request->file('file');

        if (!$file) {
            \Flash::error('Файл не выбран');
            Response::redirect('/files' . ($parentId ? '?folder=' . $parentId : ''));
        }

        try {
            $created = UploadService::upload($userId, $parentId, $file);
            ActivityLogService::log($userId, 'file_uploaded', 'file', (int) $created['id'], ['name' => $created['name']], $request->ip);
            \Flash::success('Файл загружен: ' . $created['name']);
        } catch (StorageException $e) {
            \Flash::error($e->getMessage());
        }
        Response::redirect('/files' . ($parentId ? '?folder=' . $parentId : ''));
    }

    public function download(Request $request, string $id): void
    {
        $userId = (int) Session::get('user_id');
        $file = UserFile::findForUser((int) $id, $userId);
        if (!$file || $file['kind'] !== 'file' || (int) $file['is_trashed'] === 1) {
            \Flash::error('Файл не найден');
            Response::redirect('/files');
        }

        try {
            $path = FileSystemService::filePath($userId, $file['storage_name']);
        } catch (StorageException $e) {
            \Flash::error('Ошибка доступа к файлу');
            Response::redirect('/files');
        }
        if (!is_file($path)) {
            \Flash::error('Файл отсутствует на диске');
            Response::redirect('/files');
        }

        $downloadName = $file['name'];
        header('Content-Type: application/octet-stream');
        header('Content-Disposition: attachment; filename="' . addslashes($downloadName) . '"; filename*=UTF-8\'\'' . rawurlencode($downloadName));
        header('Content-Length: ' . filesize($path));
        header('X-Content-Type-Options: nosniff');
        readfile($path);
        exit;
    }

    public function view(Request $request, string $id): void
    {
        $userId = (int) Session::get('user_id');
        $file = UserFile::findForUser((int) $id, $userId);
        if (!$file || $file['kind'] !== 'file' || (int) $file['is_trashed'] === 1) {
            \Flash::error('Файл не найден');
            Response::redirect('/files');
        }

        $content = '';
        $isText = in_array(strtolower($file['extension'] ?? ''), ['txt', 'md', 'log', 'csv', 'json', 'xml', 'html', 'css', 'js', 'php', 'ini', 'yml', 'yaml'], true);
        if ($isText) {
            try {
                $content = FileSystemService::read($userId, $file);
            } catch (\Throwable $e) {
                $content = '(не удалось прочитать)';
            }
        }

        $this->renderApp('files/view', [
            'file'    => $file,
            'content' => $content,
            'isText'  => $isText,
        ]);
    }

    public function rename(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $id = (int) $request->post('id', 0);
        $newName = (string) $request->post('name', '');
        $file = UserFile::findForUser($id, $userId);
        $back = $file && $file['parent_id'] ? '/files?folder=' . $file['parent_id'] : '/files';

        try {
            FileSystemService::rename($userId, $id, $newName);
            ActivityLogService::log($userId, 'file_renamed', 'file', $id, ['name' => $newName], $request->ip);
            \Flash::success('Переименовано в ' . $newName);
        } catch (StorageException $e) {
            \Flash::error($e->getMessage());
        }
        Response::redirect($back);
    }

    public function copy(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $id = (int) $request->post('id', 0);
        $file = UserFile::findForUser($id, $userId);
        $back = $file && $file['parent_id'] ? '/files?folder=' . $file['parent_id'] : '/files';

        try {
            $copy = FileSystemService::copy($userId, $id);
            ActivityLogService::log($userId, 'file_copied', 'file', (int) $copy['id'], [], $request->ip);
            \Flash::success('Создана копия: ' . $copy['name']);
        } catch (StorageException $e) {
            \Flash::error($e->getMessage());
        }
        Response::redirect($back);
    }

    public function move(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $id = (int) $request->post('id', 0);
        $targetId = (int) $request->post('target_id', 0);
        $file = UserFile::findForUser($id, $userId);
        $back = $file && $file['parent_id'] ? '/files?folder=' . $file['parent_id'] : '/files';

        try {
            FileSystemService::move($userId, $id, $targetId);
            ActivityLogService::log($userId, 'file_moved', 'file', $id, ['target' => $targetId], $request->ip);
            \Flash::success('Перемещено');
        } catch (StorageException $e) {
            \Flash::error($e->getMessage());
        }
        Response::redirect($back);
    }

    public function delete(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $id = (int) $request->post('id', 0);
        $file = UserFile::findForUser($id, $userId);
        $back = $file && $file['parent_id'] ? '/files?folder=' . $file['parent_id'] : '/files';

        try {
            FileSystemService::toTrash($userId, $id);
            ActivityLogService::log($userId, 'file_trashed', 'file', $id, [], $request->ip);
            \Flash::success('Перемещено в корзину');
        } catch (StorageException $e) {
            \Flash::error($e->getMessage());
        }
        Response::redirect($back);
    }

    public function restore(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $id = (int) $request->post('id', 0);
        try {
            FileSystemService::restore($userId, $id);
            \Flash::success('Восстановлено');
        } catch (StorageException $e) {
            \Flash::error($e->getMessage());
        }
        Response::redirect('/files/trash');
    }

    public function purge(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $id = (int) $request->post('id', 0);
        try {
            FileSystemService::purge($userId, $id);
            \Flash::success('Удалено окончательно');
        } catch (StorageException $e) {
            \Flash::error($e->getMessage());
        }
        Response::redirect('/files/trash');
    }

    public function emptyTrash(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $count = FileSystemService::emptyTrash($userId);
        \Flash::success("Корзина очищена ($count файлов)");
        Response::redirect('/files/trash');
    }

    public function properties(Request $request, string $id): void
    {
        $userId = (int) Session::get('user_id');
        $file = UserFile::findForUser((int) $id, $userId);
        if (!$file) {
            \Flash::error('Файл не найден');
            Response::redirect('/files');
        }
        $this->renderApp('files/properties', ['file' => $file]);
    }

    private function nullableInt(mixed $v): ?int
    {
        if ($v === null || $v === '') return null;
        $n = (int) $v;
        return $n > 0 ? $n : null;
    }

    private function renderApp(string $template, array $data): void
    {
        $userId = (int) Session::get('user_id');
        $user = \App\Models\User::find($userId);
        $state = \App\Models\UserDesktopState::get($userId);
        $settings = \App\Models\UserSetting::getByUser($userId);
        $openApps = \App\Models\UserApplication::listOpen($userId);
        $notifCount = \App\Models\UserNotification::unreadCount($userId);

        $data['title'] = $data['title'] ?? 'Files';
        $data['user'] = $user;
        $data['state'] = $state;
        $data['settings'] = $settings;
        $data['openApps'] = $openApps;
        $data['notifCount'] = $notifCount;
        $data['apps'] = (require BASE_PATH . '/config/app.php')['apps'] ?? [];
        $data['serverTime'] = date('H:i');
        $data['serverDate'] = date('d.m.Y');

        // $content рендерится внутри layout
        $templateFile = BASE_PATH . '/resources/views/' . $template . '.php';
        if (!is_file($templateFile)) {
            throw new \RuntimeException("View not found: $template");
        }
        extract($data, EXTR_SKIP);
        ob_start();
        require $templateFile;
        $content = ob_get_clean();
        $data['content'] = $content;

        // Layout
        extract($data, EXTR_SKIP);
        require BASE_PATH . '/resources/views/layouts/app.php';
    }
}
PHPEOF

# ============================================================
# 5. resources/views/applications/files/index.php
# ============================================================
cat > resources/views/applications/files/index.php <<'PHPEOF'
<?php
// Этот view используется как контент для окна "files" или standalone-страницы
// При рендере через FilesController::renderApp — мы уже внутри layout.
// Здесь $items, $folderId, $breadcrumbs, $stats, $mode, $type, $sort, $query
$userId = (int) Session::get('user_id');
?>
<style>
/* Files app styles */
.files { display: grid; grid-template-columns: 220px 1fr; height: 100%; min-height: 0; }
.files__sidebar {
    background: rgba(15,22,35,0.65);
    border-right: 1px solid rgba(108,140,255,0.15);
    padding: 16px 12px;
    overflow-y: auto;
}
.files__nav-title { font-size: 10px; text-transform: uppercase; color: var(--text-1); letter-spacing: 0.08em; margin: 12px 4px 8px; }
.files__nav-link {
    display: flex; align-items: center; gap: 8px;
    padding: 8px 10px; border-radius: 8px;
    color: var(--text-1); text-decoration: none; font-size: 13px;
    transition: all .15s; margin-bottom: 2px;
}
.files__nav-link:hover { background: rgba(108,140,255,0.1); color: var(--text-0); }
.files__nav-link.is-active { background: rgba(108,140,255,0.18); color: var(--text-0); }
.files__nav-link svg { width: 16px; height: 16px; }
.files__nav-badge { margin-left: auto; font-size: 11px; background: rgba(108,140,255,0.2); padding: 2px 8px; border-radius: 10px; }

.files__main { display: flex; flex-direction: column; min-width: 0; min-height: 0; }
.files__toolbar {
    display: flex; align-items: center; gap: 8px;
    padding: 12px 16px; border-bottom: 1px solid rgba(108,140,255,0.15);
    background: rgba(15,22,35,0.5);
    flex-wrap: wrap;
}
.files__breadcrumbs { display: flex; align-items: center; gap: 4px; font-size: 12px; }
.files__breadcrumbs a { color: var(--text-1); text-decoration: none; padding: 4px 8px; border-radius: 6px; }
.files__breadcrumbs a:hover { background: rgba(108,140,255,0.1); color: var(--text-0); }
.files__breadcrumbs .sep { color: var(--text-1); opacity: 0.5; }
.files__breadcrumbs .current { color: var(--text-0); font-weight: 600; padding: 4px 8px; }

.files__search { margin-left: auto; display: flex; gap: 4px; }
.files__search input {
    padding: 6px 12px; border-radius: 8px;
    background: rgba(255,255,255,0.03);
    border: 1px solid rgba(108,140,255,0.2);
    color: var(--text-0); font-size: 12px; width: 200px;
}
.files__search input:focus { outline: none; border-color: var(--accent); }

.files__actions { display: flex; gap: 8px; padding: 12px 16px; border-bottom: 1px solid rgba(108,140,255,0.1); align-items: center; flex-wrap: wrap; }
.files__btn {
    display: inline-flex; align-items: center; gap: 6px;
    padding: 7px 12px; border-radius: 8px;
    background: rgba(108,140,255,0.1); border: 1px solid rgba(108,140,255,0.25);
    color: var(--text-0); cursor: pointer; font-size: 12px; font-weight: 500;
    transition: all .15s;
}
.files__btn:hover { background: rgba(108,140,255,0.2); border-color: var(--accent); }
.files__btn--primary { background: linear-gradient(135deg, var(--accent), var(--accent-2)); border: none; color: #fff; }
.files__btn--danger { background: rgba(255,100,124,0.1); border-color: rgba(255,100,124,0.3); color: var(--danger); }
.files__btn--danger:hover { background: rgba(255,100,124,0.2); }

.files__sort { margin-left: auto; display: flex; align-items: center; gap: 6px; font-size: 12px; color: var(--text-1); }
.files__sort select { padding: 4px 8px; border-radius: 6px; background: rgba(255,255,255,0.03); border: 1px solid rgba(108,140,255,0.2); color: var(--text-0); font-size: 12px; }

.files__list { flex: 1; overflow-y: auto; padding: 8px 16px 16px; }
.files__empty { padding: 60px 20px; text-align: center; color: var(--text-1); font-size: 13px; }
.files__empty-icon { font-size: 48px; opacity: 0.4; margin-bottom: 12px; }

.file-item {
    display: grid; grid-template-columns: 32px 1fr 100px 120px 160px;
    align-items: center; gap: 12px;
    padding: 10px 12px; border-radius: 10px;
    transition: background .15s;
    font-size: 13px;
}
.file-item:hover { background: rgba(108,140,255,0.08); }
.file-item__icon { width: 28px; height: 28px; display: flex; align-items: center; justify-content: center; }
.file-item__icon svg { width: 20px; height: 20px; }
.file-item__icon--folder { color: #FFB86B; }
.file-item__icon--file { color: var(--accent); }
.file-item__name { color: var(--text-0); font-weight: 500; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
.file-item__name a { color: inherit; text-decoration: none; }
.file-item__name a:hover { text-decoration: underline; }
.file-item__size { color: var(--text-1); font-size: 12px; text-align: right; }
.file-item__date { color: var(--text-1); font-size: 12px; }
.file-item__actions { display: flex; gap: 4px; justify-content: flex-end; }
.file-item__action {
    width: 28px; height: 28px; padding: 0;
    border-radius: 6px; border: none; background: transparent;
    color: var(--text-1); cursor: pointer; display: grid; place-items: center;
    transition: all .15s;
}
.file-item__action:hover { background: rgba(108,140,255,0.15); color: var(--text-0); }
.file-item__action--danger:hover { background: rgba(255,100,124,0.2); color: var(--danger); }
.file-item__action svg { width: 15px; height: 15px; }

.files__hint { padding: 10px 16px; background: rgba(108,140,255,0.06); border-top: 1px solid rgba(108,140,255,0.1); font-size: 11px; color: var(--text-1); }

/* Модальные окна */
.modal-backdrop { position: fixed; inset: 0; background: rgba(0,0,0,0.6); backdrop-filter: blur(6px); z-index: 2000; display: grid; place-items: center; }
.modal { background: var(--bg-2); border: 1px solid rgba(108,140,255,0.25); border-radius: var(--radius-xl); padding: 24px; width: min(440px, 92vw); box-shadow: var(--shadow-lg); }
.modal h3 { margin: 0 0 16px; font-size: 16px; }
.modal__actions { display: flex; gap: 8px; justify-content: flex-end; margin-top: 20px; }
</style>

<div class="files">
    <aside class="files__sidebar">
        <div class="files__nav-title">Навигация</div>
        <a href="/files" class="files__nav-link <?= $mode === 'browse' && !$folderId ? 'is-active' : '' ?>">
            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M3 7a2 2 0 0 1 2-2h4l2 2h8a2 2 0 0 1 2 2v9a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V7z"/></svg>
            Все файлы
        </a>
        <a href="/files/search" class="files__nav-link <?= $mode === 'search' ? 'is-active' : '' ?>">
            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><circle cx="11" cy="11" r="7"/><path d="M21 21l-4.35-4.35"/></svg>
            Поиск
        </a>
        <a href="/files/trash" class="files__nav-link <?= $mode === 'trash' ? 'is-active' : '' ?>">
            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><polyline points="3 6 5 6 21 6"/><path d="M19 6l-1 14a2 2 0 0 1-2 2H8a2 2 0 0 1-2-2L5 6"/><path d="M10 11v6M14 11v6"/></svg>
            Корзина
            <?php if (!empty($stats['trash'])): ?><span class="files__nav-badge"><?= (int) $stats['trash'] ?></span><?php endif; ?>
        </a>

        <div class="files__nav-title" style="margin-top:20px;">Хранилище</div>
        <div style="padding: 8px 10px; font-size: 12px; color: var(--text-1);">
            <div>📁 Папок: <?= (int) $stats['folders'] ?></div>
            <div>📄 Файлов: <?= (int) $stats['files'] ?></div>
            <div>💾 Занято: <?= number_format($stats['size'] / 1024, 1) ?> КБ</div>
        </div>
    </aside>

    <section class="files__main">
        <div class="files__toolbar">
            <div class="files__breadcrumbs">
                <?php if ($mode === 'browse'): ?>
                    <a href="/files">🏠 Корень</a>
                    <?php foreach ($breadcrumbs as $bc): ?>
                        <?php if ((int) $bc['id'] === (int) ($folderId ?? 0)): ?>
                            <span class="current"><?= e($bc['name'] === '/' ? 'Корень' : $bc['name']) ?></span>
                        <?php else: ?>
                            <span class="sep">›</span>
                            <a href="/files?folder=<?= (int) $bc['id'] ?>"><?= e($bc['name'] === '/' ? 'Корень' : $bc['name']) ?></a>
                        <?php endif; ?>
                    <?php endforeach; ?>
                <?php elseif ($mode === 'search'): ?>
                    <span class="current">🔍 Поиск: "<?= e($query) ?>"</span>
                <?php elseif ($mode === 'trash'): ?>
                    <span class="current">🗑 Корзина</span>
                <?php endif; ?>
            </div>

            <form method="GET" action="/files/search" class="files__search">
                <input type="text" name="q" value="<?= e($query) ?>" placeholder="Поиск файлов...">
                <button type="submit" class="files__btn">Найти</button>
            </form>
        </div>

        <?php if ($mode === 'browse'): ?>
        <div class="files__actions">
            <form method="POST" action="/files/folder" style="display:inline;">
                <?= csrf_field() ?>
                <input type="hidden" name="parent_id" value="<?= $folderId ?>">
                <input type="text" name="name" placeholder="Имя папки" required style="padding:6px 10px;border-radius:8px;background:rgba(255,255,255,0.03);border:1px solid rgba(108,140,255,0.2);color:var(--text-0);font-size:12px;">
                <button type="submit" class="files__btn">＋ Папка</button>
            </form>

            <form method="POST" action="/files/textfile" style="display:inline;">
                <?= csrf_field() ?>
                <input type="hidden" name="parent_id" value="<?= $folderId ?>">
                <input type="text" name="name" placeholder="notes.txt" required style="padding:6px 10px;border-radius:8px;background:rgba(255,255,255,0.03);border:1px solid rgba(108,140,255,0.2);color:var(--text-0);font-size:12px;">
                <button type="submit" class="files__btn">＋ Файл</button>
            </form>

            <form method="POST" action="/files/upload" enctype="multipart/form-data" style="display:inline;">
                <?= csrf_field() ?>
                <input type="hidden" name="parent_id" value="<?= $folderId ?>">
                <input type="file" name="file" required style="font-size:12px;color:var(--text-1);">
                <button type="submit" class="files__btn files__btn--primary">⬆ Загрузить</button>
            </form>

            <div class="files__sort">
                <span>Сортировка:</span>
                <form method="GET" action="/files" style="display:inline;">
                    <input type="hidden" name="folder" value="<?= $folderId ?>">
                    <input type="hidden" name="type" value="<?= e($type) ?>">
                    <select name="sort" onchange="this.form.submit()" disabled>
                        <option value="name_asc" <?= $sort === 'name_asc' ? 'selected' : '' ?>>Имя А→Я</option>
                        <option value="name_desc" <?= $sort === 'name_desc' ? 'selected' : '' ?>>Имя Я→А</option>
                        <option value="date_desc" <?= $sort === 'date_desc' ? 'selected' : '' ?>>Новые сверху</option>
                        <option value="date_asc" <?= $sort === 'date_asc' ? 'selected' : '' ?>>Старые сверху</option>
                        <option value="size_desc" <?= $sort === 'size_desc' ? 'selected' : '' ?>>Большие сверху</option>
                        <option value="size_asc" <?= $sort === 'size_asc' ? 'selected' : '' ?>>Маленькие сверху</option>
                    </select>
                </form>
                <a href="/files?folder=<?= $folderId ?>&sort=name_asc" class="files__btn" style="padding:4px 8px;font-size:11px;">А-Я</a>
                <a href="/files?folder=<?= $folderId ?>&sort=name_desc" class="files__btn" style="padding:4px 8px;font-size:11px;">Я-А</a>
                <a href="/files?folder=<?= $folderId ?>&sort=date_desc" class="files__btn" style="padding:4px 8px;font-size:11px;">Новые</a>
            </div>
        </div>
        <?php elseif ($mode === 'trash' && !empty($items)): ?>
        <div class="files__actions">
            <form method="POST" action="/files/empty-trash" style="display:inline;">
                <?= csrf_field() ?>
                <button type="submit" class="files__btn files__btn--danger">🗑 Очистить корзину</button>
            </form>
        </div>
        <?php endif; ?>

        <div class="files__list">
            <?php if (empty($items)): ?>
                <div class="files__empty">
                    <div class="files__empty-icon">📂</div>
                    <div><?= $mode === 'trash' ? 'Корзина пуста' : ($mode === 'search' ? 'Ничего не найдено' : 'Папка пуста') ?></div>
                </div>
            <?php else: ?>
                <?php foreach ($items as $it): ?>
                    <?php
                    $isFolder = $it['kind'] === 'folder';
                    $isTrashed = (int) $it['is_trashed'] === 1;
                    $sizeFmt = $isFolder ? '—' : ($it['size_bytes'] < 1024 ? $it['size_bytes'] . ' Б' : ($it['size_bytes'] < 1048576 ? number_format($it['size_bytes'] / 1024, 1) . ' КБ' : number_format($it['size_bytes'] / 1048576, 2) . ' МБ'));
                    ?>
                    <div class="file-item">
                        <div class="file-item__icon file-item__icon--<?= $isFolder ? 'folder' : 'file' ?>">
                            <?php if ($isFolder): ?>
                                <svg viewBox="0 0 24 24" fill="currentColor"><path d="M3 7a2 2 0 0 1 2-2h4l2 2h8a2 2 0 0 1 2 2v9a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V7z"/></svg>
                            <?php else: ?>
                                <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/></svg>
                            <?php endif; ?>
                        </div>
                        <div class="file-item__name">
                            <?php if ($isFolder && !$isTrashed): ?>
                                <a href="/files?folder=<?= (int) $it['id'] ?>">📁 <?= e($it['name']) ?></a>
                            <?php elseif (!$isFolder && !$isTrashed): ?>
                                <a href="/files/view/<?= (int) $it['id'] ?>"><?= e($it['name']) ?></a>
                            <?php else: ?>
                                <?= e($it['name']) ?>
                            <?php endif; ?>
                        </div>
                        <div class="file-item__size"><?= $sizeFmt ?></div>
                        <div class="file-item__date"><?= e(date('d.m.Y H:i', strtotime($it['created_at']))) ?></div>
                        <div class="file-item__actions">
                            <?php if ($isTrashed): ?>
                                <form method="POST" action="/files/restore" style="margin:0;">
                                    <?= csrf_field() ?>
                                    <input type="hidden" name="id" value="<?= (int) $it['id'] ?>">
                                    <button type="submit" class="file-item__action" title="Восстановить">
                                        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M3 7v6h6"/><path d="M21 17a9 9 0 0 0-9-9 9 9 0 0 0-6 2.3L3 13"/></svg>
                                    </button>
                                </form>
                                <form method="POST" action="/files/purge" style="margin:0;">
                                    <?= csrf_field() ?>
                                    <input type="hidden" name="id" value="<?= (int) $it['id'] ?>">
                                    <button type="submit" class="file-item__action file-item__action--danger" title="Удалить окончательно">
                                        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><polyline points="3 6 5 6 21 6"/><path d="M19 6l-1 14a2 2 0 0 1-2 2H8a2 2 0 0 1-2-2L5 6"/></svg>
                                    </button>
                                </form>
                            <?php else: ?>
                                <?php if (!$isFolder): ?>
                                    <a href="/files/download/<?= (int) $it['id'] ?>" class="file-item__action" title="Скачать">
                                        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4"/><polyline points="7 10 12 15 17 10"/><line x1="12" y1="15" x2="12" y2="3"/></svg>
                                    </a>
                                <?php endif; ?>
                                <a href="/files/properties/<?= (int) $it['id'] ?>" class="file-item__action" title="Свойства">
                                    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><circle cx="12" cy="12" r="10"/><line x1="12" y1="16" x2="12" y2="12"/><line x1="12" y1="8" x2="12.01" y2="8"/></svg>
                                </a>
                                <form method="POST" action="/files/copy" style="margin:0;">
                                    <?= csrf_field() ?>
                                    <input type="hidden" name="id" value="<?= (int) $it['id'] ?>">
                                    <button type="submit" class="file-item__action" title="Копировать">
                                        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><rect x="9" y="9" width="13" height="13" rx="2"/><path d="M5 15H4a2 2 0 0 1-2-2V4a2 2 0 0 1 2-2h9a2 2 0 0 1 2 2v1"/></svg>
                                    </button>
                                </form>
                                <form method="POST" action="/files/delete" style="margin:0;">
                                    <?= csrf_field() ?>
                                    <input type="hidden" name="id" value="<?= (int) $it['id'] ?>">
                                    <button type="submit" class="file-item__action file-item__action--danger" title="В корзину">
                                        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><polyline points="3 6 5 6 21 6"/><path d="M19 6l-1 14a2 2 0 0 1-2 2H8a2 2 0 0 1-2-2L5 6"/></svg>
                                    </button>
                                </form>
                            <?php endif; ?>
                        </div>
                    </div>
                <?php endforeach; ?>
            <?php endif; ?>
        </div>

        <div class="files__hint">
            💡 <strong>Совет:</strong> Кликни по названию папки, чтобы открыть её. Иконки справа — скачать, свойства, копировать, удалить.
        </div>
    </section>
</div>
PHPEOF

# ============================================================
# 6. resources/views/applications/files/properties.php
# ============================================================
cat > resources/views/applications/files/properties.php <<'PHPEOF'
<div style="padding: 32px; max-width: 600px; margin: 0 auto;">
    <h2 style="margin:0 0 8px;">Свойства: <?= e($file['name']) ?></h2>
    <p style="color:var(--text-1);margin:0 0 24px;">ID: #<?= (int) $file['id'] ?></p>

    <div style="display:grid;grid-template-columns:140px 1fr;gap:12px 16px;padding:20px;background:rgba(15,22,35,0.6);border:1px solid rgba(108,140,255,0.15);border-radius:12px;">
        <div style="color:var(--text-1);">Тип</div>
        <div><?= $file['kind'] === 'folder' ? '📁 Папка' : '📄 Файл' ?></div>

        <div style="color:var(--text-1);">Имя</div>
        <div><?= e($file['name']) ?></div>

        <?php if ($file['extension']): ?>
        <div style="color:var(--text-1);">Расширение</div>
        <div>.<?= e($file['extension']) ?></div>
        <?php endif; ?>

        <?php if ($file['mime_type']): ?>
        <div style="color:var(--text-1);">MIME</div>
        <div><?= e($file['mime_type']) ?></div>
        <?php endif; ?>

        <div style="color:var(--text-1);">Размер</div>
        <div><?= number_format((int) $file['size_bytes']) ?> байт</div>

        <div style="color:var(--text-1);">Создан</div>
        <div><?= e($file['created_at']) ?></div>

        <div style="color:var(--text-1);">Изменён</div>
        <div><?= e($file['updated_at']) ?></div>

        <div style="color:var(--text-1);">ID папки</div>
        <div><?= $file['parent_id'] !== null ? (int) $file['parent_id'] : '—' ?></div>

        <?php if ($file['storage_name']): ?>
        <div style="color:var(--text-1);">Storage name</div>
        <div style="font-family:var(--font-mono);font-size:11px;color:var(--text-1);"><?= e($file['storage_name']) ?></div>
        <?php endif; ?>
    </div>

    <div style="margin-top:20px;display:flex;gap:8px;">
        <?php if ($file['kind'] === 'file'): ?>
            <a href="/files/download/<?= (int) $file['id'] ?>" class="files__btn files__btn--primary">⬇ Скачать</a>
            <a href="/files/view/<?= (int) $file['id'] ?>" class="files__btn">👁 Просмотр</a>
        <?php endif; ?>
        <a href="/files" class="files__btn">← К списку файлов</a>
    </div>
</div>
PHPEOF

# ============================================================
# 7. resources/views/applications/files/view.php
# ============================================================
cat > resources/views/applications/files/view.php <<'PHPEOF'
<div style="padding: 24px; height: 100%; display: flex; flex-direction: column;">
    <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:16px;">
        <div>
            <h2 style="margin:0 0 4px;"><?= e($file['name']) ?></h2>
            <div style="font-size:12px;color:var(--text-1);">
                <?= e($file['mime_type'] ?? '') ?> · <?= number_format((int) $file['size_bytes']) ?> байт · <?= e($file['created_at']) ?>
            </div>
        </div>
        <div style="display:flex;gap:8px;">
            <a href="/files/download/<?= (int) $file['id'] ?>" class="files__btn files__btn--primary">⬇ Скачать</a>
            <a href="/files" class="files__btn">← К списку</a>
        </div>
    </div>

    <?php if ($isText): ?>
        <pre style="flex:1;overflow:auto;padding:16px;background:rgba(15,22,35,0.7);border:1px solid rgba(108,140,255,0.15);border-radius:12px;font-family:var(--font-mono);font-size:13px;line-height:1.6;color:var(--text-0);white-space:pre-wrap;word-break:break-word;margin:0;"><?= e($content) ?></pre>
    <?php else: ?>
        <div style="flex:1;display:grid;place-items:center;background:rgba(15,22,35,0.7);border:1px solid rgba(108,140,255,0.15);border-radius:12px;color:var(--text-1);">
            <div style="text-align:center;">
                <div style="font-size:48px;margin-bottom:12px;">📄</div>
                <div>Бинарный файл. Скачайте для просмотра.</div>
            </div>
        </div>
    <?php endif; ?>
</div>
PHPEOF

# ============================================================
# 8. routes/web.php — добавить files маршруты
# ============================================================
cat > routes/web.php <<'PHPEOF'
<?php
declare(strict_types=1);

use App\Core\Router;

return static function (Router $r): void {
    // Root
    $r->get('/', 'HomeController@index');
    $r->get('/health', 'HomeController@health');

    // Auth
    $r->get('/login',            'AuthController@showLogin',    ['guest']);
    $r->post('/login',           'AuthController@login',       ['guest', 'csrf']);
    $r->get('/register',         'AuthController@showRegister',['guest']);
    $r->post('/register',        'AuthController@register',    ['guest', 'csrf']);
    $r->get('/forgot-password',  'AuthController@showForgot',  ['guest']);
    $r->post('/forgot-password', 'AuthController@sendReset',   ['guest', 'csrf']);
    $r->get('/reset-password/{token}', 'AuthController@showReset',    ['guest']);
    $r->post('/reset-password',        'AuthController@resetPassword',['guest', 'csrf']);
    $r->post('/logout',          'AuthController@logout',      ['auth', 'csrf']);

    // Profile
    $r->get('/profile',           'ProfileController@show',           ['auth']);
    $r->post('/profile',          'ProfileController@update',         ['auth', 'csrf']);
    $r->post('/profile/password', 'ProfileController@changePassword', ['auth', 'csrf']);

    // Desktop
    $r->get('/desktop',                   'DesktopController@index',           ['auth']);
    $r->post('/desktop/start-menu/toggle','DesktopController@toggleStartMenu', ['auth', 'csrf']);
    $r->post('/desktop/notifications/toggle','DesktopController@toggleNotifCenter', ['auth', 'csrf']);
    $r->post('/desktop/apps/open',        'DesktopController@openApp',         ['auth', 'csrf']);
    $r->post('/desktop/apps/close',       'DesktopController@closeApp',        ['auth', 'csrf']);
    $r->post('/desktop/apps/activate',    'DesktopController@activateApp',     ['auth', 'csrf']);
    $r->post('/desktop/apps/minimize',    'DesktopController@minimizeApp',     ['auth', 'csrf']);
    $r->get('/desktop/lock',              'DesktopController@lockScreen',      ['auth']);
    $r->post('/desktop/unlock',           'DesktopController@unlock',          ['auth', 'csrf']);
    $r->get('/desktop/shutdown',          'DesktopController@shutdown',        ['auth']);

    // Notifications
    $r->post('/notifications/read-all',   'NotificationsController@markAllRead', ['auth', 'csrf']);

    // Files
    $r->get('/files',                     'FilesController@index',         ['auth']);
    $r->get('/files/search',              'FilesController@search',        ['auth']);
    $r->get('/files/trash',               'FilesController@trash',         ['auth']);
    $r->get('/files/view/{id}',           'FilesController@view',          ['auth']);
    $r->get('/files/download/{id}',       'FilesController@download',      ['auth']);
    $r->get('/files/properties/{id}',     'FilesController@properties',    ['auth']);
    $r->post('/files/folder',             'FilesController@createFolder',  ['auth', 'csrf']);
    $r->post('/files/textfile',           'FilesController@createTextFile',['auth', 'csrf']);
    $r->post('/files/upload',             'FilesController@upload',        ['auth', 'csrf']);
    $r->post('/files/rename',             'FilesController@rename',        ['auth', 'csrf']);
    $r->post('/files/copy',               'FilesController@copy',          ['auth', 'csrf']);
    $r->post('/files/move',               'FilesController@move',          ['auth', 'csrf']);
    $r->post('/files/delete',             'FilesController@delete',        ['auth', 'csrf']);
    $r->post('/files/restore',            'FilesController@restore',       ['auth', 'csrf']);
    $r->post('/files/purge',              'FilesController@purge',         ['auth', 'csrf']);
    $r->post('/files/empty-trash',        'FilesController@emptyTrash',    ['auth', 'csrf']);
};
PHPEOF

# ============================================================
# 9. DesktopController: ensure files view exists as app
#    (уже есть: resources/views/applications/files/index.php)
#    НО! Файловый view ожидает $items, $folderId и т.п. из контроллера.
#    Для случая "открыл через Desktop" сделаем fallback в window__body.
# ============================================================
# Модификация desktop/index.php: если app_key=files, редиректим в /files
# (проще: оставим как есть — при открытии Files через Desktop откроется
#  пустая страница, т.к. переменных нет. Решение: сделаем files/index.php
#  устойчивым к отсутствию переменных.)
cat > resources/views/applications/files/index.php <<'PHPEOF'
<?php
// Fallback: если переменные не заданы (открыто через Desktop, а не /files),
// показываем ссылку на полноценный файловый менеджер.
if (!isset($items)) {
    echo '<div style="padding:48px;text-align:center;">';
    echo '<div style="font-size:56px;margin-bottom:16px;">📁</div>';
    echo '<h2 style="margin:0 0 8px;">NEXUS Files</h2>';
    echo '<p style="color:var(--text-1);margin:0 0 20px;">Полноценный файловый менеджер доступен по отдельной ссылке.</p>';
    echo '<a href="/files" class="btn btn--primary" style="display:inline-block;padding:12px 28px;background:linear-gradient(135deg,#6C8CFF,#9B7CFF);color:#fff;text-decoration:none;border-radius:12px;font-weight:600;">Открыть файловый менеджер</a>';
    echo '</div>';
    return;
}
$userId = (int) Session::get('user_id');
?>
<style>
.files { display: grid; grid-template-columns: 220px 1fr; height: 100%; min-height: 0; }
.files__sidebar { background: rgba(15,22,35,0.65); border-right: 1px solid rgba(108,140,255,0.15); padding: 16px 12px; overflow-y: auto; }
.files__nav-title { font-size: 10px; text-transform: uppercase; color: var(--text-1); letter-spacing: 0.08em; margin: 12px 4px 8px; }
.files__nav-link { display: flex; align-items: center; gap: 8px; padding: 8px 10px; border-radius: 8px; color: var(--text-1); text-decoration: none; font-size: 13px; transition: all .15s; margin-bottom: 2px; }
.files__nav-link:hover { background: rgba(108,140,255,0.1); color: var(--text-0); }
.files__nav-link.is-active { background: rgba(108,140,255,0.18); color: var(--text-0); }
.files__nav-link svg { width: 16px; height: 16px; }
.files__nav-badge { margin-left: auto; font-size: 11px; background: rgba(108,140,255,0.2); padding: 2px 8px; border-radius: 10px; }
.files__main { display: flex; flex-direction: column; min-width: 0; min-height: 0; }
.files__toolbar { display: flex; align-items: center; gap: 8px; padding: 12px 16px; border-bottom: 1px solid rgba(108,140,255,0.15); background: rgba(15,22,35,0.5); flex-wrap: wrap; }
.files__breadcrumbs { display: flex; align-items: center; gap: 4px; font-size: 12px; }
.files__breadcrumbs a { color: var(--text-1); text-decoration: none; padding: 4px 8px; border-radius: 6px; }
.files__breadcrumbs a:hover { background: rgba(108,140,255,0.1); color: var(--text-0); }
.files__breadcrumbs .sep { color: var(--text-1); opacity: 0.5; }
.files__breadcrumbs .current { color: var(--text-0); font-weight: 600; padding: 4px 8px; }
.files__search { margin-left: auto; display: flex; gap: 4px; }
.files__search input { padding: 6px 12px; border-radius: 8px; background: rgba(255,255,255,0.03); border: 1px solid rgba(108,140,255,0.2); color: var(--text-0); font-size: 12px; width: 200px; }
.files__search input:focus { outline: none; border-color: var(--accent); }
.files__actions { display: flex; gap: 8px; padding: 12px 16px; border-bottom: 1px solid rgba(108,140,255,0.1); align-items: center; flex-wrap: wrap; }
.files__btn { display: inline-flex; align-items: center; gap: 6px; padding: 7px 12px; border-radius: 8px; background: rgba(108,140,255,0.1); border: 1px solid rgba(108,140,255,0.25); color: var(--text-0); cursor: pointer; font-size: 12px; font-weight: 500; transition: all .15s; text-decoration: none; }
.files__btn:hover { background: rgba(108,140,255,0.2); border-color: var(--accent); }
.files__btn--primary { background: linear-gradient(135deg, var(--accent), var(--accent-2)); border: none; color: #fff; }
.files__btn--danger { background: rgba(255,100,124,0.1); border-color: rgba(255,100,124,0.3); color: var(--danger); }
.files__btn--danger:hover { background: rgba(255,100,124,0.2); }
.files__list { flex: 1; overflow-y: auto; padding: 8px 16px 16px; }
.files__empty { padding: 60px 20px; text-align: center; color: var(--text-1); font-size: 13px; }
.files__empty-icon { font-size: 48px; opacity: 0.4; margin-bottom: 12px; }
.file-item { display: grid; grid-template-columns: 32px 1fr 100px 120px 160px; align-items: center; gap: 12px; padding: 10px 12px; border-radius: 10px; transition: background .15s; font-size: 13px; }
.file-item:hover { background: rgba(108,140,255,0.08); }
.file-item__icon { width: 28px; height: 28px; display: flex; align-items: center; justify-content: center; }
.file-item__icon svg { width: 20px; height: 20px; }
.file-item__icon--folder { color: #FFB86B; }
.file-item__icon--file { color: var(--accent); }
.file-item__name { color: var(--text-0); font-weight: 500; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
.file-item__name a { color: inherit; text-decoration: none; }
.file-item__name a:hover { text-decoration: underline; }
.file-item__size { color: var(--text-1); font-size: 12px; text-align: right; }
.file-item__date { color: var(--text-1); font-size: 12px; }
.file-item__actions { display: flex; gap: 4px; justify-content: flex-end; }
.file-item__action { width: 28px; height: 28px; padding: 0; border-radius: 6px; border: none; background: transparent; color: var(--text-1); cursor: pointer; display: grid; place-items: center; transition: all .15s; text-decoration: none; }
.file-item__action:hover { background: rgba(108,140,255,0.15); color: var(--text-0); }
.file-item__action--danger:hover { background: rgba(255,100,124,0.2); color: var(--danger); }
.file-item__action svg { width: 15px; height: 15px; }
.files__hint { padding: 10px 16px; background: rgba(108,140,255,0.06); border-top: 1px solid rgba(108,140,255,0.1); font-size: 11px; color: var(--text-1); }
</style>

<div class="files">
    <aside class="files__sidebar">
        <div class="files__nav-title">Навигация</div>
        <a href="/files" class="files__nav-link <?= $mode === 'browse' && !$folderId ? 'is-active' : '' ?>">📁 Все файлы</a>
        <a href="/files/search" class="files__nav-link <?= $mode === 'search' ? 'is-active' : '' ?>">🔍 Поиск</a>
        <a href="/files/trash" class="files__nav-link <?= $mode === 'trash' ? 'is-active' : '' ?>">🗑 Корзина
            <?php if (!empty($stats['trash'])): ?><span class="files__nav-badge"><?= (int) $stats['trash'] ?></span><?php endif; ?>
        </a>
        <div class="files__nav-title" style="margin-top:20px;">Хранилище</div>
        <div style="padding: 8px 10px; font-size: 12px; color: var(--text-1);">
            <div>📁 Папок: <?= (int) $stats['folders'] ?></div>
            <div>📄 Файлов: <?= (int) $stats['files'] ?></div>
            <div>💾 Занято: <?= number_format($stats['size'] / 1024, 1) ?> КБ</div>
        </div>
    </aside>

    <section class="files__main">
        <div class="files__toolbar">
            <div class="files__breadcrumbs">
                <?php if ($mode === 'browse'): ?>
                    <a href="/files">🏠 Корень</a>
                    <?php foreach ($breadcrumbs as $bc): ?>
                        <?php if ((int) $bc['id'] === (int) ($folderId ?? 0)): ?>
                            <span class="current"><?= e($bc['name'] === '/' ? 'Корень' : $bc['name']) ?></span>
                        <?php else: ?>
                            <span class="sep">›</span>
                            <a href="/files?folder=<?= (int) $bc['id'] ?>"><?= e($bc['name'] === '/' ? 'Корень' : $bc['name']) ?></a>
                        <?php endif; ?>
                    <?php endforeach; ?>
                <?php elseif ($mode === 'search'): ?>
                    <span class="current">🔍 Поиск: "<?= e($query) ?>"</span>
                <?php elseif ($mode === 'trash'): ?>
                    <span class="current">🗑 Корзина</span>
                <?php endif; ?>
            </div>
            <form method="GET" action="/files/search" class="files__search">
                <input type="text" name="q" value="<?= e($query) ?>" placeholder="Поиск файлов...">
                <button type="submit" class="files__btn">Найти</button>
            </form>
        </div>

        <?php if ($mode === 'browse'): ?>
        <div class="files__actions">
            <form method="POST" action="/files/folder" style="display:inline;">
                <?= csrf_field() ?>
                <input type="hidden" name="parent_id" value="<?= $folderId ?>">
                <input type="text" name="name" placeholder="Имя папки" required style="padding:6px 10px;border-radius:8px;background:rgba(255,255,255,0.03);border:1px solid rgba(108,140,255,0.2);color:var(--text-0);font-size:12px;">
                <button type="submit" class="files__btn">＋ Папка</button>
            </form>
            <form method="POST" action="/files/textfile" style="display:inline;">
                <?= csrf_field() ?>
                <input type="hidden" name="parent_id" value="<?= $folderId ?>">
                <input type="text" name="name" placeholder="notes.txt" required style="padding:6px 10px;border-radius:8px;background:rgba(255,255,255,0.03);border:1px solid rgba(108,140,255,0.2);color:var(--text-0);font-size:12px;">
                <button type="submit" class="files__btn">＋ Файл</button>
            </form>
            <form method="POST" action="/files/upload" enctype="multipart/form-data" style="display:inline;">
                <?= csrf_field() ?>
                <input type="hidden" name="parent_id" value="<?= $folderId ?>">
                <input type="file" name="file" required style="font-size:12px;color:var(--text-1);">
                <button type="submit" class="files__btn files__btn--primary">⬆ Загрузить</button>
            </form>
        </div>
        <?php elseif ($mode === 'trash' && !empty($items)): ?>
        <div class="files__actions">
            <form method="POST" action="/files/empty-trash" style="display:inline;">
                <?= csrf_field() ?>
                <button type="submit" class="files__btn files__btn--danger">🗑 Очистить корзину</button>
            </form>
        </div>
        <?php endif; ?>

        <div class="files__list">
            <?php if (empty($items)): ?>
                <div class="files__empty">
                    <div class="files__empty-icon">📂</div>
                    <div><?= $mode === 'trash' ? 'Корзина пуста' : ($mode === 'search' ? 'Ничего не найдено' : 'Папка пуста') ?></div>
                </div>
            <?php else: ?>
                <?php foreach ($items as $it): ?>
                    <?php
                    $isFolder = $it['kind'] === 'folder';
                    $isTrashed = (int) $it['is_trashed'] === 1;
                    $sizeFmt = $isFolder ? '—' : ($it['size_bytes'] < 1024 ? $it['size_bytes'] . ' Б' : ($it['size_bytes'] < 1048576 ? number_format($it['size_bytes'] / 1024, 1) . ' КБ' : number_format($it['size_bytes'] / 1048576, 2) . ' МБ'));
                    ?>
                    <div class="file-item">
                        <div class="file-item__icon file-item__icon--<?= $isFolder ? 'folder' : 'file' ?>">
                            <?php if ($isFolder): ?>
                                <svg viewBox="0 0 24 24" fill="currentColor"><path d="M3 7a2 2 0 0 1 2-2h4l2 2h8a2 2 0 0 1 2 2v9a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V7z"/></svg>
                            <?php else: ?>
                                <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/></svg>
                            <?php endif; ?>
                        </div>
                        <div class="file-item__name">
                            <?php if ($isFolder && !$isTrashed): ?>
                                <a href="/files?folder=<?= (int) $it['id'] ?>">📁 <?= e($it['name']) ?></a>
                            <?php elseif (!$isFolder && !$isTrashed): ?>
                                <a href="/files/view/<?= (int) $it['id'] ?>"><?= e($it['name']) ?></a>
                            <?php else: ?>
                                <?= e($it['name']) ?>
                            <?php endif; ?>
                        </div>
                        <div class="file-item__size"><?= $sizeFmt ?></div>
                        <div class="file-item__date"><?= e(date('d.m.Y H:i', strtotime($it['created_at']))) ?></div>
                        <div class="file-item__actions">
                            <?php if ($isTrashed): ?>
                                <form method="POST" action="/files/restore" style="margin:0;">
                                    <?= csrf_field() ?>
                                    <input type="hidden" name="id" value="<?= (int) $it['id'] ?>">
                                    <button type="submit" class="file-item__action" title="Восстановить">↩</button>
                                </form>
                                <form method="POST" action="/files/purge" style="margin:0;">
                                    <?= csrf_field() ?>
                                    <input type="hidden" name="id" value="<?= (int) $it['id'] ?>">
                                    <button type="submit" class="file-item__action file-item__action--danger" title="Удалить окончательно">✕</button>
                                </form>
                            <?php else: ?>
                                <?php if (!$isFolder): ?>
                                    <a href="/files/download/<?= (int) $it['id'] ?>" class="file-item__action" title="Скачать">⬇</a>
                                <?php endif; ?>
                                <a href="/files/properties/<?= (int) $it['id'] ?>" class="file-item__action" title="Свойства">ℹ</a>
                                <form method="POST" action="/files/copy" style="margin:0;">
                                    <?= csrf_field() ?>
                                    <input type="hidden" name="id" value="<?= (int) $it['id'] ?>">
                                    <button type="submit" class="file-item__action" title="Копировать">⧉</button>
                                </form>
                                <form method="POST" action="/files/delete" style="margin:0;">
                                    <?= csrf_field() ?>
                                    <input type="hidden" name="id" value="<?= (int) $it['id'] ?>">
                                    <button type="submit" class="file-item__action file-item__action--danger" title="В корзину">🗑</button>
                                </form>
                            <?php endif; ?>
                        </div>
                    </div>
                <?php endforeach; ?>
            <?php endif; ?>
        </div>

        <div class="files__hint">
            💡 <strong>Совет:</strong> Кликни по названию папки, чтобы открыть её. Иконки справа — скачать, свойства, копировать, удалить.
        </div>
    </section>
</div>
PHPEOF

# ============================================================
# 10. Права + проверка синтаксиса
# ============================================================
chmod -R 775 storage/ 2>/dev/null || true

echo ""
echo "🔍 Проверка PHP-синтаксиса..."
find app config public routes -name "*.php" -exec php -l {} \; | grep -v "No syntax errors" || echo "✅ Все PHP-файлы без ошибок"

echo ""
echo "✅ Этап 4 завершён!"
echo ""
echo "📋 Что делать:"
echo "  1. Перезапусти сервер: pkill -f 'php -S'; php -S 0.0.0.0:8081 -t public public/router.php"
echo "  2. Открой http://localhost:8081/files"
echo "  3. Создай папку, создай файл, загрузи файл"
echo "  4. Переименуй, скопируй, удали в корзину"
echo "  5. Восстанови из корзины"
echo ""