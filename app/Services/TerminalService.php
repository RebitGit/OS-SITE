<?php
declare(strict_types=1);
namespace App\Services;

use App\Core\Database;
use App\Exceptions\StorageException;
use App\Models\UserApplication;
use App\Models\UserFile;
use App\Models\UserNote;
use App\Models\UserEvent;

final class TerminalService
{
    private const COMMANDS = [
        'help','clear','whoami','date','time','pwd','ls','cd','mkdir',
        'touch','cat','write','rename','delete','tree','info','storage',
        'apps','version','about','history',
    ];

    /** Выполнить строку. Возвращает массив строк вывода: ['type' => 'out|err|info|ok', 'text' => '...'] */
    public static function execute(int $userId, string $input, string $cwdName): array
    {
        $input = trim($input);
        if ($input === '') return [];

        // Токенизация: имя команды + аргументы (с поддержкой кавычек)
        $parts = preg_split('/\s+/', $input);
        $cmd = strtolower(array_shift($parts) ?? '');
        $args = $parts;

        if (!in_array($cmd, self::COMMANDS, true)) {
            return [['type' => 'err', 'text' => "nexus: команда не найдена: $cmd (введите 'help' для справки)"]];
        }

        try {
            return match ($cmd) {
                'help'    => self::cmdHelp(),
                'clear'   => [['type' => 'clear', 'text' => '']],
                'whoami'  => self::cmdWhoami($userId),
                'date'    => [['type' => 'out', 'text' => date('d.m.Y')]],
                'time'    => [['type' => 'out', 'text' => date('H:i:s')]],
                'pwd'     => [['type' => 'out', 'text' => '/' . $cwdName]],
                'ls'      => self::cmdLs($userId, $cwdName),
                'cd'      => self::cmdCd($userId, $cwdName, $args),
                'mkdir'   => self::cmdMkdir($userId, $cwdName, $args),
                'touch'   => self::cmdTouch($userId, $cwdName, $args),
                'cat'     => self::cmdCat($userId, $cwdName, $args),
                'write'   => self::cmdWrite($userId, $cwdName, $args, $input),
                'rename'  => self::cmdRename($userId, $cwdName, $args),
                'delete'  => self::cmdDelete($userId, $cwdName, $args),
                'tree'    => self::cmdTree($userId, $cwdName),
                'info'    => self::cmdInfo($userId),
                'storage' => self::cmdStorage($userId),
                'apps'    => self::cmdApps($userId),
                'version' => [['type' => 'info', 'text' => 'NEXUS OS v1.0.0']],
                'about'   => self::cmdAbout(),
                'history' => self::cmdHistory(),
                default   => [['type' => 'err', 'text' => 'Неизвестная команда']],
            };
        } catch (\Throwable $e) {
            return [['type' => 'err', 'text' => 'Ошибка: ' . $e->getMessage()]];
        }
    }

    private static function cmdHelp(): array
    {
        $lines = ['Доступные команды:'];
        foreach (self::COMMANDS as $c) {
            $lines[] = '  ' . $c;
        }
        $lines[] = '';
        $lines[] = 'Примеры:';
        $lines[] = '  mkdir projects';
        $lines[] = '  touch notes.txt';
        $lines[] = '  write notes.txt "Привет, мир"';
        $lines[] = '  cat notes.txt';
        $lines[] = '  ls';
        $lines[] = '  tree';
        return array_map(fn($t) => ['type' => 'out', 'text' => $t], $lines);
    }

    private static function cmdWhoami(int $userId): array
    {
        $u = \App\Models\User::find($userId);
        return [['type' => 'out', 'text' => $u['username'] . ' (' . ($u['display_name'] ?: $u['username']) . ')']];
    }

    private static function resolvePath(int $userId, string $cwdName, string $arg): ?array
    {
        // Возвращает ['folder' => ?int, 'name' => string] — но упрощённо: всегда ищем в корне и в cwd.
        // Для простоты: cwd — это имя корневой папки (всегда '/'), команды работают в корне.
        return null;
    }

    private static function getCwdFolder(int $userId, string $cwdName): ?array
    {
        if ($cwdName === '' || $cwdName === '/') {
            return UserFile::getRoot($userId);
        }
        // Ищем по имени в корне
        $root = UserFile::getRoot($userId);
        if (!$root) return null;
        return UserFile::findForUser((int) $root['id'], $userId);
    }

