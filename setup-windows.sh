#!/usr/bin/env bash
set -e

echo "🚀 NEXUS OS — Полноценные окна приложений"
echo ""

# ============================================================
# 1. app/Core/AppViewData.php — сборщик данных для view приложений
#    (чтобы view получал все нужные переменные при открытии в окне Desktop)
# ============================================================
cat > app/Services/AppViewDataService.php <<'PHPEOF'
<?php
declare(strict_types=1);
namespace App\Services;

use App\Core\Database;
use App\Core\Session;
use App\Models\EditorDocument;
use App\Models\GalleryImage;
use App\Models\UserApplication;
use App\Models\UserDesktopState;
use App\Models\UserEvent;
use App\Models\UserFile;
use App\Models\UserNote;
use App\Models\UserNotification;
use App\Models\UserSetting;

/**
 * Собирает данные для view приложения внутри окна Desktop.
 * Возвращает массив переменных, которые ожидает view.
 */
final class AppViewDataService
{
    public static function forApp(string $appKey, int $userId): array
    {
        $base = self::baseData($userId);

        switch ($appKey) {
            case 'files':
                return array_merge($base, self::filesData($userId));
            case 'terminal':
                return array_merge($base, self::terminalData());
            case 'editor':
                return array_merge($base, self::editorData($userId));
            case 'notes':
                return array_merge($base, self::notesData($userId));
            case 'calculator':
                return array_merge($base, self::calculatorData());
            case 'calendar':
                return array_merge($base, self::calendarData($userId));
            case 'gallery':
                return array_merge($base, self::galleryData($userId));
            case 'settings':
                return array_merge($base, self::settingsData($userId));
            case 'monitor':
                return array_merge($base, self::monitorData($userId));
            case 'about':
                return array_merge($base, self::aboutData());
            default:
                return $base;
        }
    }

    private static function baseData(int $userId): array
    {
        return [
            'user'       => \App\Models\User::find($userId),
            'state'      => UserDesktopState::get($userId),
            'settings'   => UserSetting::getByUser($userId),
            'openApps'   => UserApplication::listOpen($userId),
            'notifCount' => UserNotification::unreadCount($userId),
            'apps'       => (require BASE_PATH . '/config/app.php')['apps'] ?? [],
            'serverTime' => date('H:i'),
            'serverDate' => date('d.m.Y'),
        ];
    }

    private static function filesData(int $userId): array
    {
        $root = UserFile::getRoot($userId);
        $folderId = $root ? (int) $root['id'] : null;
        $current = $folderId ? UserFile::findForUser($folderId, $userId) : null;
        $items = UserFile::children($userId, $folderId);
        $stats = UserFile::stats($userId);
        return [
            'current'     => $current,
            'folderId'    => $folderId,
            'items'       => $items,
            'breadcrumbs' => $folderId ? UserFile::breadcrumbs($userId, $folderId) : [],
            'stats'       => $stats,
            'type'        => 'all',
            'sort'        => 'name_asc',
            'query'       => '',
            'mode'        => 'browse',
        ];
    }

    private static function terminalData(): array
    {
        return [
            'lastOutput' => $_SESSION['terminal_last_output'] ?? [],
            'history'    => $_SESSION['terminal_history'] ?? [],
        ];
    }

    private static function editorData(int $userId): array
    {
        $tabs = EditorDocument::openTabs($userId);
        $activeTab = !empty($tabs) ? $tabs[0] : null;
        return [
            'tabs'      => $tabs,
            'activeTab' => $activeTab,
        ];
    }

    private static function notesData(int $userId): array
    {
        return [
            'notes'    => UserNote::listForUser($userId),
            'category' => 'all',
            'search'   => '',
        ];
    }

    private static function calculatorData(): array
    {
        return [
            'history' => $_SESSION['calc_history'] ?? [],
            'expr'    => (string) ($_SESSION['calc_expr'] ?? ''),
            'result'  => $_SESSION['calc_result'] ?? null,
            'error'   => $_SESSION['calc_error'] ?? null,
        ];
    }

    private static function calendarData(int $userId): array
    {
        $year = (int) date('Y');
        $month = (int) date('n');
        $events = UserEvent::forMonth($userId, $year, $month);
        $byDay = [];
        foreach ($events as $ev) {
            $day = (int) date('j', strtotime($ev['starts_at']));
            $byDay[$day][] = $ev;
        }
        return [
            'year'  => $year,
            'month' => $month,
            'byDay' => $byDay,
            'title' => date('F Y', mktime(0, 0, 0, $month, 1, $year)),
        ];
    }

