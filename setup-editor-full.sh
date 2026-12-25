#!/usr/bin/env bash
set -e

echo "🚀 NEXUS OS — Editor: переименование + открытие файлов"
echo ""

# ============================================================
# 1. app/Models/EditorDocument.php — добавить rename + saveAs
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
PHPEOF

php -l app/Models/EditorDocument.php

# ============================================================
# 2. app/Controllers/EditorController.php — добавить rename/saveAs
# ============================================================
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

        $availableFiles = EditorDocument::listAvailableFiles($userId);

        $this->render('applications/editor/index', [
            'title'          => 'Editor',
            'tabs'           => $tabs,
            'activeTab'      => $activeTab,
            'availableFiles' => $availableFiles,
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
                app_redirect($request, '/editor?tab=' . $tabId);
            }
        }
        $tabId = EditorDocument::createNew($userId);
        app_redirect($request, '/editor?tab=' . $tabId);
    }

    public function save(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $id = (int) $request->post('id', 0);
        $content = (string) $request->post('content', '');
        EditorDocument::save($userId, $id, $content);
        \Flash::success('Сохранено');
        app_redirect($request, '/editor?tab=' . $id);
    }

    public function rename(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $id = (int) $request->post('id', 0);
        $title = (string) $request->post('title', '');
        EditorDocument::rename($userId, $id, $title);
        \Flash::success('Переименовано: ' . $title);
        app_redirect($request, '/editor?tab=' . $id);
    }

    public function saveAs(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $id = (int) $request->post('id', 0);
        $title = (string) $request->post('title', 'Untitled.txt');
        $content = (string) $request->post('content', '');
        $fileId = EditorDocument::saveAs($userId, $id, $title, $content);
        if ($fileId) {
            \Flash::success('Сохранено как новый файл: ' . $title);
        } else {
            \Flash::error('Не удалось сохранить');
        }
        app_redirect($request, '/editor?tab=' . $id);
    }

    public function closeTab(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $id = (int) $request->post('id', 0);
        EditorDocument::closeTab($userId, $id);
        app_redirect($request, '/editor');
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

php -l app/Controllers/EditorController.php

# ============================================================
# 3. routes/web.php — добавить маршруты rename/saveAs
# ============================================================
if ! grep -q "editor/rename" routes/web.php; then
    php -r '
    $f = "routes/web.php";
    $c = file_get_contents($f);
    $c = str_replace(
        "\$r->post(\x27/editor/close-tab\x27,         \x27EditorController@closeTab\x27,     [\x27auth\x27, \x27csrf\x27]);",
        "\$r->post(\x27/editor/close-tab\x27,         \x27EditorController@closeTab\x27,     [\x27auth\x27, \x27csrf\x27]);\n    \$r->post(\x27/editor/rename\x27,            \x27EditorController@rename\x27,       [\x27auth\x27, \x27csrf\x27]);\n    \$r->post(\x27/editor/save-as\x27,           \x27EditorController@saveAs\x27,       [\x27auth\x27, \x27csrf\x27]);",
        $c
    );
    file_put_contents($f, $c);
    echo "✅ routes: добавлены editor/rename и editor/save-as\n";
    '
else
    echo "ℹ️  routes: editor/rename уже есть"
fi

grep "editor/rename\|editor/save-as" routes/web.php
php -l routes/web.php

# ============================================================
# 4. resources/views/applications/editor/index.php — новый UI
# ============================================================
cat > resources/views/applications/editor/index.php <<'PHPEOF'
<?php
$tabs = $tabs ?? [];
$activeTab = $activeTab ?? null;
$availableFiles = $availableFiles ?? [];
?>
<style>
.editor-app { display: flex; flex-direction: column; height: 100%; }
.editor-tabs { display: flex; gap: 4px; padding: 8px 12px; background: rgba(15,22,35,0.7); border-bottom: 1px solid rgba(108,140,255,0.15); overflow-x: auto; align-items: center; }
.editor-tab { display: inline-flex; align-items: center; gap: 6px; padding: 6px 12px; border-radius: 8px; background: rgba(108,140,255,0.06); border: 1px solid transparent; color: var(--text-1); font-size: 12px; text-decoration: none; white-space: nowrap; }
.editor-tab.is-active { background: rgba(108,140,255,0.18); border-color: rgba(108,140,255,0.4); color: var(--text-0); }
.editor-tab__close { background: transparent; border: none; color: inherit; cursor: pointer; padding: 0 4px; font-size: 14px; font-family: inherit; }
.editor-tab__close:hover { color: var(--danger); }
.editor-toolbar { display: flex; gap: 8px; padding: 12px 16px; border-bottom: 1px solid rgba(108,140,255,0.1); align-items: center; flex-wrap: wrap; }
.editor-toolbar form { margin: 0; display: inline-flex; gap: 6px; align-items: center; }
.editor-toolbar input[type="text"] { padding: 6px 10px; border-radius: 8px; background: rgba(255,255,255,0.03); border: 1px solid rgba(108,140,255,0.2); color: var(--text-0); font-size: 12px; font-family: inherit; }
.editor-area { flex: 1; padding: 16px; display: flex; flex-direction: column; gap: 8px; min-height: 0; }
.editor-textarea { flex: 1; padding: 16px; background: rgba(15,22,35,0.85); border: 1px solid rgba(108,140,255,0.2); border-radius: 12px; color: var(--text-0); font-family: var(--font-mono); font-size: 13px; line-height: 1.6; resize: none; outline: none; min-height: 200px; width: 100%; box-sizing: border-box; }
.editor-textarea:focus { border-color: var(--accent); }
.editor-stats { display: flex; gap: 20px; padding: 8px 16px; background: rgba(15,22,35,0.7); border-top: 1px solid rgba(108,140,255,0.1); font-size: 11px; color: var(--text-1); }
.editor-open-list { display: flex; flex-direction: column; gap: 4px; padding: 12px 16px; background: rgba(15,22,35,0.7); border-bottom: 1px solid rgba(108,140,255,0.15); max-height: 200px; overflow-y: auto; }
.editor-open-list__item { display: flex; justify-content: space-between; padding: 6px 10px; border-radius: 6px; font-size: 12px; }
.editor-open-list__item:hover { background: rgba(108,140,255,0.1); }
.editor-open-list__item button { background: transparent; border: none; color: var(--accent); cursor: pointer; font-size: 12px; font-family: inherit; text-decoration: underline; }
</style>

<div class="editor-app">
    <div class="editor-tabs">
        <?php foreach ($tabs as $t): ?>
            <a href="/editor?tab=<?= (int) $t['id'] ?>" class="editor-tab <?= $activeTab && (int) $activeTab['id'] === (int) $t['id'] ? 'is-active' : '' ?>">
                📄 <?= e($t['title']) ?>
                <form method="POST" action="/editor/close-tab" style="margin:0;display:inline;">
                    <?= csrf_field() ?>
                    <input type="hidden" name="id" value="<?= (int) $t['id'] ?>">
                    <button type="submit" class="editor-tab__close" title="Закрыть вкладку">×</button>
                </form>
            </a>
        <?php endforeach; ?>
        <form method="POST" action="/editor/open" style="margin:0;">
            <?= csrf_field() ?>
            <input type="hidden" name="file_id" value="0">
            <button type="submit" class="editor-tab" style="cursor:pointer;background:rgba(108,140,255,0.15);">＋ Новый</button>
        </form>
    </div>

    <!-- Список доступных файлов для открытия -->
    <details style="padding: 0;">
        <summary style="padding: 10px 16px; cursor: pointer; font-size: 12px; color: var(--text-1); background: rgba(15,22,35,0.7); border-bottom: 1px solid rgba(108,140,255,0.15);">
            📂 Открыть файл из ФС (<?= count($availableFiles) ?> доступно)
        </summary>
        <?php if (empty($availableFiles)): ?>
            <div style="padding: 16px; color: var(--text-1); font-size: 12px;">Нет текстовых файлов. Создайте в Files.</div>
        <?php else: ?>
            <div class="editor-open-list">
                <?php foreach ($availableFiles as $f): ?>
                    <form method="POST" action="/editor/open" class="editor-open-list__item" style="margin:0;">
                        <?= csrf_field() ?>
                        <input type="hidden" name="file_id" value="<?= (int) $f['id'] ?>">
                        <span>📄 <?= e($f['name']) ?> <span style="color: var(--text-1);">(<?= number_format((int) $f['size_bytes']) ?> Б)</span></span>
                        <button type="submit">Открыть →</button>
                    </form>
                <?php endforeach; ?>
            </div>
        <?php endif; ?>
    </details>

    <?php if ($activeTab): ?>
        <div class="editor-toolbar">
            <!-- Сохранить -->
            <form method="POST" action="/editor/save">
                <?= csrf_field() ?>
                <input type="hidden" name="id" value="<?= (int) $activeTab['id'] ?>">
                <input type="hidden" name="content" id="editor-content-mirror" value="">
                <button type="submit" class="btn btn--primary" onclick="document.getElementById('editor-content-mirror').value = document.getElementById('editor-textarea').value;">💾 Сохранить</button>
            </form>

            <!-- Переименовать -->
            <form method="POST" action="/editor/rename">
                <?= csrf_field() ?>
                <input type="hidden" name="id" value="<?= (int) $activeTab['id'] ?>">
                <input type="text" name="title" value="<?= e($activeTab['title']) ?>" placeholder="Новое имя" required style="width: 180px;">
                <button type="submit" class="btn btn--ghost">✏ Переименовать</button>
            </form>

            <!-- Сохранить как -->
            <form method="POST" action="/editor/save-as">
                <?= csrf_field() ?>
                <input type="hidden" name="id" value="<?= (int) $activeTab['id'] ?>">
                <input type="hidden" name="content" id="editor-content-mirror-saveas" value="">
                <input type="text" name="title" value="<?= e($activeTab['title']) ?>" placeholder="Новое имя файла" required style="width: 180px;">
                <button type="submit" class="btn btn--ghost" onclick="document.getElementById('editor-content-mirror-saveas').value = document.getElementById('editor-textarea').value;">💾 Сохранить как</button>
            </form>

            <span style="color: var(--text-1); font-size: 12px; margin-left: auto;">
                Файл: <strong><?= e($activeTab['title']) ?></strong>
                <?php if ($activeTab['file_id']): ?>· связан с ФС<?php else: ?>· черновик<?php endif; ?>
            </span>
        </div>

        <div class="editor-area">
            <form method="POST" action="/editor/save" style="margin:0;display:flex;flex-direction:column;flex:1;min-height:0;">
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
            <p>Нажмите «+ Новый» сверху или откройте файл из ФС.</p>
        </div>
    <?php endif; ?>
</div>
PHPEOF

php -l resources/views/applications/editor/index.php

# ============================================================
# 5. Проверка
# ============================================================
echo ""
echo "🔍 Проверка PHP-синтаксиса..."
find app config public routes -name "*.php" -exec php -l {} \; | grep -v "No syntax errors" || echo "✅ Все PHP-файлы без ошибок"

echo ""
echo "✅ ГОТОВО! Editor: переименование + открытие файлов"
echo ""
echo "📋 Что делать:"
echo "  1. Перезапусти сервер: pkill -f 'php -S'; php -S 0.0.0.0:8081 -t public public/router.php"
echo "  2. Открой /desktop → Editor"
echo "  3. Попробуй:"
echo "     - 'Открыть файл из ФС' (раскрой details) → выбери файл"
echo "     - '✏ Переименовать' — введи новое имя → нажми"
echo "     - '💾 Сохранить как' — создаст новый файл в ФС"
echo ""