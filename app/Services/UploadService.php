<?php
declare(strict_types=1);
namespace App\Services;

use App\Core\Database;
use App\Exceptions\StorageException;
use App\Models\UserFile;

final class UploadService
{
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

        $finfo = new \finfo(FILEINFO_MIME_TYPE);
        $mime = $finfo->file($file['tmp_name']) ?: 'application/octet-stream';

        if (in_array($ext, ['png', 'jpg', 'jpeg', 'gif', 'webp'], true)) {
            if (!in_array($mime, $cfg['allowed_image_mime'], true)) {
                throw new StorageException('Файл не является корректным изображением');
            }
        }

        if ($parentId !== null) {
            $parent = UserFile::findForUser($parentId, $userId);
            if (!$parent || $parent['kind'] !== 'folder' || (int) $parent['is_trashed'] === 1) {
                throw new StorageException('Папка не найдена');
            }
        }

        // Генерируем уникальное имя, учитывая ВСЕ строки (включая корзину — UNIQUE-ключ)
        $name = self::uniqueName($userId, $parentId, $originalName);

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
        if (!self::nameExistsAnywhere($userId, $parentId, $name)) {
            return $name;
        }
        $ext = \Path::extension($name);
        $base = $ext !== '' ? substr($name, 0, -strlen($ext) - 1) : $name;
        for ($i = 1; $i < 1000; $i++) {
            $candidate = $base . ' (' . $i . ')' . ($ext !== '' ? '.' . $ext : '');
            if (!self::nameExistsAnywhere($userId, $parentId, $candidate)) {
                return $candidate;
            }
        }
        return $base . ' ' . \Str::random(6) . ($ext !== '' ? '.' . $ext : '');
    }

    /** Проверка имени БЕЗ учёта is_trashed — UNIQUE-ключ смотрит на все строки. */
    private static function nameExistsAnywhere(int $userId, ?int $parentId, string $name): bool
    {
        if ($parentId === null) {
            $row = Database::fetchOne(
                'SELECT id FROM user_files WHERE user_id = ? AND parent_id IS NULL AND name = ?',
                [$userId, $name]
            );
        } else {
            $row = Database::fetchOne(
                'SELECT id FROM user_files WHERE user_id = ? AND parent_id = ? AND name = ?',
                [$userId, $parentId, $name]
            );
        }
        return $row !== null;
    }
}