    private static function cmdLs(int $userId, string $cwdName): array
    {
        $cwd = self::getCwdFolder($userId, $cwdName);
        if (!$cwd) return [['type' => 'err', 'text' => 'Текущая папка не найдена']];
        $items = UserFile::children($userId, (int) $cwd['id']);
        if (empty($items)) {
            return [['type' => 'out', 'text' => '(пусто)']];
        }
        $out = [];
        foreach ($items as $it) {
            $icon = $it['kind'] === 'folder' ? '📁' : '📄';
            $size = $it['kind'] === 'file' ? ' (' . number_format((int) $it['size_bytes']) . ' Б)' : '';
            $out[] = $icon . ' ' . $it['name'] . $size;
        }
        return array_map(fn($t) => ['type' => 'out', 'text' => $t], $out);
    }

    private static function cmdCd(int $userId, string $cwdName, array $args): array
    {
        if (empty($args)) return [['type' => 'err', 'text' => 'Использование: cd <папка>']];
        $name = $args[0];
        if ($name === '/' || $name === '.') {
            return [['type' => 'ok', 'text' => '']];
        }
        return [['type' => 'out', 'text' => 'Текущая папка: / (корень). Подпапки в разработке — используйте Files.']];
    }

    private static function cmdMkdir(int $userId, string $cwdName, array $args): array
    {
        if (empty($args)) return [['type' => 'err', 'text' => 'Использование: mkdir <имя>']];
        $name = trim($args[0], '/');
        $cwd = self::getCwdFolder($userId, $cwdName);
        if (!$cwd) return [['type' => 'err', 'text' => 'Папка не найдена']];
        $created = FileSystemService::createFolder($userId, (int) $cwd['id'], $name);
        return [['type' => 'ok', 'text' => 'Папка создана: ' . $created['name']]];
    }

    private static function cmdTouch(int $userId, string $cwdName, array $args): array
    {
        if (empty($args)) return [['type' => 'err', 'text' => 'Использование: touch <файл>']];
        $name = trim($args[0], '/');
        $cwd = self::getCwdFolder($userId, $cwdName);
        if (!$cwd) return [['type' => 'err', 'text' => 'Папка не найдена']];
        $created = FileSystemService::createTextFile($userId, (int) $cwd['id'], $name, '');
        return [['type' => 'ok', 'text' => 'Файл создан: ' . $created['name']]];
    }

    private static function cmdCat(int $userId, string $cwdName, array $args): array
    {
        if (empty($args)) return [['type' => 'err', 'text' => 'Использование: cat <файл>']];
        $name = trim($args[0], '/');
        $cwd = self::getCwdFolder($userId, $cwdName);
        $items = UserFile::children($userId, (int) $cwd['id']);
        foreach ($items as $it) {
            if ($it['name'] === $name && $it['kind'] === 'file') {
                $content = FileSystemService::read($userId, $it);
                return array_map(fn($l) => ['type' => 'out', 'text' => $l], explode("\n", $content));
            }
        }
        return [['type' => 'err', 'text' => "cat: файл не найден: $name"]];
    }

    private static function cmdWrite(int $userId, string $cwdName, array $args, string $raw): array
    {
        if (count($args) < 2) {
            return [['type' => 'err', 'text' => 'Использование: write <файл> "содержимое"']];
        }
        $name = trim($args[0], '/');
        // Восстанавливаем остаток после имени файла (в кавычках)
        $pos = strpos($raw, $name);
        $rest = $pos !== false ? trim(substr($raw, $pos + strlen($name))) : '';
        $rest = trim($rest, "\"'");
        $cwd = self::getCwdFolder($userId, $cwdName);
        $items = UserFile::children($userId, (int) $cwd['id']);
        foreach ($items as $it) {
            if ($it['name'] === $name && $it['kind'] === 'file') {
                $bytes = FileSystemService::write($userId, $it['storage_name'], $rest);
                Database::execute('UPDATE user_files SET size_bytes = ?, updated_at = CURRENT_TIMESTAMP WHERE id = ?', [$bytes, (int) $it['id']]);
                return [['type' => 'ok', 'text' => "Записано $bytes байт в $name"]];
            }
        }
        return [['type' => 'err', 'text' => "write: файл не найден: $name (сначала touch)"]];
    }

