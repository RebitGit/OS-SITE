#!/usr/bin/env bash
set -e

echo "🚀 NEXUS OS — Этапы 5-9"
echo ""

# ============================================================
# ЭТАП 5: TERMINAL
# ============================================================

cat > app/Services/TerminalService.php <<'PHPEOF'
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
PHPEOF

cat > app/Controllers/TerminalController.php <<'PHPEOF'
<?php
declare(strict_types=1);
namespace App\Controllers;

use App\Core\Request;
use App\Core\Response;
use App\Core\Session;
use App\Services\TerminalService;

final class TerminalController
{
    public function index(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $user = \App\Models\User::find($userId);
        $state = \App\Models\UserDesktopState::get($userId);
        $settings = \App\Models\UserSetting::getByUser($userId);
        $openApps = \App\Models\UserApplication::listOpen($userId);
        $notifCount = \App\Models\UserNotification::unreadCount($userId);
        $history = $_SESSION['terminal_history'] ?? [];

        $data = [
            'title' => 'Terminal', 'user' => $user, 'state' => $state, 'settings' => $settings,
            'openApps' => $openApps, 'notifCount' => $notifCount,
            'apps' => (require BASE_PATH . '/config/app.php')['apps'] ?? [],
            'serverTime' => date('H:i'), 'serverDate' => date('d.m.Y'),
            'history' => $history,
        ];

        extract($data, EXTR_SKIP);
        ob_start();
        require BASE_PATH . '/resources/views/applications/terminal/index.php';
        $content = ob_get_clean();
        $data['content'] = $content;
        extract($data, EXTR_SKIP);
        require BASE_PATH . '/resources/views/layouts/app.php';
    }

    public function execute(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $input = (string) $request->post('command', '');
        $output = TerminalService::execute($userId, $input, '/');

        $history = $_SESSION['terminal_history'] ?? [];
        if (trim($input) !== '') {
            $history[] = $input;
            if (count($history) > 100) $history = array_slice($history, -100);
            $_SESSION['terminal_history'] = $history;
        }
        $_SESSION['terminal_last_output'] = $output;

        Response::redirect('/terminal');
    }

    public function clear(Request $request): void
    {
        $_SESSION['terminal_last_output'] = [['type' => 'clear', 'text' => '']];
        Response::redirect('/terminal');
    }
}
PHPEOF