    private static function galleryData(int $userId): array
    {
        return [
            'images'   => GalleryImage::listForUser($userId, 'all', 'date_desc'),
            'category' => 'all',
            'sort'     => 'date_desc',
        ];
    }

    private static function settingsData(int $userId): array
    {
        return [
            'storage' => StorageService::forUser($userId),
        ];
    }

    private static function monitorData(int $userId): array
    {
        $storage = StorageService::forUser($userId);
        $global = StorageService::globalStats();
        $activity = StorageService::recentActivity(15);
        return [
            'storage'   => $storage,
            'global'    => $global,
            'activity'  => $activity,
            'myNotes'   => UserNote::count($userId),
            'myEvents'  => UserEvent::count($userId),
            'myImages'  => GalleryImage::count($userId),
            'unread'    => UserNotification::unreadCount($userId),
        ];
    }

    private static function aboutData(): array
    {
        return ['version' => (require BASE_PATH . '/config/app.php')['version'] ?? '1.0.0'];
    }
}
PHPEOF

# ============================================================
# 2. app/Models/UserApplication.php — добавить поля is_maximized
# ============================================================
python3 -c "
p = 'app/Models/UserApplication.php'
c = open(p).read()

# Добавить метод maximize/unmaximize (через state_json или size_w)
if 'function maximize' not in c:
    c = c.replace(
        'public static function minimize(int \$userId, int \$id): void',
        '''public static function maximize(int \$userId, int \$id, int \$w, int \$h): void
    {
        Database::execute(
            'UPDATE user_applications SET size_w = ?, size_h = ?, position_x = 0, position_y = 0 WHERE id = ? AND user_id = ?',
            [\$w, \$h, \$id, \$userId]
        );
    }

    public static function restore(int \$userId, int \$id, int \$w, int \$h, int \$x, int \$y): void
    {
        Database::execute(
            'UPDATE user_applications SET size_w = ?, size_h = ?, position_x = ?, position_y = ? WHERE id = ? AND user_id = ?',
            [\$w, \$h, \$x, \$y, \$id, \$userId]
        );
    }

    public static function minimize(int \$userId, int \$id): void'''
    )
    open(p, 'w').write(c)
    print('✅ UserApplication: добавлены maximize/restore')
else:
    print('ℹ️  UserApplication: maximize уже есть')
"
php -l app/Models/UserApplication.php

# ============================================================
# 3. app/Controllers/DesktopController.php — добавить maximize/restore + передавать данные
# ============================================================
cat > app/Controllers/DesktopController.php <<'PHPEOF'
<?php
declare(strict_types=1);
namespace App\Controllers;

use App\Core\Request;
use App\Core\Response;
use App\Core\Session;
use App\Core\View;
use App\Models\User;
use App\Models\UserApplication;
use App\Models\UserDesktopState;
use App\Models\UserNotification;
use App\Models\UserSetting;
use App\Services\ActivityLogService;
use App\Services\ApplicationService;
use App\Services\AppViewDataService;

final class DesktopController
{
    public function index(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $user   = User::find($userId);
        $state  = UserDesktopState::get($userId);
        $settings = UserSetting::getByUser($userId);
        $openApps = UserApplication::listOpen($userId);
        $notifCount = UserNotification::unreadCount($userId);

        // Для каждого открытого приложения собираем его данные
        $appDataMap = [];
        foreach ($openApps as $app) {
            $appDataMap[(int) $app['id']] = AppViewDataService::forApp($app['app_key'], $userId);
        }

        View::render('desktop/index', [
            'title'      => 'Desktop',
            'user'       => $user,
            'state'      => $state,
            'settings'   => $settings,
            'openApps'   => $openApps,
            'notifCount' => $notifCount,
            'apps'       => (require BASE_PATH . '/config/app.php')['apps'] ?? [],
            'serverTime' => date('H:i'),
            'serverDate' => date('d.m.Y'),
            'appDataMap' => $appDataMap,
        ], 'app');
    }

    public function toggleStartMenu(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        UserDesktopState::toggleStartMenu($userId);
        Response::redirect('/desktop');
    }

    public function toggleNotifCenter(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        UserDesktopState::toggleNotifCenter($userId);
        Response::redirect('/desktop');
    }

    /** Открыть приложение как окно на рабочем столе. */
    public function openApp(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $appKey = (string) $request->post('app_key', '');
        $res = ApplicationService::open($userId, $appKey);
        if (!$res['ok']) {
            \Flash::error('Приложение не найдено');
        }
        Response::redirect('/desktop');
    }