    private static function cmdRename(int $userId, string $cwdName, array $args): array
    {
        if (count($args) < 2) return [['type' => 'err', 'text' => 'Использование: rename <старое> <новое>']];
        [$old, $new] = [trim($args[0], '/'), trim($args[1], '/')];
        $cwd = self::getCwdFolder($userId, $cwdName);
        foreach (UserFile::children($userId, (int) $cwd['id']) as $it) {
            if ($it['name'] === $old) {
                FileSystemService::rename($userId, (int) $it['id'], $new);
                return [['type' => 'ok', 'text' => "Переименовано: $old → $new"]];
            }
        }
        return [['type' => 'err', 'text' => "rename: не найдено: $old"]];
    }

    private static function cmdDelete(int $userId, string $cwdName, array $args): array
    {
        if (empty($args)) return [['type' => 'err', 'text' => 'Использование: delete <имя>']];
        $name = trim($args[0], '/');
        $cwd = self::getCwdFolder($userId, $cwdName);
        foreach (UserFile::children($userId, (int) $cwd['id']) as $it) {
            if ($it['name'] === $name) {
                FileSystemService::toTrash($userId, (int) $it['id']);
                return [['type' => 'ok', 'text' => "Перемещено в корзину: $name"]];
            }
        }
        return [['type' => 'err', 'text' => "delete: не найдено: $name"]];
    }

    private static function cmdTree(int $userId, string $cwdName): array
    {
        $cwd = self::getCwdFolder($userId, $cwdName);
        $out = ['/'];
        self::treeRec($userId, (int) $cwd['id'], 1, $out);
        return array_map(fn($t) => ['type' => 'out', 'text' => $t], $out);
    }

    private static function treeRec(int $userId, int $folderId, int $depth, array &$out): void
    {
        $children = UserFile::children($userId, $folderId);
        foreach ($children as $child) {
            $prefix = str_repeat('  ', $depth);
            $icon = $child['kind'] === 'folder' ? '📁' : '📄';
            $out[] = $prefix . '├─ ' . $icon . ' ' . $child['name'];
            if ($child['kind'] === 'folder') {
                self::treeRec($userId, (int) $child['id'], $depth + 1, $out);
            }
        }
    }

    private static function cmdInfo(int $userId): array
    {
        $u = \App\Models\User::find($userId);
        $stats = UserFile::stats($userId);
        return [
            ['type' => 'info', 'text' => 'Информация о пользователе:'],
            ['type' => 'out', 'text' => '  Имя: ' . $u['username']],
            ['type' => 'out', 'text' => '  Email: ' . $u['email']],
            ['type' => 'out', 'text' => '  Роль: ' . $u['role']],
            ['type' => 'out', 'text' => '  Файлов: ' . $stats['files']],
            ['type' => 'out', 'text' => '  Папок: ' . $stats['folders']],
        ];
    }

    private static function cmdStorage(int $userId): array
    {
        $stats = UserFile::stats($userId);
        $limitMb = (int) ((require BASE_PATH . '/config/security.php')['storage']['limit_mb'] ?? 256);
        $usedKb = round($stats['size'] / 1024, 1);
        return [
            ['type' => 'info', 'text' => 'Использование хранилища:'],
            ['type' => 'out', 'text' => "  Занято: $usedKb КБ из $limitMb МБ"],
            ['type' => 'out', 'text' => '  Файлов: ' . $stats['files'] . ', папок: ' . $stats['folders']],
        ];
    }

    private static function cmdApps(int $userId): array
    {
        $apps = UserApplication::listOpen($userId);
        if (empty($apps)) return [['type' => 'out', 'text' => 'Нет открытых приложений']];
        return array_map(fn($a) => ['type' => 'out', 'text' => '  ' . $a['app_key'] . ' — ' . $a['title'] . ($a['is_active'] ? ' [active]' : '')], $apps);
    }

    private static function cmdAbout(): array
    {
        return [
            ['type' => 'info', 'text' => 'NEXUS OS — Your digital universe'],
            ['type' => 'out', 'text' => 'Версия: 1.0.0'],
            ['type' => 'out', 'text' => 'Browser-based Virtual Operating System'],
            ['type' => 'out', 'text' => 'PHP 8.2 + MySQL + HTML5 + CSS3 (без JavaScript)'],
        ];
    }

    private static function cmdHistory(): array
    {
        $history = $_SESSION['terminal_history'] ?? [];
        if (empty($history)) return [['type' => 'out', 'text' => 'История пуста']];
        return array_map(fn($h) => ['type' => 'out', 'text' => $h], $history);
    }
}
