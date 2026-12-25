#!/usr/bin/env bash
set -e

echo "🚀 NEXUS OS — Fix redirects for windowed apps"
echo ""

# ============================================================
# 1. Helper: appRedirect() — умный редирект назад
# ============================================================
cat > app/Helpers/Redirect.php <<'PHPEOF'
<?php
declare(strict_types=1);

use App\Core\Request;
use App\Core\Response;

if (!function_exists('app_redirect')) {
    /**
     * Умный редирект: если приложение открыто внутри Desktop-окна,
     * возвращаем пользователя на /desktop, иначе — на указанный fallback.
     *
     * Определяем по Referer: если он содержит /desktop — возвращаемся туда.
     */
    function app_redirect(Request $request, string $fallback = '/desktop'): never
    {
        $referer = (string) ($request->server['HTTP_REFERER'] ?? '');
        if ($referer !== '' && str_contains($referer, '/desktop')) {
            Response::redirect('/desktop');
        }
        Response::redirect($fallback);
    }
}
PHPEOF

# Подключить в bootstrap
if ! grep -q "'Redirect'" public/index.php; then
    sed -i "s/foreach (\['Html', 'Csrf', 'Flash', 'Path', 'Validator', 'Str', 'Icons'\] as \$helper)/foreach (['Html', 'Csrf', 'Flash', 'Path', 'Validator', 'Str', 'Icons', 'Redirect'] as \$helper)/" public/index.php
    echo "✅ Redirect.php подключён в bootstrap"
else
    echo "ℹ️  Redirect.php уже подключён"
fi

# ============================================================
# 2. CalculatorController — редирект на Desktop если пришли оттуда
# ============================================================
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
        app_redirect($request, '/calculator');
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
php -l app/Controllers/CalculatorController.php

# ============================================================
# 3. NotesController — то же самое
# ============================================================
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
        app_redirect($request, '/notes');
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
        app_redirect($request, '/notes');
    }

    public function delete(Request $request, string $id): void
    {
        $userId = (int) Session::get('user_id');
        UserNote::delete($userId, (int) $id);
        \Flash::success('Заметка удалена');
        app_redirect($request, '/notes');
    }

    public function togglePin(Request $request, string $id): void
    {
        $userId = (int) Session::get('user_id');
        UserNote::togglePin($userId, (int) $id);
        app_redirect($request, '/notes');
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
php -l app/Controllers/NotesController.php

# ============================================================
# 4. EditorController — то же самое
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
# 5. CalendarController — то же самое (store, update, delete)
# ============================================================
cat > /tmp/fix_calendar.php <<'PHPEOF'
<?php
$file = 'app/Controllers/CalendarController.php';
$c = file_get_contents($file);

$c = str_replace(
    "\\Flash::success('Событие создано');\n        Response::redirect('/calendar');",
    "\\Flash::success('Событие создано');\n        app_redirect(\$request, '/calendar');",
    $c
);
$c = str_replace(
    "\\Flash::success('Событие обновлено');\n        Response::redirect('/calendar');",
    "\\Flash::success('Событие обновлено');\n        app_redirect(\$request, '/calendar');",
    $c
);
$c = str_replace(
    "\\Flash::success('Событие удалено');\n        Response::redirect('/calendar');",
    "\\Flash::success('Событие удалено');\n        app_redirect(\$request, '/calendar');",
    $c
);

file_put_contents($file, $c);
echo "✅ CalendarController обновлён\n";
PHPEOF
php /tmp/fix_calendar.php
php -l app/Controllers/CalendarController.php

# ============================================================
# 6. TerminalController — то же самое
# ============================================================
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

        app_redirect($request, '/terminal');
    }

    public function clear(Request $request): void
    {
        $_SESSION['terminal_last_output'] = [['type' => 'clear', 'text' => '']];
        app_redirect($request, '/terminal');
    }
}
PHPEOF
php -l app/Controllers/TerminalController.php

# ============================================================
# 7. GalleryController — upload/delete
# ============================================================
php -r '
$f = "app/Controllers/GalleryController.php";
$c = file_get_contents($f);
$c = str_replace("\\Flash::success(\x27Изображение загружено\x27);\n        Response::redirect(\x27/gallery\x27);", "\\Flash::success(\x27Изображение загружено\x27);\n        app_redirect(\$request, \x27/gallery\x27);", $c);
$c = str_replace("\\Flash::success(\x27Изображение удалено\x27);\n        Response::redirect(\x27/gallery\x27);", "\\Flash::success(\x27Изображение удалено\x27);\n        app_redirect(\$request, \x27/gallery\x27);", $c);
file_put_contents($f, $c);
echo "✅ GalleryController обновлён\n";
'
php -l app/Controllers/GalleryController.php

# ============================================================
# 8. Проверка
# ============================================================
echo ""
echo "🔍 Проверка PHP-синтаксиса..."
find app config public routes -name "*.php" -exec php -l {} \; | grep -v "No syntax errors" || echo "✅ Все PHP-файлы без ошибок"

echo ""
echo "✅ ГОТОВО! Теперь POST-действия возвращают в Desktop"
echo ""
echo "📋 Что делать:"
echo "  1. Перезапусти сервер: pkill -f 'php -S'; php -S 0.0.0.0:8081 -t public public/router.php"
echo "  2. Открой /desktop"
echo "  3. Открой Calculator → введи 2+2 → нажми = → результат в окне"
echo "  4. Открой Notes → + Новая заметка → сохрани → вернёт в окно"
echo ""