    public function closeApp(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $id = (int) $request->post('id', 0);
        ApplicationService::close($userId, $id);
        Response::redirect('/desktop');
    }

    public function activateApp(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $id = (int) $request->post('id', 0);
        ApplicationService::activate($userId, $id);
        Response::redirect('/desktop');
    }

    public function minimizeApp(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $id = (int) $request->post('id', 0);
        ApplicationService::minimize($userId, $id);
        Response::redirect('/desktop');
    }

    /** Развернуть на весь экран. */
    public function maximizeApp(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $id = (int) $request->post('id', 0);
        $app = UserApplication::find($userId, $id);
        if (!$app) { Response::redirect('/desktop'); }

        // Разворачиваем на весь экран (условные размеры — 100vw × 100vh — CSS обработает)
        UserApplication::maximize($userId, $id, 100, 100);
        Response::redirect('/desktop');
    }

    /** Восстановить размеры. */
    public function restoreApp(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $id = (int) $request->post('id', 0);
        $app = UserApplication::find($userId, $id);
        if (!$app) { Response::redirect('/desktop'); }

        $cfg = (require BASE_PATH . '/config/app.php')['apps'][$app['app_key']] ?? ['w' => 720, 'h' => 480];
        UserApplication::restore($userId, $id, (int) $cfg['w'], (int) $cfg['h'], 80, 80);
        Response::redirect('/desktop');
    }

    public function lock(Request $request): void
    {
        Session::set('locked', true);
        Response::redirect('/desktop/lock');
    }

    public function lockScreen(Request $request): void
    {
        View::render('desktop/lock', [
            'title' => 'Locked',
            'user'  => User::find((int) Session::get('user_id')),
        ]);
    }

    public function unlock(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $user = User::find($userId);
        $password = (string) $request->post('password', '');

        if (!$user || !password_verify($password, $user['password_hash'])) {
            \Flash::error('Неверный пароль');
            Response::redirect('/desktop/lock');
        }
        Session::forget('locked');
        ActivityLogService::log($userId, 'unlocked', null, null, [], $request->ip);
        Response::redirect('/desktop');
    }

    public function shutdown(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        if ($userId) {
            ActivityLogService::log($userId, 'shutdown', null, null, [], $request->ip);
        }
        Session::destroy();
        View::render('desktop/shutdown', ['title' => 'Shutting down']);
    }
}
PHPEOF
php -l app/Controllers/DesktopController.php

# ============================================================
# 4. app/Services/ApplicationService.php — добавить maximize/restore
# ============================================================
python3 -c "
p = 'app/Services/ApplicationService.php'
c = open(p).read()

if 'function maximize' not in c:
    c = c.replace(
        'public static function minimize(int \$userId, int \$id): void',
        '''public static function maximize(int \$userId, int \$id, int \$w, int \$h): void
    {
        \\App\\Models\\UserApplication::maximize(\$userId, \$id, \$w, \$h);
    }

    public static function restore(int \$userId, int \$id, int \$w, int \$h, int \$x, int \$y): void
    {
        \\App\\Models\\UserApplication::restore(\$userId, \$id, \$w, \$h, \$x, \$y);
    }

    public static function minimize(int \$userId, int \$id): void'''
    )
    open(p, 'w').write(c)
    print('✅ ApplicationService: добавлены maximize/restore')
else:
    print('ℹ️  ApplicationService: уже есть')
"
php -l app/Services/ApplicationService.php

# ============================================================
# 5. routes/web.php — добавить маршруты maximize/restore
# ============================================================
python3 -c "
p = 'routes/web.php'
c = open(p).read()

if 'desktop/apps/maximize' not in c:
    c = c.replace(
        \"\$r->post('/desktop/apps/minimize',    'DesktopController@minimizeApp',     ['auth', 'csrf']);\",
        \"\$r->post('/desktop/apps/minimize',    'DesktopController@minimizeApp',     ['auth', 'csrf']);\n    \$r->post('/desktop/apps/maximize',    'DesktopController@maximizeApp',     ['auth', 'csrf']);\n    \$r->post('/desktop/apps/restore',     'DesktopController@restoreApp',      ['auth', 'csrf']);\"
    )
    open(p, 'w').write(c)
    print('✅ routes: добавлены maximize/restore')
else:
    print('ℹ️  routes: уже есть')
"

