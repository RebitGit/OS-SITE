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