cat > resources/views/applications/terminal/index.php <<'PHPEOF'
<?php
$lastOutput = $_SESSION['terminal_last_output'] ?? [];
$history = $_SESSION['terminal_history'] ?? [];
?>
<style>
.terminal-app { padding: 20px; font-family: var(--font-mono); font-size: 13px; color: #C5D0E6; }
.terminal-app__output { display: flex; flex-direction: column; gap: 4px; margin-bottom: 20px; }
.terminal-line { line-height: 1.5; white-space: pre-wrap; word-break: break-word; }
.terminal-line--out { color: #C5D0E6; }
.terminal-line--err { color: #FF647C; }
.terminal-line--ok { color: #45D6A0; }
.terminal-line--info { color: #6C8CFF; }
.terminal-line--cmd { color: #9B7CFF; }
.terminal-prompt { color: #45D6A0; }
.terminal-app__form { display: flex; gap: 8px; align-items: center; }
.terminal-app__prompt { color: #45D6A0; white-space: nowrap; }
.terminal-app__input { flex: 1; padding: 8px 12px; background: rgba(0,0,0,0.3); border: 1px solid rgba(108,140,255,0.25); border-radius: 8px; color: #C5D0E6; font-family: var(--font-mono); font-size: 13px; outline: none; }
.terminal-app__input:focus { border-color: var(--accent); }
</style>

<div class="terminal-app">
    <div class="terminal-app__output">
        <div class="terminal-line terminal-line--info">NEXUS OS Terminal v1.0.0</div>
        <div class="terminal-line terminal-line--info">Введите 'help' для списка команд</div>
        <div class="terminal-line"></div>

        <?php foreach ($history as $h): ?>
            <div class="terminal-line terminal-line--cmd">$ <?= e($h) ?></div>
        <?php endforeach; ?>

        <?php foreach ($lastOutput as $line): ?>
            <?php if (($line['type'] ?? '') === 'clear') continue; ?>
            <div class="terminal-line terminal-line--<?= e($line['type']) ?>"><?= e($line['text']) ?></div>
        <?php endforeach; ?>
    </div>

    <form method="POST" action="/terminal/execute" class="terminal-app__form" autocomplete="off">
        <?= csrf_field() ?>
        <span class="terminal-app__prompt">nexus@user:/$</span>
        <input type="text" name="command" class="terminal-app__input" placeholder="Введите команду..." autofocus>
    </form>
</div>
PHPEOF

echo "  ✅ Terminal готов"

# ============================================================
# ЭТАП 6: EDITOR
# ============================================================

cat > app/Models/EditorDocument.php <<'PHPEOF'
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
        return Database::fetchOne('SELECT * FROM editor_documents WHERE id = ? AND user_id = ?', [$id, $userId]);
    }

    public static function openFromFile(int $userId, array $file, string $content): int
    {
        $existing = Database::fetchOne(
            'SELECT id FROM editor_documents WHERE user_id = ? AND file_id = ? AND is_open_tab = 1',
            [$userId, (int) $file['id']]
        );
        if ($existing) {
            Database::execute('UPDATE editor_documents SET content = ?, is_dirty = 0, updated_at = CURRENT_TIMESTAMP WHERE id = ?', [$content, (int) $existing['id']]);
            return (int) $existing['id'];
        }
        $order = (int) (Database::fetchOne('SELECT COALESCE(MAX(tab_order), 0) AS m FROM editor_documents WHERE user_id = ?', [$userId])['m'] ?? 0) + 1;
        return Database::insert(
            'INSERT INTO editor_documents (user_id, file_id, title, content, is_open_tab, tab_order)
             VALUES (?, ?, ?, ?, 1, ?)',
            [$userId, (int) $file['id'], $file['name'], $content, $order]
        );
    }

    public static function createNew(int $userId, string $title = 'Untitled.txt'): int
    {
        $order = (int) (Database::fetchOne('SELECT COALESCE(MAX(tab_order), 0) AS m FROM editor_documents WHERE user_id = ?', [$userId])['m'] ?? 0) + 1;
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
        Database::execute('UPDATE editor_documents SET content = ?, is_dirty = 0, updated_at = CURRENT_TIMESTAMP WHERE id = ? AND user_id = ?', [$content, $id, $userId]);

        // Синхронизировать с user_files, если file_id есть
        if ($doc['file_id'] !== null) {
            $file = UserFile::findForUser((int) $doc['file_id'], $userId);
            if ($file && $file['kind'] === 'file' && $file['storage_name']) {
                $bytes = \App\Services\FileSystemService::write($userId, $file['storage_name'], $content);
                Database::execute('UPDATE user_files SET size_bytes = ?, updated_at = CURRENT_TIMESTAMP WHERE id = ?', [$bytes, (int) $file['id']]);
            }
        }
    }

    public static function closeTab(int $userId, int $id): void
    {
        Database::execute('DELETE FROM editor_documents WHERE id = ? AND user_id = ?', [$id, $userId]);
    }

    public static function setDirty(int $userId, int $id, bool $dirty): void
    {
        Database::execute('UPDATE editor_documents SET is_dirty = ? WHERE id = ? AND user_id = ?', [$dirty ? 1 : 0, $id, $userId]);
    }
}
PHPEOF

cat > app/Controllers/EditorController.php <<'PHPEOF'
<?php
declare(strict_types=1);
namespace App\Controllers;

use App\Core\Request;
use App\Core\Response;
use App\Core\Session;
use App\Models\EditorDocument;
use App\Models\UserFile;
use App\Services\FileSystemService;

final class EditorController
{
    public function index(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $tabs = EditorDocument::openTabs($userId);
        $activeTabId = (int) $request->query('tab', 0);
        $activeTab = null;
        foreach ($tabs as $t) {
            if ((int) $t['id'] === $activeTabId) { $activeTab = $t; break; }
        }
        if (!$activeTab && !empty($tabs)) {
            $activeTab = $tabs[0];
        }

        $this->render('applications/editor/index', [
            'title' => 'Editor',
            'tabs' => $tabs,
            'activeTab' => $activeTab,
        ]);
    }

    public function open(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $fileId = (int) $request->post('file_id', 0);

        if ($fileId > 0) {
            $file = UserFile::findForUser($fileId, $userId);
            if ($file && $file['kind'] === 'file') {
                $content = '';
                try { $content = FileSystemService::read($userId, $file); } catch (\Throwable $e) {}
                $tabId = EditorDocument::openFromFile($userId, $file, $content);
                Response::redirect('/editor?tab=' . $tabId);
            }
        }
        // Новый документ
        $tabId = EditorDocument::createNew($userId);
        Response::redirect('/editor?tab=' . $tabId);
    }

    public function save(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $id = (int) $request->post('id', 0);
        $content = (string) $request->post('content', '');
        EditorDocument::save($userId, $id, $content);
        \Flash::success('Сохранено');
        Response::redirect('/editor?tab=' . $id);
    }

    public function closeTab(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $id = (int) $request->post('id', 0);
        EditorDocument::closeTab($userId, $id);
        Response::redirect('/editor');
    }

    private function render(string $template, array $data): void
    {
        $userId = (int) Session::get('user_id');
        $data['user'] = \App\Models\User::find($userId);
        $data['state'] = \App\Models\UserDesktopState::get($userId);
        $data['settings'] = \App\Models\UserSetting::getByUser($userId);
        $data['openApps'] = \App\Models\UserApplication::listOpen($userId);
        $data['notifCount'] = \App\Models\UserNotification::unreadCount($userId);
        $data['apps'] = (require BASE_PATH . '/config/app.php')['apps'] ?? [];
        $data['serverTime'] = date('H:i');
        $data['serverDate'] = date('d.m.Y');

        $templateFile = BASE_PATH . '/resources/views/' . $template . '.php';
        extract($data, EXTR_SKIP);
        ob_start();
        require $templateFile;
        $content = ob_get_clean();
        $data['content'] = $content;
        extract($data, EXTR_SKIP);
        require BASE_PATH . '/resources/views/layouts/app.php';
    }
}
PHPEOF

cat > resources/views/applications/editor/index.php <<'PHPEOF'
<style>
.editor-app { display: flex; flex-direction: column; height: 100%; }
.editor-tabs { display: flex; gap: 4px; padding: 8px 12px; background: rgba(15,22,35,0.7); border-bottom: 1px solid rgba(108,140,255,0.15); overflow-x: auto; }
.editor-tab { display: inline-flex; align-items: center; gap: 6px; padding: 6px 12px; border-radius: 8px; background: rgba(108,140,255,0.06); border: 1px solid transparent; color: var(--text-1); font-size: 12px; text-decoration: none; }
.editor-tab.is-active { background: rgba(108,140,255,0.18); border-color: rgba(108,140,255,0.4); color: var(--text-0); }
.editor-tab__close { background: transparent; border: none; color: inherit; cursor: pointer; padding: 0 4px; font-size: 14px; }
.editor-tab__close:hover { color: var(--danger); }
.editor-toolbar { display: flex; gap: 8px; padding: 12px 16px; border-bottom: 1px solid rgba(108,140,255,0.1); align-items: center; }
.editor-area { flex: 1; padding: 16px; display: flex; flex-direction: column; gap: 8px; }
.editor-textarea { flex: 1; padding: 16px; background: rgba(15,22,35,0.85); border: 1px solid rgba(108,140,255,0.2); border-radius: 12px; color: var(--text-0); font-family: var(--font-mono); font-size: 13px; line-height: 1.6; resize: none; outline: none; min-height: 300px; }
.editor-textarea:focus { border-color: var(--accent); }
.editor-stats { display: flex; gap: 20px; padding: 8px 16px; background: rgba(15,22,35,0.7); border-top: 1px solid rgba(108,140,255,0.1); font-size: 11px; color: var(--text-1); }
</style>

<div class="editor-app">
    <div class="editor-tabs">
        <?php foreach ($tabs as $t): ?>
            <a href="/editor?tab=<?= (int) $t['id'] ?>" class="editor-tab <?= $activeTab && (int) $activeTab['id'] === (int) $t['id'] ? 'is-active' : '' ?>">
                <?= e($t['title']) ?>
                <form method="POST" action="/editor/close-tab" style="margin:0;display:inline;">
                    <?= csrf_field() ?>
                    <input type="hidden" name="id" value="<?= (int) $t['id'] ?>">
                    <button type="submit" class="editor-tab__close">×</button>
                </form>
            </a>
        <?php endforeach; ?>
        <form method="POST" action="/editor/open" style="margin:0;">
            <?= csrf_field() ?>
            <input type="hidden" name="file_id" value="0">
            <button type="submit" class="editor-tab" style="cursor:pointer;">+ Новый</button>
        </form>
    </div>

    <?php if ($activeTab): ?>
        <div class="editor-toolbar">
            <form method="POST" action="/editor/save" style="display:inline;margin:0;">
                <?= csrf_field() ?>
                <input type="hidden" name="id" value="<?= (int) $activeTab['id'] ?>">
                <input type="hidden" name="content" id="editor-content-mirror" value="">
                <button type="submit" class="btn btn--primary" onclick="document.getElementById('editor-content-mirror').value = document.getElementById('editor-textarea').value;">💾 Сохранить</button>
            </form>
            <span style="color: var(--text-1); font-size: 12px;">Файл: <?= e($activeTab['title']) ?></span>
        </div>

        <div class="editor-area">
            <form method="POST" action="/editor/save" style="margin:0;display:flex;flex-direction:column;flex:1;">
                <?= csrf_field() ?>
                <input type="hidden" name="id" value="<?= (int) $activeTab['id'] ?>">
                <textarea id="editor-textarea" name="content" class="editor-textarea" placeholder="Начните писать..."><?= e($activeTab['content']) ?></textarea>
                <button type="submit" class="btn btn--primary" style="margin-top:12px;align-self:flex-start;">💾 Сохранить изменения</button>
            </form>
        </div>

        <div class="editor-stats">
            <span>Символов: <?= mb_strlen($activeTab['content']) ?></span>
            <span>Слов: <?= count(preg_split('/\s+/', trim($activeTab['content']))) ?></span>
            <span>Строк: <?= substr_count($activeTab['content'], "\n") + 1 ?></span>
        </div>
    <?php else: ?>
        <div style="padding: 48px; text-align: center; color: var(--text-1);">
            <div style="font-size: 56px; margin-bottom: 16px;">📝</div>
            <h3 style="margin: 0 0 8px;">Нет открытых документов</h3>
            <p>Нажмите «+ Новый» сверху, чтобы создать документ.</p>
        </div>
    <?php endif; ?>
</div>
PHPEOF

echo "  ✅ Editor готов"

# ============================================================
# ЭТАП 6: NOTES
# ============================================================

cat > app/Models/UserNote.php <<'PHPEOF'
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
PHPEOF

cat > app/Controllers/NotesController.php <<'PHPEOF'
<?php
declare(strict_types=1);
namespace App\Controllers;

use App\Core\Request;
use App\Core\Response;
use App\Core\Session;
use App\Models\UserNote;

final class NotesController
{
    public function index(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $category = $request->query('category') ?: 'all';
        $search = trim((string) $request->query('q', ''));
        $notes = UserNote::listForUser($userId, $category, $search ?: null);

        $this->render('applications/notes/index', [
            'title' => 'Notes',
            'notes' => $notes,
            'category' => $category,
            'search' => $search,
        ]);
    }

    public function createForm(Request $request): void
    {
        $this->render('applications/notes/edit', [
            'title' => 'New note',
            'note' => null,
        ]);
    }

    public function store(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        UserNote::create($userId, [
            'title' => (string) $request->post('title', ''),
            'body' => (string) $request->post('body', ''),
            'category' => (string) $request->post('category', 'general'),
            'color' => (string) $request->post('color', '#6C8CFF'),
            'is_pinned' => (bool) $request->post('is_pinned', false),
        ]);
        \Flash::success('Заметка создана');
        Response::redirect('/notes');
    }

    public function edit(Request $request, string $id): void
    {
        $userId = (int) Session::get('user_id');
        $note = UserNote::findForUser($userId, (int) $id);
        if (!$note) { \Flash::error('Заметка не найдена'); Response::redirect('/notes'); }
        $this->render('applications/notes/edit', ['title' => 'Edit note', 'note' => $note]);
    }

    public function update(Request $request, string $id): void
    {
        $userId = (int) Session::get('user_id');
        UserNote::update($userId, (int) $id, [
            'title' => (string) $request->post('title', ''),
            'body' => (string) $request->post('body', ''),
            'category' => (string) $request->post('category', 'general'),
            'color' => (string) $request->post('color', '#6C8CFF'),
            'is_pinned' => (bool) $request->post('is_pinned', false),
        ]);
        \Flash::success('Заметка обновлена');
        Response::redirect('/notes');
    }

    public function delete(Request $request, string $id): void
    {
        $userId = (int) Session::get('user_id');
        UserNote::delete($userId, (int) $id);
        \Flash::success('Заметка удалена');
        Response::redirect('/notes');
    }

    public function togglePin(Request $request, string $id): void
    {
        $userId = (int) Session::get('user_id');
        UserNote::togglePin($userId, (int) $id);
        Response::redirect('/notes');
    }

    private function render(string $template, array $data): void
    {
        $userId = (int) Session::get('user_id');
        $data['user'] = \App\Models\User::find($userId);
        $data['state'] = \App\Models\UserDesktopState::get($userId);
        $data['settings'] = \App\Models\UserSetting::getByUser($userId);
        $data['openApps'] = \App\Models\UserApplication::listOpen($userId);
        $data['notifCount'] = \App\Models\UserNotification::unreadCount($userId);
        $data['apps'] = (require BASE_PATH . '/config/app.php')['apps'] ?? [];
        $data['serverTime'] = date('H:i');
        $data['serverDate'] = date('d.m.Y');

        $templateFile = BASE_PATH . '/resources/views/' . $template . '.php';
        extract($data, EXTR_SKIP);
        ob_start();
        require $templateFile;
        $content = ob_get_clean();
        $data['content'] = $content;
        extract($data, EXTR_SKIP);
        require BASE_PATH . '/resources/views/layouts/app.php';
    }
}
PHPEOF

cat > resources/views/applications/notes/index.php <<'PHPEOF'
<style>
.notes-app { padding: 20px; }
.notes-toolbar { display: flex; gap: 8px; margin-bottom: 20px; flex-wrap: wrap; align-items: center; }
.notes-toolbar input, .notes-toolbar select { padding: 8px 12px; border-radius: 8px; background: rgba(255,255,255,0.03); border: 1px solid rgba(108,140,255,0.2); color: var(--text-0); font-size: 13px; }
.notes-grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(260px, 1fr)); gap: 12px; }
.note-card { padding: 16px; background: rgba(21,30,45,0.9); border: 1px solid rgba(108,140,255,0.15); border-radius: 12px; border-left: 3px solid #6C8CFF; display: flex; flex-direction: column; gap: 8px; }
.note-card__title { font-size: 15px; font-weight: 700; margin: 0; }
.note-card__body { font-size: 13px; color: var(--text-1); line-height: 1.5; max-height: 100px; overflow: hidden; white-space: pre-wrap; }
.note-card__meta { font-size: 11px; color: var(--text-1); }
.note-card__actions { display: flex; gap: 6px; margin-top: auto; padding-top: 8px; }
.note-card__actions a, .note-card__actions button { padding: 4px 10px; font-size: 12px; border-radius: 6px; background: rgba(108,140,255,0.1); border: 1px solid rgba(108,140,255,0.25); color: var(--text-0); cursor: pointer; text-decoration: none; }
.note-card__actions button:hover, .note-card__actions a:hover { background: rgba(108,140,255,0.2); }
.note-card__pin { color: #FFB86B; font-size: 14px; }
</style>

<div class="notes-app">
    <div class="notes-toolbar">
        <a href="/notes/new" class="btn btn--primary">+ Новая заметка</a>
        <form method="GET" action="/notes" style="display:flex;gap:6px;">
            <input type="text" name="q" value="<?= e($search) ?>" placeholder="Поиск...">
            <select name="category">
                <option value="all" <?= $category === 'all' ? 'selected' : '' ?>>Все</option>
                <option value="general" <?= $category === 'general' ? 'selected' : '' ?>>General</option>
                <option value="work" <?= $category === 'work' ? 'selected' : '' ?>>Work</option>
                <option value="personal" <?= $category === 'personal' ? 'selected' : '' ?>>Personal</option>
                <option value="ideas" <?= $category === 'ideas' ? 'selected' : '' ?>>Ideas</option>
            </select>
            <button type="submit" class="btn btn--ghost">Фильтр</button>
        </form>
    </div>

    <?php if (empty($notes)): ?>
        <div style="padding: 60px; text-align: center; color: var(--text-1);">
            <div style="font-size: 56px; margin-bottom: 16px;">📝</div>
            <p>Пока нет заметок. Создайте первую!</p>
        </div>
    <?php else: ?>
        <div class="notes-grid">
            <?php foreach ($notes as $n): ?>
                <div class="note-card" style="border-left-color: <?= e($n['color']) ?>;">
                    <h3 class="note-card__title">
                        <?php if ((int) $n['is_pinned']): ?><span class="note-card__pin">📌</span><?php endif; ?>
                        <?= e($n['title'] ?: 'Без названия') ?>
                    </h3>
                    <div class="note-card__body"><?= e(mb_substr($n['body'], 0, 200)) ?></div>
                    <div class="note-card__meta"><?= e($n['category']) ?> · <?= e(date('d.m.Y H:i', strtotime($n['updated_at']))) ?></div>
                    <div class="note-card__actions">
                        <a href="/notes/<?= (int) $n['id'] ?>/edit">✏ Редакт.</a>
                        <form method="POST" action="/notes/<?= (int) $n['id'] ?>/pin" style="margin:0;">
                            <?= csrf_field() ?>
                            <button type="submit">📌</button>
                        </form>
                        <form method="POST" action="/notes/<?= (int) $n['id'] ?>/delete" style="margin:0;" onsubmit="return confirm('Удалить заметку?');">
                            <?= csrf_field() ?>
                            <button type="submit" style="color:#FF647C;">🗑</button>
                        </form>
                    </div>
                </div>
            <?php endforeach; ?>
        </div>
    <?php endif; ?>
</div>
PHPEOF

cat > resources/views/applications/notes/edit.php <<'PHPEOF'
<style>
.notes-edit { padding: 24px; max-width: 760px; margin: 0 auto; }
</style>
<div class="notes-edit">
    <h2 style="margin:0 0 20px;"><?= $note ? 'Редактировать заметку' : 'Новая заметка' ?></h2>
    <form method="POST" action="<?= $note ? '/notes/' . (int) $note['id'] : '/notes' ?>">
        <?= csrf_field() ?>
        <div class="field">
            <label>Заголовок</label>
            <input type="text" name="title" value="<?= e($note['title'] ?? '') ?>" placeholder="Название">
        </div>
        <div class="field">
            <label>Текст</label>
            <textarea name="body" rows="12" placeholder="Текст заметки..."><?= e($note['body'] ?? '') ?></textarea>
        </div>
        <div class="field">
            <label>Категория</label>
            <select name="category" style="padding:10px;border-radius:8px;background:rgba(255,255,255,0.03);border:1px solid rgba(108,140,255,0.2);color:var(--text-0);">
                <?php foreach (['general','work','personal','ideas'] as $c): ?>
                    <option value="<?= $c ?>" <?= ($note['category'] ?? 'general') === $c ? 'selected' : '' ?>><?= ucfirst($c) ?></option>
                <?php endforeach; ?>
            </select>
        </div>
        <div class="field">
            <label>Цвет</label>
            <select name="color" style="padding:10px;border-radius:8px;background:rgba(255,255,255,0.03);border:1px solid rgba(108,140,255,0.2);color:var(--text-0);">
                <?php foreach (['#6C8CFF' => 'Синий', '#9B7CFF' => 'Фиолетовый', '#45D6A0' => 'Зелёный', '#FFB86B' => 'Оранжевый', '#FF647C' => 'Красный'] as $hex => $label): ?>
                    <option value="<?= $hex ?>" <?= ($note['color'] ?? '#6C8CFF') === $hex ? 'selected' : '' ?>><?= $label ?></option>
                <?php endforeach; ?>
            </select>
        </div>
        <label style="display:flex;align-items:center;gap:8px;margin:12px 0;">
            <input type="checkbox" name="is_pinned" value="1" <?= !empty($note['is_pinned']) ? 'checked' : '' ?>>
            Закрепить
        </label>
        <div style="display:flex;gap:8px;">
            <button type="submit" class="btn btn--primary">Сохранить</button>
            <a href="/notes" class="btn btn--ghost">Отмена</a>
        </div>
    </form>
</div>
PHPEOF

echo "  ✅ Notes готов"

# ============================================================
# ЭТАП 6: CALCULATOR
# ============================================================

cat > app/Services/CalculatorService.php <<'PHPEOF'
<?php
declare(strict_types=1);
namespace App\Services;

/**
 * Безопасный парсер математических выражений (recursive descent).
 * НИКАКОГО eval().
 */
final class CalculatorService
{
    private string $input;
    private int $pos = 0;

    public static function evaluate(string $expr): float
    {
        $expr = trim($expr);
        if ($expr === '') throw new \InvalidArgumentException('Пустое выражение');
        // Заменяем символы
        $expr = str_replace(['×', '*', '÷', '/', '−'], ['*', '*', '/', '/', '-'], $expr);
        $expr = str_replace(' ', '', $expr);
        $parser = new self($expr);
        $result = $parser->parseExpr();
        if ($parser->pos < strlen($parser->input)) {
            throw new \InvalidArgumentException('Неожиданный символ: ' . $parser->input[$parser->pos]);
        }
        return $result;
    }

    private function __construct(string $input) { $this->input = $input; }

    private function peek(): ?string { return $this->pos < strlen($this->input) ? $this->input[$this->pos] : null; }
    private function consume(): string { return $this->input[$this->pos++]; }

    private function parseExpr(): float
    {
        $left = $this->parseTerm();
        while (in_array($this->peek(), ['+', '-'], true)) {
            $op = $this->consume();
            $right = $this->parseTerm();
            $left = $op === '+' ? $left + $right : $left - $right;
        }
        return $left;
    }

    private function parseTerm(): float
    {
        $left = $this->parsePower();
        while (in_array($this->peek(), ['*', '/', '%'], true)) {
            $op = $this->consume();
            $right = $this->parsePower();
            if ($op === '*') $left *= $right;
            elseif ($op === '/') {
                if (abs($right) < 1e-15) throw new \DivisionByZeroError('Деление на ноль');
                $left /= $right;
            } else {
                $left = $left * ($right / 100);
            }
        }
        return $left;
    }

    private function parsePower(): float
    {
        $base = $this->parseUnary();
        if ($this->peek() === '^') {
            $this->consume();
            $exp = $this->parsePower();
            return pow($base, $exp);
        }
        return $base;
    }

    private function parseUnary(): float
    {
        if ($this->peek() === '-') { $this->consume(); return -$this->parseUnary(); }
        if ($this->peek() === '+') { $this->consume(); return $this->parseUnary(); }
        return $this->parsePrimary();
    }

    private function parsePrimary(): float
    {
        $ch = $this->peek();
        if ($ch === '(') {
            $this->consume();
            $v = $this->parseExpr();
            if ($this->peek() !== ')') throw new \InvalidArgumentException('Ожидалась )');
            $this->consume();
            return $v;
        }
        // sqrt(...)
        if (substr($this->input, $this->pos, 4) === 'sqrt') {
            $this->pos += 4;
            if ($this->peek() !== '(') throw new \InvalidArgumentException('Ожидалась ( после sqrt');
            $this->consume();
            $v = $this->parseExpr();
            if ($this->peek() !== ')') throw new \InvalidArgumentException('Ожидалась ) после sqrt');
            $this->consume();
            if ($v < 0) throw new \InvalidArgumentException('Корень из отрицательного');
            return sqrt($v);
        }
        // Число
        $start = $this->pos;
        while ($this->pos < strlen($this->input) && (ctype_digit($this->input[$this->pos]) || $this->input[$this->pos] === '.')) {
            $this->pos++;
        }
        if ($this->pos === $start) throw new \InvalidArgumentException('Ожидалось число');
        return (float) substr($this->input, $start, $this->pos - $start);
    }
}
PHPEOF

cat > app/Controllers/CalculatorController.php <<'PHPEOF'
<?php
declare(strict_types=1);
namespace App\Controllers;

use App\Core\Request;
use App\Core\Response;
use App\Core\Session;
use App\Services\CalculatorService;

final class CalculatorController
{
    public function index(Request $request): void
    {
        $history = $_SESSION['calc_history'] ?? [];
        $this->render('applications/calculator/index', [
            'title' => 'Calculator',
            'history' => $history,
            'expr' => (string) ($_SESSION['calc_expr'] ?? ''),
            'result' => $_SESSION['calc_result'] ?? null,
            'error' => $_SESSION['calc_error'] ?? null,
        ]);
    }

    public function evaluate(Request $request): void
    {
        $expr = trim((string) $request->post('expr', ''));
        try {
            $result = CalculatorService::evaluate($expr);
            $_SESSION['calc_expr'] = $expr;
            $_SESSION['calc_result'] = $result;
            $_SESSION['calc_error'] = null;
            $history = $_SESSION['calc_history'] ?? [];
            array_unshift($history, ['expr' => $expr, 'result' => $result]);
            $_SESSION['calc_history'] = array_slice($history, 0, 30);
        } catch (\Throwable $e) {
            $_SESSION['calc_expr'] = $expr;
            $_SESSION['calc_result'] = null;
            $_SESSION['calc_error'] = $e->getMessage();
        }
        Response::redirect('/calculator');
    }

    private function render(string $template, array $data): void
    {
        $userId = (int) Session::get('user_id');
        $data['user'] = \App\Models\User::find($userId);
        $data['state'] = \App\Models\UserDesktopState::get($userId);
        $data['settings'] = \App\Models\UserSetting::getByUser($userId);
        $data['openApps'] = \App\Models\UserApplication::listOpen($userId);
        $data['notifCount'] = \App\Models\UserNotification::unreadCount($userId);
        $data['apps'] = (require BASE_PATH . '/config/app.php')['apps'] ?? [];
        $data['serverTime'] = date('H:i');
        $data['serverDate'] = date('d.m.Y');

        $templateFile = BASE_PATH . '/resources/views/' . $template . '.php';
        extract($data, EXTR_SKIP);
        ob_start();
        require $templateFile;
        $content = ob_get_clean();
        $data['content'] = $content;
        extract($data, EXTR_SKIP);
        require BASE_PATH . '/resources/views/layouts/app.php';
    }
}
PHPEOF

cat > resources/views/applications/calculator/index.php <<'PHPEOF'
<style>
.calc-app { padding: 24px; max-width: 520px; margin: 0 auto; }
.calc-display { padding: 20px; background: rgba(15,22,35,0.85); border: 1px solid rgba(108,140,255,0.2); border-radius: 12px; margin-bottom: 16px; text-align: right; min-height: 80px; }
.calc-display__expr { color: var(--text-1); font-family: var(--font-mono); font-size: 13px; }
.calc-display__result { color: var(--text-0); font-family: var(--font-mono); font-size: 26px; font-weight: 700; margin-top: 6px; }
.calc-display__error { color: var(--danger); font-size: 13px; margin-top: 6px; }
.calc-form { display: flex; gap: 8px; margin-bottom: 16px; }
.calc-form input { flex: 1; padding: 12px 16px; background: rgba(15,22,35,0.85); border: 1px solid rgba(108,140,255,0.25); border-radius: 10px; color: var(--text-0); font-family: var(--font-mono); font-size: 15px; outline: none; }
.calc-form input:focus { border-color: var(--accent); }
.calc-history { padding: 16px; background: rgba(15,22,35,0.7); border-radius: 10px; max-height: 240px; overflow-y: auto; }
.calc-history__item { padding: 6px 0; border-bottom: 1px solid rgba(108,140,255,0.1); font-family: var(--font-mono); font-size: 12px; color: var(--text-1); }
.calc-history__item strong { color: var(--text-0); }
</style>
<div class="calc-app">
    <h2 style="margin:0 0 16px;">Калькулятор</h2>
    <div class="calc-display">
        <div class="calc-display__expr"><?= e($expr) ?></div>
        <?php if ($result !== null): ?>
            <div class="calc-display__result">= <?= e((string) $result) ?></div>
        <?php endif; ?>
        <?php if ($error): ?>
            <div class="calc-display__error">⚠ <?= e($error) ?></div>
        <?php endif; ?>
    </div>
    <form method="POST" action="/calculator/evaluate" class="calc-form">
        <?= csrf_field() ?>
        <input type="text" name="expr" value="<?= e($expr) ?>" placeholder="2+2, sqrt(16), 5^2, 10%" autofocus>
        <button type="submit" class="btn btn--primary">=</button>
    </form>
    <p style="font-size:12px;color:var(--text-1);margin:0 0 16px;">
        Поддерживается: + - * / ^ % sqrt() скобки. Пример: <code>(2+3)*4</code>, <code>sqrt(16)+2^3</code>
    </p>
    <?php if (!empty($history)): ?>
        <h3 style="margin:0 0 8px;font-size:13px;color:var(--text-1);">История</h3>
        <div class="calc-history">
            <?php foreach ($history as $h): ?>
                <div class="calc-history__item">
                    <?= e($h['expr']) ?> = <strong><?= e((string) $h['result']) ?></strong>
                </div>
            <?php endforeach; ?>
        </div>
    <?php endif; ?>
</div>
PHPEOF

echo "  ✅ Calculator готов"

# ============================================================
# ЭТАП 6: CALENDAR
# ============================================================

cat > app/Models/UserEvent.php <<'PHPEOF'
<?php
declare(strict_types=1);
namespace App\Models;

use App\Core\Database;

final class UserEvent
{
    public static function forMonth(int $userId, int $year, int $month): array
    {
        $start = sprintf('%04d-%02d-01 00:00:00', $year, $month);
        $end = date('Y-m-t 23:59:59', strtotime($start));
        return Database::fetchAll(
            'SELECT * FROM user_events WHERE user_id = ? AND starts_at BETWEEN ? AND ? ORDER BY starts_at ASC',
            [$userId, $start, $end]
        );
    }

    public static function upcoming(int $userId, int $limit = 10): array
    {
        return Database::fetchAll(
            'SELECT * FROM user_events WHERE user_id = ? AND starts_at >= NOW() ORDER BY starts_at ASC LIMIT ' . (int) $limit,
            [$userId]
        );
    }

    public static function all(int $userId): array
    {
        return Database::fetchAll('SELECT * FROM user_events WHERE user_id = ? ORDER BY starts_at DESC LIMIT 200', [$userId]);
    }

    public static function findForUser(int $userId, int $id): ?array
    {
        return Database::fetchOne('SELECT * FROM user_events WHERE id = ? AND user_id = ?', [$id, $userId]);
    }

    public static function create(int $userId, array $data): int
    {
        return Database::insert(
            'INSERT INTO user_events (user_id, title, description, category, starts_at, ends_at, all_day)
             VALUES (?, ?, ?, ?, ?, ?, ?)',
            [
                $userId, $data['title'], $data['description'] ?? null,
                $data['category'] ?? 'general', $data['starts_at'],
                $data['ends_at'] ?? null, !empty($data['all_day']) ? 1 : 0,
            ]
        );
    }

    public static function update(int $userId, int $id, array $data): void
    {
        Database::execute(
            'UPDATE user_events SET title = ?, description = ?, category = ?, starts_at = ?, ends_at = ?, all_day = ?, updated_at = CURRENT_TIMESTAMP WHERE id = ? AND user_id = ?',
            [
                $data['title'], $data['description'] ?? null,
                $data['category'] ?? 'general', $data['starts_at'],
                $data['ends_at'] ?? null, !empty($data['all_day']) ? 1 : 0,
                $id, $userId,
            ]
        );
    }

    public static function delete(int $userId, int $id): void
    {
        Database::execute('DELETE FROM user_events WHERE id = ? AND user_id = ?', [$id, $userId]);
    }

    public static function count(int $userId): int
    {
        return (int) (Database::fetchOne('SELECT COUNT(*) AS c FROM user_events WHERE user_id = ?', [$userId])['c'] ?? 0);
    }
}
PHPEOF

cat > app/Controllers/CalendarController.php <<'PHPEOF'
<?php
declare(strict_types=1);
namespace App\Controllers;

use App\Core\Request;
use App\Core\Response;
use App\Core\Session;
use App\Models\UserEvent;

final class CalendarController
{
    public function month(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $year = (int) ($request->query('y') ?: date('Y'));
        $month = (int) ($request->query('m') ?: date('n'));
        if ($month < 1) { $month = 12; $year--; }
        if ($month > 12) { $month = 1; $year++; }

        $events = UserEvent::forMonth($userId, $year, $month);
        $byDay = [];
        foreach ($events as $ev) {
            $day = (int) date('j', strtotime($ev['starts_at']));
            $byDay[$day][] = $ev;
        }

        $this->render('applications/calendar/month', [
            'title' => date('F Y', mktime(0,0,0,$month,1,$year)),
            'year' => $year,
            'month' => $month,
            'byDay' => $byDay,
        ]);
    }

    public function list(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $events = UserEvent::all($userId);
        $this->render('applications/calendar/list', ['title' => 'Calendar — All Events', 'events' => $events]);
    }

    public function createForm(Request $request): void
    {
        $this->render('applications/calendar/edit-event', ['title' => 'New Event', 'event' => null]);
    }

    public function store(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $startsAt = (string) $request->post('starts_at', date('Y-m-d H:i:s'));
        UserEvent::create($userId, [
            'title' => (string) $request->post('title', ''),
            'description' => (string) $request->post('description', ''),
            'category' => (string) $request->post('category', 'general'),
            'starts_at' => $startsAt,
            'ends_at' => $request->post('ends_at') ?: null,
            'all_day' => (bool) $request->post('all_day', false),
        ]);
        \Flash::success('Событие создано');
        Response::redirect('/calendar');
    }

    public function edit(Request $request, string $id): void
    {
        $userId = (int) Session::get('user_id');
        $event = UserEvent::findForUser($userId, (int) $id);
        if (!$event) { \Flash::error('Событие не найдено'); Response::redirect('/calendar'); }
        $this->render('applications/calendar/edit-event', ['title' => 'Edit Event', 'event' => $event]);
    }

    public function update(Request $request, string $id): void
    {
        $userId = (int) Session::get('user_id');
        UserEvent::update($userId, (int) $id, [
            'title' => (string) $request->post('title', ''),
            'description' => (string) $request->post('description', ''),
            'category' => (string) $request->post('category', 'general'),
            'starts_at' => (string) $request->post('starts_at', date('Y-m-d H:i:s')),
            'ends_at' => $request->post('ends_at') ?: null,
            'all_day' => (bool) $request->post('all_day', false),
        ]);
        \Flash::success('Событие обновлено');
        Response::redirect('/calendar');
    }

    public function delete(Request $request, string $id): void
    {
        $userId = (int) Session::get('user_id');
        UserEvent::delete($userId, (int) $id);
        \Flash::success('Событие удалено');
        Response::redirect('/calendar');
    }

    private function render(string $template, array $data): void
    {
        $userId = (int) Session::get('user_id');
        $data['user'] = \App\Models\User::find($userId);
        $data['state'] = \App\Models\UserDesktopState::get($userId);
        $data['settings'] = \App\Models\UserSetting::getByUser($userId);
        $data['openApps'] = \App\Models\UserApplication::listOpen($userId);
        $data['notifCount'] = \App\Models\UserNotification::unreadCount($userId);
        $data['apps'] = (require BASE_PATH . '/config/app.php')['apps'] ?? [];
        $data['serverTime'] = date('H:i');
        $data['serverDate'] = date('d.m.Y');

        $templateFile = BASE_PATH . '/resources/views/' . $template . '.php';
        extract($data, EXTR_SKIP);
        ob_start();
        require $templateFile;
        $content = ob_get_clean();
        $data['content'] = $content;
        extract($data, EXTR_SKIP);
        require BASE_PATH . '/resources/views/layouts/app.php';
    }
}
PHPEOF

cat > resources/views/applications/calendar/month.php <<'PHPEOF'
<style>
.cal-app { padding: 20px; }
.cal-toolbar { display: flex; gap: 12px; align-items: center; margin-bottom: 16px; flex-wrap: wrap; }
.cal-toolbar h2 { margin: 0; }
.cal-nav { display: flex; gap: 6px; }
.cal-nav a { padding: 6px 12px; border-radius: 8px; background: rgba(108,140,255,0.1); border: 1px solid rgba(108,140,255,0.25); color: var(--text-0); text-decoration: none; font-size: 12px; }
.cal-grid { display: grid; grid-template-columns: repeat(7, 1fr); gap: 6px; }
.cal-dow { padding: 8px; text-align: center; font-size: 11px; color: var(--text-1); text-transform: uppercase; letter-spacing: 0.05em; }
.cal-cell { min-height: 100px; padding: 8px; background: rgba(15,22,35,0.6); border: 1px solid rgba(108,140,255,0.1); border-radius: 8px; }
.cal-cell--today { border-color: var(--accent); background: rgba(108,140,255,0.1); }
.cal-cell--empty { background: transparent; border-color: transparent; }
.cal-day { font-size: 13px; font-weight: 600; margin-bottom: 4px; }
.cal-event { padding: 3px 6px; margin-bottom: 3px; border-radius: 4px; background: rgba(108,140,255,0.25); font-size: 10px; color: var(--text-0); overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
.cal-event a { color: inherit; text-decoration: none; }
</style>

<div class="cal-app">
    <div class="cal-toolbar">
        <h2><?= e($title) ?></h2>
        <div class="cal-nav">
            <?php
            $prevM = $month - 1; $prevY = $year;
            if ($prevM < 1) { $prevM = 12; $prevY--; }
            $nextM = $month + 1; $nextY = $year;
            if ($nextM > 12) { $nextM = 1; $nextY++; }
            ?>
            <a href="/calendar?y=<?= $prevY ?>&m=<?= $prevM ?>">← Пред.</a>
            <a href="/calendar">Сегодня</a>
            <a href="/calendar?y=<?= $nextY ?>&m=<?= $nextM ?>">След. →</a>
            <a href="/calendar/list">Список</a>
            <a href="/calendar/events/new" style="background: linear-gradient(135deg, #6C8CFF, #9B7CFF); border:none;">+ Событие</a>
        </div>
    </div>

    <div class="cal-grid">
        <?php foreach (['Пн','Вт','Ср','Чт','Пт','Сб','Вс'] as $dow): ?>
            <div class="cal-dow"><?= $dow ?></div>
        <?php endforeach; ?>

        <?php
        $firstDay = (int) date('N', mktime(0,0,0,$month,1,$year));
        $daysInMonth = (int) date('t', mktime(0,0,0,$month,1,$year));
        $today = date('Y-n-j');

        // Пустые клетки до первого дня
        for ($i = 1; $i < $firstDay; $i++) {
            echo '<div class="cal-cell cal-cell--empty"></div>';
        }

        for ($d = 1; $d <= $daysInMonth; $d++) {
            $isToday = ($today === "$year-$month-$d");
            echo '<div class="cal-cell ' . ($isToday ? 'cal-cell--today' : '') . '">';
            echo '<div class="cal-day">' . $d . '</div>';
            foreach ($byDay[$d] ?? [] as $ev) {
                echo '<div class="cal-event"><a href="/calendar/events/' . (int) $ev['id'] . '/edit">' . e(mb_substr($ev['title'], 0, 20)) . '</a></div>';
            }
            echo '</div>';
        }
        ?>
    </div>
</div>
PHPEOF

cat > resources/views/applications/calendar/list.php <<'PHPEOF'
<div style="padding: 20px;">
    <div style="display:flex;gap:12px;align-items:center;margin-bottom:16px;">
        <h2 style="margin:0;">Все события</h2>
        <a href="/calendar" class="btn btn--ghost">← Календарь</a>
        <a href="/calendar/events/new" class="btn btn--primary">+ Событие</a>
    </div>
    <?php if (empty($events)): ?>
        <div style="padding:60px;text-align:center;color:var(--text-1);">
            <div style="font-size:48px;margin-bottom:12px;">📅</div>
            <p>Нет событий. Создайте первое!</p>
        </div>
    <?php else: ?>
        <div style="display:flex;flex-direction:column;gap:8px;">
            <?php foreach ($events as $ev): ?>
                <div style="padding:14px 16px;background:rgba(15,22,35,0.7);border:1px solid rgba(108,140,255,0.15);border-radius:10px;display:flex;gap:12px;align-items:center;">
                    <div style="min-width:120px;font-family:var(--font-mono);font-size:12px;color:var(--accent);">
                        <?= e(date('d.m.Y', strtotime($ev['starts_at']))) ?><br>
                        <span style="color:var(--text-1);"><?= e(date('H:i', strtotime($ev['starts_at']))) ?></span>
                    </div>
                    <div style="flex:1;">
                        <div style="font-weight:600;"><?= e($ev['title']) ?></div>
                        <?php if ($ev['description']): ?><div style="font-size:12px;color:var(--text-1);margin-top:4px;"><?= e($ev['description']) ?></div><?php endif; ?>
                    </div>
                    <div style="display:flex;gap:6px;">
                        <a href="/calendar/events/<?= (int) $ev['id'] ?>/edit" class="btn btn--ghost" style="padding:6px 12px;font-size:12px;">✏</a>
                        <form method="POST" action="/calendar/events/<?= (int) $ev['id'] ?>/delete" style="margin:0;">
                            <?= csrf_field() ?>
                            <button type="submit" class="btn btn--ghost" style="padding:6px 12px;font-size:12px;color:#FF647C;" onclick="return confirm('Удалить?');">🗑</button>
                        </form>
                    </div>
                </div>
            <?php endforeach; ?>
        </div>
    <?php endif; ?>
</div>
PHPEOF

cat > resources/views/applications/calendar/edit-event.php <<'PHPEOF'
<div style="padding:24px;max-width:600px;margin:0 auto;">
    <h2 style="margin:0 0 16px;"><?= $event ? 'Редактировать событие' : 'Новое событие' ?></h2>
    <form method="POST" action="<?= $event ? '/calendar/events/' . (int) $event['id'] : '/calendar/events' ?>">
        <?= csrf_field() ?>
        <div class="field">
            <label>Название</label>
            <input type="text" name="title" value="<?= e($event['title'] ?? '') ?>" required>
        </div>
        <div class="field">
            <label>Описание</label>
            <textarea name="description" rows="3"><?= e($event['description'] ?? '') ?></textarea>
        </div>
        <div class="field">
            <label>Категория</label>
            <select name="category" style="padding:10px;border-radius:8px;background:rgba(255,255,255,0.03);border:1px solid rgba(108,140,255,0.2);color:var(--text-0);">
                <?php foreach (['general','work','personal','important','meeting'] as $c): ?>
                    <option value="<?= $c ?>" <?= ($event['category'] ?? 'general') === $c ? 'selected' : '' ?>><?= ucfirst($c) ?></option>
                <?php endforeach; ?>
            </select>
        </div>
        <div class="field">
            <label>Начало</label>
            <input type="datetime-local" name="starts_at" value="<?= e($event ? date('Y-m-d\TH:i', strtotime($event['starts_at'])) : date('Y-m-d\TH:i')) ?>" required>
        </div>
        <div class="field">
            <label>Окончание (опционально)</label>
            <input type="datetime-local" name="ends_at" value="<?= e($event && $event['ends_at'] ? date('Y-m-d\TH:i', strtotime($event['ends_at'])) : '') ?>">
        </div>
        <label style="display:flex;gap:8px;align-items:center;margin:12px 0;">
            <input type="checkbox" name="all_day" value="1" <?= !empty($event['all_day']) ? 'checked' : '' ?>>
            Весь день
        </label>
        <div style="display:flex;gap:8px;">
            <button type="submit" class="btn btn--primary">Сохранить</button>
            <a href="/calendar" class="btn btn--ghost">Отмена</a>
        </div>
    </form>
</div>
PHPEOF

echo "  ✅ Calendar готов"

# ============================================================
# ЭТАП 6: GALLERY
# ============================================================

cat > app/Models/GalleryImage.php <<'PHPEOF'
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
PHPEOF

cat > app/Controllers/GalleryController.php <<'PHPEOF'
<?php
declare(strict_types=1);
namespace App\Controllers;

use App\Core\Request;
use App\Core\Response;
use App\Core\Session;
use App\Models\GalleryImage;

final class GalleryController
{
    public function index(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $category = $request->query('cat') ?: 'all';
        $sort = $request->query('sort') ?: 'date_desc';
        $images = GalleryImage::listForUser($userId, $category, $sort);
        $this->render('applications/gallery/index', [
            'title' => 'Gallery',
            'images' => $images,
            'category' => $category,
            'sort' => $sort,
        ]);
    }

    public function view(Request $request, string $id): void
    {
        $userId = (int) Session::get('user_id');
        $img = GalleryImage::findForUser($userId, (int) $id);
        if (!$img) { \Flash::error('Изображение не найдено'); Response::redirect('/gallery'); }
        $this->render('applications/gallery/view', ['title' => $img['title'] ?: $img['original_name'], 'image' => $img]);
    }

    public function serve(Request $request, string $id): void
    {
        $userId = (int) Session::get('user_id');
        $img = GalleryImage::findForUser($userId, (int) $id);
        if (!$img) { http_response_code(404); exit; }
        $path = BASE_PATH . '/storage/gallery/' . $userId . '/' . $img['storage_name'];
        if (!is_file($path)) { http_response_code(404); exit; }
        header('Content-Type: ' . $img['mime_type']);
        header('Content-Length: ' . filesize($path));
        header('X-Content-Type-Options: nosniff');
        readfile($path);
        exit;
    }

    public function upload(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $file = $request->file('image');
        if (!$file || $file['error'] !== UPLOAD_ERR_OK) { \Flash::error('Файл не выбран'); Response::redirect('/gallery'); }
        $security = require BASE_PATH . '/config/security.php';
        $cfg = $security['upload'];
        if ($file['size'] > $cfg['max_size_mb'] * 1024 * 1024) {
            \Flash::error('Файл слишком большой'); Response::redirect('/gallery');
        }
        $finfo = new \finfo(FILEINFO_MIME_TYPE);
        $mime = $finfo->file($file['tmp_name']) ?: '';
        if (!in_array($mime, $cfg['allowed_image_mime'], true)) {
            \Flash::error('Только PNG/JPG/GIF/WebP'); Response::redirect('/gallery');
        }
        $ext = match($mime) { 'image/png' => 'png', 'image/jpeg' => 'jpg', 'image/gif' => 'gif', 'image/webp' => 'webp', default => 'bin' };
        $storageName = \Str::uuid4() . '.' . $ext;
        $dir = BASE_PATH . '/storage/gallery/' . $userId;
        if (!is_dir($dir)) @mkdir($dir, 0775, true);
        $dest = $dir . '/' . $storageName;
        if (!move_uploaded_file($file['tmp_name'], $dest)) { \Flash::error('Ошибка сохранения'); Response::redirect('/gallery'); }
        $dim = @getimagesize($dest);
        GalleryImage::create($userId, [
            'title' => (string) $request->post('title', pathinfo($file['name'], PATHINFO_FILENAME)),
            'description' => (string) $request->post('description', ''),
            'category' => (string) $request->post('category', 'general'),
            'original_name' => $file['name'],
            'storage_name' => $storageName,
            'mime_type' => $mime,
            'size_bytes' => filesize($dest),
            'width' => $dim[0] ?? null,
            'height' => $dim[1] ?? null,
        ]);
        \Flash::success('Изображение загружено');
        Response::redirect('/gallery');
    }

    public function delete(Request $request, string $id): void
    {
        $userId = (int) Session::get('user_id');
        $storageName = GalleryImage::delete($userId, (int) $id);
        if ($storageName) {
            $path = BASE_PATH . '/storage/gallery/' . $userId . '/' . $storageName;
            if (is_file($path)) @unlink($path);
        }
        \Flash::success('Изображение удалено');
        Response::redirect('/gallery');
    }

    private function render(string $template, array $data): void
    {
        $userId = (int) Session::get('user_id');
        $data['user'] = \App\Models\User::find($userId);
        $data['state'] = \App\Models\UserDesktopState::get($userId);
        $data['settings'] = \App\Models\UserSetting::getByUser($userId);
        $data['openApps'] = \App\Models\UserApplication::listOpen($userId);
        $data['notifCount'] = \App\Models\UserNotification::unreadCount($userId);
        $data['apps'] = (require BASE_PATH . '/config/app.php')['apps'] ?? [];
        $data['serverTime'] = date('H:i');
        $data['serverDate'] = date('d.m.Y');

        $templateFile = BASE_PATH . '/resources/views/' . $template . '.php';
        extract($data, EXTR_SKIP);
        ob_start();
        require $templateFile;
        $content = ob_get_clean();
        $data['content'] = $content;
        extract($data, EXTR_SKIP);
        require BASE_PATH . '/resources/views/layouts/app.php';
    }
}
PHPEOF

cat > resources/views/applications/gallery/index.php <<'PHPEOF'
<style>
.gallery-app { padding: 20px; }
.gallery-toolbar { display:flex; gap:12px; flex-wrap:wrap; align-items:center; margin-bottom:20px; padding:14px; background:rgba(15,22,35,0.7); border-radius:12px; }
.gallery-toolbar form { display:inline-flex; gap:8px; align-items:center; }
.gallery-grid { display:grid; grid-template-columns: repeat(auto-fill, minmax(180px, 1fr)); gap:12px; }
.gallery-item { position:relative; aspect-ratio: 1; overflow:hidden; border-radius:10px; background:rgba(15,22,35,0.7); border:1px solid rgba(108,140,255,0.15); transition: transform .15s; }
.gallery-item:hover { transform: scale(1.03); border-color: var(--accent); }
.gallery-item img { width:100%; height:100%; object-fit:cover; display:block; }
.gallery-item__overlay { position:absolute; bottom:0; left:0; right:0; padding:8px; background:linear-gradient(transparent, rgba(0,0,0,0.85)); color:#fff; font-size:11px; opacity:0; transition: opacity .15s; }
.gallery-item:hover .gallery-item__overlay { opacity:1; }
</style>

<div class="gallery-app">
    <div class="gallery-toolbar">
        <form method="POST" action="/gallery/upload" enctype="multipart/form-data" style="flex:1;">
            <?= csrf_field() ?>
            <input type="file" name="image" accept="image/*" required style="color:var(--text-1);">
            <input type="text" name="title" placeholder="Название" style="padding:6px 10px;border-radius:8px;background:rgba(255,255,255,0.03);border:1px solid rgba(108,140,255,0.2);color:var(--text-0);font-size:12px;max-width:160px;">
            <button type="submit" class="btn btn--primary">⬆ Загрузить</button>
        </form>
        <form method="GET" action="/gallery">
            <select name="cat" style="padding:6px 10px;border-radius:8px;background:rgba(255,255,255,0.03);border:1px solid rgba(108,140,255,0.2);color:var(--text-0);">
                <option value="all" <?= $category === 'all' ? 'selected' : '' ?>>Все категории</option>
                <option value="general" <?= $category === 'general' ? 'selected' : '' ?>>General</option>
                <option value="nature" <?= $category === 'nature' ? 'selected' : '' ?>>Nature</option>
                <option value="art" <?= $category === 'art' ? 'selected' : '' ?>>Art</option>
                <option value="tech" <?= $category === 'tech' ? 'selected' : '' ?>>Tech</option>
            </select>
            <select name="sort" style="padding:6px 10px;border-radius:8px;background:rgba(255,255,255,0.03);border:1px solid rgba(108,140,255,0.2);color:var(--text-0);">
                <option value="date_desc" <?= $sort === 'date_desc' ? 'selected' : '' ?>>Новые</option>
                <option value="name_asc" <?= $sort === 'name_asc' ? 'selected' : '' ?>>Имя А-Я</option>
                <option value="size_desc" <?= $sort === 'size_desc' ? 'selected' : '' ?>>Большие</option>
            </select>
            <button type="submit" class="btn btn--ghost">Фильтр</button>
        </form>
    </div>

    <?php if (empty($images)): ?>
        <div style="padding:60px;text-align:center;color:var(--text-1);">
            <div style="font-size:56px;margin-bottom:16px;">🖼</div>
            <p>Пока нет изображений. Загрузите первое!</p>
        </div>
    <?php else: ?>
        <div class="gallery-grid">
            <?php foreach ($images as $img): ?>
                <div class="gallery-item">
                    <a href="/gallery/<?= (int) $img['id'] ?>">
                        <img src="/gallery/image/<?= (int) $img['id'] ?>" alt="<?= e($img['title']) ?>" loading="lazy">
                    </a>
                    <div class="gallery-item__overlay">
                        <strong><?= e($img['title'] ?: $img['original_name']) ?></strong>
                    </div>
                </div>
            <?php endforeach; ?>
        </div>
    <?php endif; ?>
</div>
PHPEOF

cat > resources/views/applications/gallery/view.php <<'PHPEOF'
<div style="padding:20px;">
    <div style="display:flex;justify-content:space-between;margin-bottom:16px;">
        <h2 style="margin:0;"><?= e($image['title'] ?: $image['original_name']) ?></h2>
        <div style="display:flex;gap:8px;">
            <form method="POST" action="/gallery/<?= (int) $image['id'] ?>/delete" style="margin:0;">
                <?= csrf_field() ?>
                <button type="submit" class="btn btn--ghost" style="color:#FF647C;" onclick="return confirm('Удалить?');">🗑 Удалить</button>
            </form>
            <a href="/gallery" class="btn btn--ghost">← Галерея</a>
        </div>
    </div>
    <div style="display:grid;grid-template-columns:1fr 280px;gap:16px;">
        <div style="background:rgba(0,0,0,0.4);border-radius:12px;overflow:hidden;display:grid;place-items:center;min-height:400px;">
            <img src="/gallery/image/<?= (int) $image['id'] ?>" style="max-width:100%;max-height:70vh;display:block;" alt="<?= e($image['title']) ?>">
        </div>
        <div style="padding:16px;background:rgba(15,22,35,0.7);border:1px solid rgba(108,140,255,0.15);border-radius:12px;">
            <div style="font-size:12px;color:var(--text-1);margin-bottom:8px;">Свойства</div>
            <div style="font-size:13px;line-height:1.8;">
                <div><strong>Файл:</strong> <?= e($image['original_name']) ?></div>
                <div><strong>Тип:</strong> <?= e($image['mime_type']) ?></div>
                <div><strong>Размер:</strong> <?= number_format((int) $image['size_bytes']) ?> Б</div>
                <?php if ($image['width'] && $image['height']): ?>
                    <div><strong>Размеры:</strong> <?= (int) $image['width'] ?>×<?= (int) $image['height'] ?></div>
                <?php endif; ?>
                <div><strong>Категория:</strong> <?= e($image['category']) ?></div>
                <div><strong>Загружено:</strong> <?= e($image['created_at']) ?></div>
            </div>
        </div>
    </div>
</div>
PHPEOF

echo "  ✅ Gallery готов"

echo ""
echo "✅ Все приложения готовы. Теперь Settings, Monitor, Notifications, Admin..."

echo ""
echo "⚠️  ВАЖНО: этот скрипт — первая часть. В следующем сообщении — вторая часть (Settings, Monitor, Admin) + маршруты + финальная интеграция."
echo ""
echo "📋 Запусти сейчас:"
echo "  bash setup-stage5-9.sh"
echo ""
echo "После этого — я пришлю вторую часть скрипта."