# ============================================================
# 6. resources/views/desktop/index.php — окна с кнопками, данными и fullscreen
# ============================================================
cat > resources/views/desktop/index.php <<'PHPEOF'
<?php
use App\Models\UserApplication;
$userId = (int) \App\Core\Session::get('user_id');
?>
<main class="desktop">
    <div class="desktop__icons">
        <?php foreach ($apps as $key => $meta): ?>
            <form method="POST" action="/desktop/apps/open" class="desktop-icon">
                <?= csrf_field() ?>
                <input type="hidden" name="app_key" value="<?= e($key) ?>">
                <button type="submit" class="desktop-icon__btn" title="<?= e($meta['name']) ?>">
                    <span class="desktop-icon__glyph" data-icon="<?= e($meta['icon']) ?>">
                        <?= app_icon($meta['icon']) ?>
                    </span>
                    <span class="desktop-icon__label"><?= e($meta['name']) ?></span>
                </button>
            </form>
        <?php endforeach; ?>
    </div>

    <!-- Открытые приложения (окна) -->
    <?php foreach ($openApps as $app): ?>
        <?php
        $isActive = (int) $app['is_active'] === 1;
        $isMinimized = (int) $app['is_minimized'] === 1;
        $appCfg = $apps[$app['app_key']] ?? ['name' => $app['title'], 'icon' => 'app'];
        $isMaximized = ((int) $app['size_w'] >= 100 && (int) $app['size_h'] >= 100);
        $appData = $appDataMap[(int) $app['id']] ?? [];
        ?>

        <section class="window <?= $isActive ? 'window--active' : '' ?> <?= $isMinimized ? 'window--minimized' : '' ?> <?= $isMaximized ? 'window--maximized' : '' ?>"
                 <?php if ($isMaximized): ?>
                     style="z-index: <?= (int) $app['z_index'] + 10 ?>;"
                 <?php else: ?>
                     style="left: <?= (int) $app['position_x'] ?>px; top: <?= (int) $app['position_y'] ?>px;
                            width: <?= (int) $app['size_w'] ?>px; height: <?= (int) $app['size_h'] ?>px;
                            z-index: <?= (int) $app['z_index'] + 10 ?>;"
                 <?php endif; ?>>
            <header class="window__titlebar">
                <form method="POST" action="/desktop/apps/activate" class="window__title-form">
                    <?= csrf_field() ?>
                    <input type="hidden" name="id" value="<?= (int) $app['id'] ?>">
                    <button type="submit" class="window__title-btn">
                        <span class="window__icon"><?= app_icon($appCfg['icon'] ?? 'app') ?></span>
                        <span class="window__title"><?= e($app['title']) ?></span>
                    </button>
                </form>

                <div class="window__controls">
                    <!-- Свернуть -->
                    <form method="POST" action="/desktop/apps/minimize" class="window__ctrl-form">
                        <?= csrf_field() ?>
                        <input type="hidden" name="id" value="<?= (int) $app['id'] ?>">
                        <button type="submit" class="window__ctrl window__ctrl--min" title="Свернуть">–</button>
                    </form>

                    <!-- Развернуть / Восстановить -->
                    <form method="POST" action="<?= $isMaximized ? '/desktop/apps/restore' : '/desktop/apps/maximize' ?>" class="window__ctrl-form">
                        <?= csrf_field() ?>
                        <input type="hidden" name="id" value="<?= (int) $app['id'] ?>">
                        <button type="submit" class="window__ctrl window__ctrl--max" title="<?= $isMaximized ? 'Восстановить' : 'Развернуть' ?>">
                            <?= $isMaximized ? '❐' : '☐' ?>
                        </button>
                    </form>

                    <!-- Закрыть -->
                    <form method="POST" action="/desktop/apps/close" class="window__ctrl-form">
                        <?= csrf_field() ?>
                        <input type="hidden" name="id" value="<?= (int) $app['id'] ?>">
                        <button type="submit" class="window__ctrl window__ctrl--close" title="Закрыть">×</button>
                    </form>
                </div>
            </header>

            <div class="window__body">
                <?php
                $viewFile = BASE_PATH . '/resources/views/applications/' . $app['app_key'] . '/index.php';
                if (is_file($viewFile)) {
                    // Данные для view
                    extract($appData, EXTR_SKIP);
                    $app_key = $app['app_key'];
                    $app_id = (int) $app['id'];
                    require $viewFile;
                } else {
                    echo '<div class="app-placeholder">';
                    echo '<div class="app-placeholder__icon">' . app_icon($appCfg['icon'] ?? 'app') . '</div>';
                    echo '<h2>' . e($app['title']) . '</h2>';
                    echo '<p>Приложение не найдено.</p>';
                    echo '</div>';
                }
                ?>
            </div>
        </section>
    <?php endforeach; ?>
</main>
PHPEOF

# ============================================================
# 7. public/assets/css/desktop.css — добавить стили window--maximized + кнопки
# ============================================================
python3 -c "
p = 'public/assets/css/desktop.css'
c = open(p).read()

addition = '''
/* Максимизированное окно */
.window--maximized {
    position: fixed !important;
    inset: 0 !important;
    left: 0 !important;
    top: 0 !important;
    width: 100vw !important;
    height: calc(100vh - 56px) !important;
    border-radius: 0 !important;
    z-index: 900 !important;
}

/* Кнопки управления окном */
.window__ctrl--max:hover { background: rgba(69, 214, 160, 0.2); color: #45D6A0; }
.window__ctrl--min:hover { background: rgba(255, 184, 107, 0.2); color: #FFB86B; }

/* Кнопки в правом верхнем углу — более заметные */
.window__controls { display: flex; gap: 6px; }
.window__ctrl {
    width: 30px;
    height: 30px;
    border-radius: 8px;
    border: none;
    background: rgba(108, 140, 255, 0.1);
    color: var(--text-0);
    cursor: pointer;
    font-size: 14px;
    line-height: 1;
    display: flex;
    align-items: center;
    justify-content: center;
    transition: all .15s;
    font-weight: 700;
}
.window__ctrl:hover { background: rgba(108, 140, 255, 0.25); transform: scale(1.05); }
'''

if '.window--maximized' not in c:
    c += addition
    open(p, 'w').write(c)
    print('✅ desktop.css: добавлены стили maximized + кнопки')
else:
    print('ℹ️  desktop.css: уже есть')
"

# ============================================================
# 8. ВАЖНО: убрать Warning'и в view приложений — обернуть в isset
#    (чтобы не было Undefined variable, если переменной нет)
# ============================================================
python3 -c "
import re

# Заменяем обращения к переменным на безопасные (?? default)
fixes = {
    'resources/views/applications/editor/index.php': [
        ('foreach (\$tabs as', 'foreach ((\$tabs ?? []) as'),
        ('if (\$activeTab):', 'if (!empty(\$activeTab)):'),
        ('\$activeTab[', '(\$activeTab ?? [])['),
    ],
    'resources/views/applications/calculator/index.php': [
        ('e(\$expr)', 'e(\$expr ?? \"\")'),
        ('if (\$result !== null):', 'if ((\$result ?? null) !== null):'),
        ('if (\$error):', 'if (!empty(\$error)):'),
        ('\$_SESSION[\'calc_result\']', '\$_SESSION[\'calc_result\']'),
    ],
    'resources/views/applications/notes/index.php': [
        ('foreach (\$notes as', 'foreach ((\$notes ?? []) as'),
        ('e(\$search)', 'e(\$search ?? \"\")'),
        ('\$category ===', '(\$category ?? \"\") ==='),
    ],
    'resources/views/applications/calendar/month.php': [
        ('foreach (\$byDay[\$d]', 'foreach ((\$byDay[\$d] ?? [])'),
        ('e(\$title)', 'e(\$title ?? \"\")'),
    ],
    'resources/views/applications/monitor/index.php': [
        ('\$storage[\'', '(\$storage ?? [])[\''),
        ('\$global[\'', '(\$global ?? [])[\''),
        ('foreach (\$activity as', 'foreach ((\$activity ?? []) as'),
        ('e(PHP_VERSION)', 'e(PHP_VERSION)'),
    ],
}

for path, replacements in fixes.items():
    try:
        c = open(path).read()
        for old, new in replacements:
            c = c.replace(old, new)
        open(path, 'w').write(c)
        print(f'✅ {path} — защищён от Undefined variable')
    except FileNotFoundError:
        print(f'⚠️  {path} не найден')
"

# ============================================================
# 9. Финальная проверка
# ============================================================
chmod -R 775 storage/ 2>/dev/null || true

echo ""
echo "🔍 Проверка PHP-синтаксиса..."
find app config public routes -name "*.php" -exec php -l {} \; | grep -v "No syntax errors" || echo "✅ Все PHP-файлы без ошибок"

echo ""
echo "✅ ГОТОВО! Полноценные окна приложений включены!"
echo ""
echo "📋 Что делать:"
echo "  1. Перезапусти сервер: pkill -f 'php -S'; php -S 0.0.0.0:8081 -t public public/router.php"
echo "  2. Открой http://localhost:8081/desktop"
echo "  3. Кликни иконку приложения — оно откроется в окне"
echo "  4. Справа сверху — кнопки: – (свернуть), ☐ (развернуть), × (закрыть)"
echo ""
echo "🎯 Все приложения теперь открываются внутри Desktop с наполнением!"
echo ""