#!/usr/bin/env bash
set -e

echo "🚀 NEXUS OS — Этап 3: Desktop Environment"
echo ""

# ============================================================
# 1. app/Models/UserApplication.php
# ============================================================
cat > app/Models/UserApplication.php <<'PHPEOF'
<?php
declare(strict_types=1);
namespace App\Models;

use App\Core\Database;

final class UserApplication
{
    public static function listOpen(int $userId): array
    {
        return Database::fetchAll(
            'SELECT * FROM user_applications WHERE user_id = ? ORDER BY z_index ASC, id ASC',
            [$userId]
        );
    }

    public static function find(int $userId, int $id): ?array
    {
        return Database::fetchOne(
            'SELECT * FROM user_applications WHERE id = ? AND user_id = ?',
            [$id, $userId]
        );
    }

    public static function findByKey(int $userId, string $appKey): ?array
    {
        return Database::fetchOne(
            'SELECT * FROM user_applications WHERE user_id = ? AND app_key = ?',
            [$userId, $appKey]
        );
    }

    public static function open(int $userId, string $appKey, string $title, int $w, int $h): int
    {
        $z = self::nextZIndex($userId);
        return Database::insert(
            'INSERT INTO user_applications
             (user_id, app_key, title, position_x, position_y, size_w, size_h, is_minimized, is_active, z_index)
             VALUES (?, ?, ?, ?, ?, ?, ?, 0, 0, ?)',
            [$userId, $appKey, $title, 80 + ($z * 12), 80 + ($z * 12), $w, $h, $z]
        );
    }

    public static function close(int $userId, int $id): void
    {
        Database::execute('DELETE FROM user_applications WHERE id = ? AND user_id = ?', [$id, $userId]);
    }

    public static function activate(int $userId, int $id): void
    {
        Database::execute('UPDATE user_applications SET is_active = 0 WHERE user_id = ?', [$userId]);
        $z = self::nextZIndex($userId);
        Database::execute(
            'UPDATE user_applications SET is_active = 1, is_minimized = 0, z_index = ? WHERE id = ? AND user_id = ?',
            [$z, $id, $userId]
        );
    }

    public static function minimize(int $userId, int $id): void
    {
        Database::execute(
            'UPDATE user_applications SET is_minimized = 1, is_active = 0 WHERE id = ? AND user_id = ?',
            [$id, $userId]
        );
    }

    public static function deactivateAll(int $userId): void
    {
        Database::execute('UPDATE user_applications SET is_active = 0 WHERE user_id = ?', [$userId]);
    }

    private static function nextZIndex(int $userId): int
    {
        $row = Database::fetchOne(
            'SELECT COALESCE(MAX(z_index), 0) AS m FROM user_applications WHERE user_id = ?',
            [$userId]
        );
        return ((int) ($row['m'] ?? 0)) + 1;
    }
}
PHPEOF

# ============================================================
# 2. app/Models/UserDesktopState.php
# ============================================================
cat > app/Models/UserDesktopState.php <<'PHPEOF'
<?php
declare(strict_types=1);
namespace App\Models;

use App\Core\Database;

final class UserDesktopState
{
    public static function get(int $userId): array
    {
        $row = Database::fetchOne('SELECT * FROM user_desktop_state WHERE user_id = ?', [$userId]);
        if (!$row) {
            Database::insert('INSERT IGNORE INTO user_desktop_state (user_id) VALUES (?)', [$userId]);
            $row = Database::fetchOne('SELECT * FROM user_desktop_state WHERE user_id = ?', [$userId]);
        }
        return $row;
    }

    public static function toggleStartMenu(int $userId): void
    {
        Database::execute(
            'UPDATE user_desktop_state SET startmenu_open = 1 - startmenu_open, notifcenter_open = 0 WHERE user_id = ?',
            [$userId]
        );
    }

    public static function toggleNotifCenter(int $userId): void
    {
        Database::execute(
            'UPDATE user_desktop_state SET notifcenter_open = 1 - notifcenter_open, startmenu_open = 0 WHERE user_id = ?',
            [$userId]
        );
    }

    public static function closeAll(int $userId): void
    {
        Database::execute(
            'UPDATE user_desktop_state SET startmenu_open = 0, notifcenter_open = 0 WHERE user_id = ?',
            [$userId]
        );
    }
}
PHPEOF

# ============================================================
# 3. app/Services/ApplicationService.php
# ============================================================
cat > app/Services/ApplicationService.php <<'PHPEOF'
<?php
declare(strict_types=1);
namespace App\Services;

use App\Core\Database;
use App\Models\UserApplication;

final class ApplicationService
{
    private static function cfg(): array
    {
        $app = require BASE_PATH . '/config/app.php';
        return $app['apps'] ?? [];
    }

    /** Открыть приложение (или активировать, если уже открыто). */
    public static function open(int $userId, string $appKey): array
    {
        $cfg = self::cfg();
        if (!isset($cfg[$appKey])) {
            return ['ok' => false, 'error' => 'Unknown application'];
        }
        $meta = $cfg[$appKey];

        $existing = UserApplication::findByKey($userId, $appKey);
        if ($existing) {
            UserApplication::activate($userId, (int) $existing['id']);
            UserDesktopStateHelper::closeAll($userId);
            return ['ok' => true, 'id' => (int) $existing['id'], 'reused' => true];
        }

        $id = UserApplication::open($userId, $appKey, $meta['name'], (int) $meta['w'], (int) $meta['h']);
        UserApplication::activate($userId, $id);
        UserDesktopStateHelper::closeAll($userId);
        ActivityLogService::log($userId, 'app_opened', 'app', $id, ['app_key' => $appKey], $_SERVER['REMOTE_ADDR'] ?? '');
        return ['ok' => true, 'id' => $id, 'reused' => false];
    }

    public static function close(int $userId, int $id): void
    {
        UserApplication::close($userId, $id);
        ActivityLogService::log($userId, 'app_closed', 'app', $id, [], $_SERVER['REMOTE_ADDR'] ?? '');
    }

    public static function activate(int $userId, int $id): void
    {
        if (!UserApplication::find($userId, $id)) return;
        UserApplication::activate($userId, $id);
        UserDesktopStateHelper::closeAll($userId);
    }

    public static function minimize(int $userId, int $id): void
    {
        UserApplication::minimize($userId, $id);
    }
}

/**
 * Внутренний помощник для сброса оверлеев.
 */
final class UserDesktopStateHelper
{
    public static function closeAll(int $userId): void
    {
        Database::execute(
            'UPDATE user_desktop_state SET startmenu_open = 0, notifcenter_open = 0 WHERE user_id = ?',
            [$userId]
        );
    }
}
PHPEOF

# ============================================================
# 4. app/Controllers/DesktopController.php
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

# ============================================================
# 5. app/Models/UserNotification.php (пока простая)
# ============================================================
cat > app/Models/UserNotification.php <<'PHPEOF'
<?php
declare(strict_types=1);
namespace App\Models;

use App\Core\Database;

final class UserNotification
{
    public static function push(
        int $userId,
        string $type,
        string $title,
        string $body = '',
        string $level = 'info'
    ): int {
        return Database::insert(
            'INSERT INTO user_notifications (user_id, type, title, body, level)
             VALUES (?, ?, ?, ?, ?)',
            [$userId, $type, $title, $body, $level]
        );
    }

    public static function listForUser(int $userId, int $limit = 50): array
    {
        return Database::fetchAll(
            'SELECT * FROM user_notifications WHERE user_id = ? ORDER BY created_at DESC LIMIT ' . (int) $limit,
            [$userId]
        );
    }

    public static function unreadCount(int $userId): int
    {
        $row = Database::fetchOne(
            'SELECT COUNT(*) AS c FROM user_notifications WHERE user_id = ? AND is_read = 0',
            [$userId]
        );
        return (int) ($row['c'] ?? 0);
    }

    public static function markRead(int $userId, int $id): void
    {
        Database::execute(
            'UPDATE user_notifications SET is_read = 1 WHERE id = ? AND user_id = ?',
            [$id, $userId]
        );
    }

    public static function markAllRead(int $userId): void
    {
        Database::execute('UPDATE user_notifications SET is_read = 1 WHERE user_id = ?', [$userId]);
    }

    public static function delete(int $userId, int $id): void
    {
        Database::execute('DELETE FROM user_notifications WHERE id = ? AND user_id = ?', [$id, $userId]);
    }
}
PHPEOF

# ============================================================
# 6. resources/views/layouts/app.php
# ============================================================
cat > resources/views/layouts/app.php <<'PHPEOF'
<!DOCTYPE html>
<html lang="ru" data-theme="<?= e($settings['theme'] ?? 'dark') ?>">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title><?= e($title ?? 'NEXUS OS') ?> — NEXUS OS</title>
    <link rel="stylesheet" href="/assets/css/base.css">
    <link rel="stylesheet" href="/assets/css/themes/dark.css">
    <link rel="stylesheet" href="/assets/css/desktop.css">
    <link rel="stylesheet" href="/assets/css/apps.css">
    <style>
        :root {
            --accent: <?= e($settings['accent_color'] ?? '#6C8CFF') ?>;
            --accent-2: <?= e($settings['secondary_accent'] ?? '#9B7CFF') ?>;
        }
    </style>
</head>
<body class="os-body">
    <div class="os-wallpaper" data-wallpaper="<?= e($settings['wallpaper'] ?? 'aurora') ?>"></div>

    <?php include BASE_PATH . '/resources/views/partials/flash.php'; ?>
    <?= $content ?>

    <!-- Taskbar -->
    <?php include BASE_PATH . '/resources/views/partials/taskbar.php'; ?>

    <!-- Start menu overlay -->
    <?php if (!empty($state['startmenu_open'])): ?>
        <?php include BASE_PATH . '/resources/views/partials/startmenu.php'; ?>
    <?php endif; ?>

    <!-- Notification center overlay -->
    <?php if (!empty($state['notifcenter_open'])): ?>
        <?php include BASE_PATH . '/resources/views/partials/notification-center.php'; ?>
    <?php endif; ?>
</body>
</html>
PHPEOF

# ============================================================
# 7. resources/views/desktop/index.php
# ============================================================
cat > resources/views/desktop/index.php <<'PHPEOF'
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
        ?>
        <section class="window <?= $isActive ? 'window--active' : '' ?> <?= $isMinimized ? 'window--minimized' : '' ?>"
                 style="left: <?= (int) $app['position_x'] ?>px; top: <?= (int) $app['position_y'] ?>px;
                        width: <?= (int) $app['size_w'] ?>px; height: <?= (int) $app['size_h'] ?>px;
                        z-index: <?= (int) $app['z_index'] + 10 ?>;">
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
                    <form method="POST" action="/desktop/apps/minimize" class="window__ctrl-form">
                        <?= csrf_field() ?>
                        <input type="hidden" name="id" value="<?= (int) $app['id'] ?>">
                        <button type="submit" class="window__ctrl window__ctrl--min" title="Свернуть">–</button>
                    </form>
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
                    $appData = $app;
                    include $viewFile;
                } else {
                    echo '<div class="app-placeholder">';
                    echo '<div class="app-placeholder__icon">' . app_icon($appCfg['icon'] ?? 'app') . '</div>';
                    echo '<h2>' . e($app['title']) . '</h2>';
                    echo '<p>Это приложение будет реализовано на следующих этапах.</p>';
                    echo '</div>';
                }
                ?>
            </div>
        </section>
    <?php endforeach; ?>
</main>
PHPEOF

# ============================================================
# 8. resources/views/partials/taskbar.php
# ============================================================
cat > resources/views/partials/taskbar.php <<'PHPEOF'
<footer class="taskbar">
    <form method="POST" action="/desktop/start-menu/toggle" class="taskbar__start-form">
        <?= csrf_field() ?>
        <button type="submit" class="taskbar__start <?= !empty($state['startmenu_open']) ? 'is-active' : '' ?>" title="Меню">
            <span class="taskbar__start-logo">
                <svg width="20" height="20" viewBox="0 0 28 28" fill="none">
                    <rect x="2" y="2" width="10" height="10" rx="2.5" fill="url(#tb-g)"/>
                    <rect x="16" y="2" width="10" height="10" rx="2.5" fill="url(#tb-g)" opacity="0.6"/>
                    <rect x="2" y="16" width="10" height="10" rx="2.5" fill="url(#tb-g)" opacity="0.6"/>
                    <rect x="16" y="16" width="10" height="10" rx="2.5" fill="url(#tb-g)"/>
                    <defs>
                        <linearGradient id="tb-g" x1="0" y1="0" x2="28" y2="28">
                            <stop stop-color="#6C8CFF"/>
                            <stop offset="1" stop-color="#9B7CFF"/>
                        </linearGradient>
                    </defs>
                </svg>
            </span>
        </button>
    </form>

    <div class="taskbar__apps">
        <?php foreach ($openApps as $app): ?>
            <?php $isActive = (int) $app['is_active'] === 1; ?>
            <form method="POST" action="/desktop/apps/activate" class="taskbar__app-form">
                <?= csrf_field() ?>
                <input type="hidden" name="id" value="<?= (int) $app['id'] ?>">
                <button type="submit" class="taskbar__app <?= $isActive ? 'is-active' : '' ?> <?= (int) $app['is_minimized'] ? 'is-minimized' : '' ?>">
                    <span class="taskbar__app-icon"><?= app_icon($apps[$app['app_key']]['icon'] ?? 'app') ?></span>
                    <span class="taskbar__app-title"><?= e($app['title']) ?></span>
                </button>
            </form>
        <?php endforeach; ?>
    </div>

    <div class="taskbar__right">
        <form method="POST" action="/desktop/notifications/toggle" class="taskbar__icon-form">
            <?= csrf_field() ?>
            <button type="submit" class="taskbar__icon-btn" title="Уведомления">
                <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                    <path d="M18 8a6 6 0 0 0-12 0c0 7-3 9-3 9h18s-3-2-3-9"/>
                    <path d="M13.73 21a2 2 0 0 1-3.46 0"/>
                </svg>
                <?php if (!empty($notifCount)): ?>
                    <span class="taskbar__badge"><?= (int) $notifCount ?></span>
                <?php endif; ?>
            </button>
        </form>

        <div class="taskbar__clock">
            <div class="taskbar__time"><?= e($serverTime ?? date('H:i')) ?></div>
            <div class="taskbar__date"><?= e($serverDate ?? date('d.m.Y')) ?></div>
        </div>

        <div class="taskbar__user">
            <span class="taskbar__user-avatar">
                <?= strtoupper(mb_substr(Session::get('user_display', 'U'), 0, 1)) ?>
            </span>
            <span class="taskbar__user-name"><?= e(Session::get('user_display', 'User')) ?></span>
        </div>

        <form method="POST" action="/logout" class="taskbar__icon-form">
            <?= csrf_field() ?>
            <button type="submit" class="taskbar__icon-btn" title="Выйти">
                <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                    <path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4"/>
                    <polyline points="16 17 21 12 16 7"/>
                    <line x1="21" y1="12" x2="9" y2="12"/>
                </svg>
            </button>
        </form>
    </div>
</footer>
PHPEOF

# ============================================================
# 9. resources/views/partials/startmenu.php
# ============================================================
cat > resources/views/partials/startmenu.php <<'PHPEOF'
<div class="startmenu">
    <div class="startmenu__header">
        <div class="startmenu__user-avatar">
            <?= strtoupper(mb_substr(Session::get('user_display', 'U'), 0, 1)) ?>
        </div>
        <div class="startmenu__user-info">
            <div class="startmenu__user-name"><?= e(Session::get('user_display', 'User')) ?></div>
            <div class="startmenu__user-email"><?= e(Session::get('user_email', '')) ?></div>
        </div>
    </div>

    <div class="startmenu__section-title">Приложения</div>
    <div class="startmenu__grid">
        <?php foreach ($apps as $key => $meta): ?>
            <form method="POST" action="/desktop/apps/open" class="startmenu__app-form">
                <?= csrf_field() ?>
                <input type="hidden" name="app_key" value="<?= e($key) ?>">
                <button type="submit" class="startmenu__app">
                    <span class="startmenu__app-icon"><?= app_icon($meta['icon']) ?></span>
                    <span class="startmenu__app-name"><?= e($meta['name']) ?></span>
                </button>
            </form>
        <?php endforeach; ?>
    </div>

    <div class="startmenu__footer">
        <a href="/settings" class="startmenu__link">⚙ Настройки</a>
        <a href="/profile" class="startmenu__link">👤 Профиль</a>
        <?php if (Session::get('user_role') === 'admin'): ?>
            <a href="/admin" class="startmenu__link">🛡 Админ-панель</a>
        <?php endif; ?>
    </div>
</div>
PHPEOF

# ============================================================
# 10. resources/views/partials/notification-center.php
# ============================================================
cat > resources/views/partials/notification-center.php <<'PHPEOF'
<?php
use App\Models\UserNotification;
$userId = (int) Session::get('user_id');
$notifications = UserNotification::listForUser($userId, 20);
?>
<aside class="notif-center">
    <header class="notif-center__header">
        <h2>Уведомления</h2>
        <form method="POST" action="/notifications/read-all" class="notif-center__readall">
            <?= csrf_field() ?>
            <button type="submit" class="btn btn--ghost" style="padding:6px 12px;font-size:12px;">Прочитать все</button>
        </form>
    </header>

    <div class="notif-center__list">
        <?php if (empty($notifications)): ?>
            <div class="notif-center__empty">Пока нет уведомлений</div>
        <?php else: ?>
            <?php foreach ($notifications as $n): ?>
                <div class="notif-item <?= (int) $n['is_read'] ? 'notif-item--read' : '' ?>">
                    <div class="notif-item__level notif-item__level--<?= e($n['level']) ?>"></div>
                    <div class="notif-item__body">
                        <div class="notif-item__title"><?= e($n['title']) ?></div>
                        <?php if (!empty($n['body'])): ?>
                            <div class="notif-item__text"><?= e($n['body']) ?></div>
                        <?php endif; ?>
                        <div class="notif-item__time"><?= e($n['created_at']) ?></div>
                    </div>
                </div>
            <?php endforeach; ?>
        <?php endif; ?>
    </div>
</aside>
PHPEOF

# ============================================================
# 11. app/Helpers/Icons.php (иконки приложений)
# ============================================================
cat > app/Helpers/Icons.php <<'PHPEOF'
<?php
declare(strict_types=1);

if (!function_exists('app_icon')) {
    function app_icon(string $name): string
    {
        $icons = [
            'folder'   => '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><path d="M3 7a2 2 0 0 1 2-2h4l2 2h8a2 2 0 0 1 2 2v9a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V7z"/></svg>',
            'terminal' => '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><rect x="3" y="4" width="18" height="16" rx="2"/><path d="M7 9l4 3-4 3M13 15h4"/></svg>',
            'edit'     => '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><path d="M12 20h9"/><path d="M16.5 3.5a2.12 2.12 0 0 1 3 3L7 19l-4 1 1-4L16.5 3.5z"/></svg>',
            'calc'     => '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><rect x="4" y="2" width="16" height="20" rx="2"/><path d="M8 6h8M8 11h2M12 11h2M16 11h2M8 15h2M12 15h2M16 15h2M8 19h10"/></svg>',
            'note'     => '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/><line x1="8" y1="13" x2="16" y2="13"/><line x1="8" y1="17" x2="14" y2="17"/></svg>',
            'calendar' => '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><rect x="3" y="4" width="18" height="18" rx="2"/><line x1="16" y1="2" x2="16" y2="6"/><line x1="8" y1="2" x2="8" y2="6"/><line x1="3" y1="10" x2="21" y2="10"/></svg>',
            'image'    => '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><rect x="3" y="3" width="18" height="18" rx="2"/><circle cx="8.5" cy="8.5" r="1.5"/><path d="M21 15l-5-5L5 21"/></svg>',
            'settings' => '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><circle cx="12" cy="12" r="3"/><path d="M19.4 15a1.65 1.65 0 0 0 .33 1.82l.06.06a2 2 0 0 1-2.83 2.83l-.06-.06a1.65 1.65 0 0 0-1.82-.33 1.65 1.65 0 0 0-1 1.51V21a2 2 0 0 1-4 0v-.09A1.65 1.65 0 0 0 9 19.4a1.65 1.65 0 0 0-1.82.33l-.06.06a2 2 0 0 1-2.83-2.83l.06-.06a1.65 1.65 0 0 0 .33-1.82 1.65 1.65 0 0 0-1.51-1H3a2 2 0 0 1 0-4h.09A1.65 1.65 0 0 0 4.6 9a1.65 1.65 0 0 0-.33-1.82l-.06-.06a2 2 0 0 1 2.83-2.83l.06.06a1.65 1.65 0 0 0 1.82.33H9a1.65 1.65 0 0 0 1-1.51V3a2 2 0 0 1 4 0v.09a1.65 1.65 0 0 0 1 1.51 1.65 1.65 0 0 0 1.82-.33l.06-.06a2 2 0 0 1 2.83 2.83l-.06.06a1.65 1.65 0 0 0-.33 1.82V9a1.65 1.65 0 0 0 1.51 1H21a2 2 0 0 1 0 4h-.09a1.65 1.65 0 0 0-1.51 1z"/></svg>',
            'monitor'  => '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><rect x="2" y="3" width="20" height="14" rx="2"/><line x1="8" y1="21" x2="16" y2="21"/><line x1="12" y1="17" x2="12" y2="21"/></svg>',
            'info'     => '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><circle cx="12" cy="12" r="10"/><line x1="12" y1="16" x2="12" y2="12"/><line x1="12" y1="8" x2="12.01" y2="8"/></svg>',
            'app'      => '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><rect x="3" y="3" width="18" height="18" rx="2"/></svg>',
        ];
        return $icons[$name] ?? $icons['app'];
    }
}
PHPEOF

# ============================================================
# 12. resources/views/desktop/lock.php
# ============================================================
cat > resources/views/desktop/lock.php <<'PHPEOF'
<!DOCTYPE html>
<html lang="ru">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Locked — NEXUS OS</title>
    <link rel="stylesheet" href="/assets/css/base.css">
    <link rel="stylesheet" href="/assets/css/auth.css">
</head>
<body class="auth-body">
    <div class="auth-bg">
        <div class="auth-bg__glow auth-bg__glow--1"></div>
        <div class="auth-bg__glow auth-bg__glow--2"></div>
        <div class="auth-bg__grid"></div>
    </div>
    <div class="auth-shell">
        <div class="auth-card" style="text-align:center;">
            <div style="font-size:48px;font-weight:800;background:linear-gradient(135deg,#6C8CFF,#9B7CFF);-webkit-background-clip:text;background-clip:text;color:transparent;">🔒</div>
            <h1 class="auth-card__title">Экран заблокирован</h1>
            <p class="auth-card__subtitle"><?= e($user['display_name'] ?? $user['username'] ?? 'User') ?></p>

            <?php include BASE_PATH . '/resources/views/partials/flash.php'; ?>

            <form method="POST" action="/desktop/unlock" autocomplete="off">
                <?= csrf_field() ?>
                <div class="field">
                    <input type="password" name="password" placeholder="Введите пароль" required autofocus>
                </div>
                <button type="submit" class="btn btn--primary btn--block">Разблокировать</button>
            </form>
        </div>
    </div>
</body>
</html>
PHPEOF

# ============================================================
# 13. resources/views/desktop/shutdown.php
# ============================================================
cat > resources/views/desktop/shutdown.php <<'PHPEOF'
<!DOCTYPE html>
<html lang="ru">
<head>
    <meta charset="UTF-8">
    <title>Shutdown — NEXUS OS</title>
    <style>
        body {
            margin: 0; min-height: 100vh; display: grid; place-items: center;
            background: #080B12; color: #F1F4FC; font-family: system-ui, sans-serif;
            text-align: center;
        }
        .wrap { padding: 40px; }
        h1 { font-size: 28px; margin: 0 0 12px; }
        p { color: #8995AA; margin: 0 0 24px; }
        a { display: inline-block; padding: 12px 28px; background: #6C8CFF; color: #fff;
            text-decoration: none; border-radius: 12px; font-weight: 600; }
        a:hover { background: #5A7BE8; }
    </style>
</head>
<body>
    <div class="wrap">
        <h1>NEXUS OS</h1>
        <p>Сессия завершена. До скорой встречи!</p>
        <a href="/login">Войти снова</a>
    </div>
</body>
</html>
PHPEOF

# ============================================================
# 14. public/assets/css/desktop.css
# ============================================================
cat > public/assets/css/desktop.css <<'CSSEOF'
/* NEXUS OS — Desktop */
.os-body {
    margin: 0;
    min-height: 100vh;
    overflow: hidden;
    background: var(--bg-0);
    position: relative;
}

.os-wallpaper {
    position: fixed;
    inset: 0;
    z-index: 0;
    background:
        radial-gradient(ellipse at 20% 20%, rgba(108,140,255,0.35) 0%, transparent 60%),
        radial-gradient(ellipse at 80% 80%, rgba(155,124,255,0.3) 0%, transparent 60%),
        radial-gradient(ellipse at 50% 50%, rgba(69,214,160,0.08) 0%, transparent 70%),
        linear-gradient(135deg, #080B12 0%, #101622 100%);
    animation: wallpaper-drift 20s ease-in-out infinite;
}
@keyframes wallpaper-drift {
    0%, 100% { filter: hue-rotate(0deg); }
    50% { filter: hue-rotate(15deg); }
}

.desktop {
    position: relative;
    z-index: 1;
    height: 100vh;
    padding: 24px 24px 80px 24px;
    overflow: hidden;
}

.desktop__icons {
    display: grid;
    grid-template-columns: repeat(auto-fill, 96px);
    grid-auto-rows: 108px;
    gap: 8px;
    max-height: calc(100vh - 100px);
    align-content: start;
}

.desktop-icon {
    margin: 0;
    display: flex;
    flex-direction: column;
    align-items: center;
}
.desktop-icon__btn {
    width: 100%;
    padding: 12px 8px;
    background: transparent;
    border: 1px solid transparent;
    border-radius: var(--radius-md);
    color: var(--text-0);
    cursor: pointer;
    display: flex;
    flex-direction: column;
    align-items: center;
    gap: 8px;
    transition: all .18s ease;
}
.desktop-icon__btn:hover {
    background: rgba(108,140,255,0.12);
    border-color: rgba(108,140,255,0.25);
    transform: translateY(-2px);
}
.desktop-icon__glyph {
    display: flex;
    align-items: center;
    justify-content: center;
    width: 48px;
    height: 48px;
    border-radius: 12px;
    background: linear-gradient(135deg, rgba(108,140,255,0.2), rgba(155,124,255,0.2));
    border: 1px solid rgba(108,140,255,0.35);
    color: var(--text-0);
    transition: all .18s;
}
.desktop-icon__glyph svg { width: 22px; height: 22px; }
.desktop-icon__btn:hover .desktop-icon__glyph {
    background: linear-gradient(135deg, var(--accent), var(--accent-2));
    border-color: transparent;
    box-shadow: 0 6px 18px rgba(108,140,255,0.4);
}
.desktop-icon__label {
    font-size: 11px;
    font-weight: 500;
    text-align: center;
    line-height: 1.2;
    color: var(--text-0);
    text-shadow: 0 1px 4px rgba(0,0,0,0.6);
}

/* Окна */
.window {
    position: fixed;
    background: rgba(21,30,45,0.92);
    backdrop-filter: blur(20px);
    -webkit-backdrop-filter: blur(20px);
    border: 1px solid rgba(108,140,255,0.22);
    border-radius: var(--radius-lg);
    box-shadow: var(--shadow-lg), inset 0 1px 0 rgba(255,255,255,0.05);
    display: flex;
    flex-direction: column;
    overflow: hidden;
    transition: opacity .18s, transform .18s, border-color .18s;
}
.window--active {
    border-color: rgba(108,140,255,0.5);
    box-shadow: var(--shadow-lg), 0 0 0 1px rgba(108,140,255,0.25), 0 0 40px rgba(108,140,255,0.15);
}
.window--minimized {
    opacity: 0;
    transform: translateY(24px);
    pointer-events: none;
    height: 0 !important;
}

.window__titlebar {
    display: flex;
    align-items: center;
    justify-content: space-between;
    padding: 8px 12px;
    background: rgba(15,22,35,0.7);
    border-bottom: 1px solid rgba(108,140,255,0.15);
    user-select: none;
    flex-shrink: 0;
}
.window__title-form, .window__ctrl-form { margin: 0; }
.window__title-btn {
    background: transparent;
    border: none;
    color: var(--text-0);
    padding: 4px 6px;
    border-radius: 6px;
    cursor: pointer;
    display: flex;
    align-items: center;
    gap: 8px;
    font-size: 13px;
    font-weight: 600;
}
.window__title-btn:hover { background: rgba(108,140,255,0.1); }
.window__icon { width: 16px; height: 16px; display: inline-flex; }
.window__icon svg { width: 16px; height: 16px; }
.window__controls { display: flex; gap: 4px; }
.window__ctrl {
    width: 26px;
    height: 26px;
    border-radius: 8px;
    border: none;
    background: transparent;
    color: var(--text-1);
    cursor: pointer;
    font-size: 16px;
    line-height: 1;
    display: flex;
    align-items: center;
    justify-content: center;
    transition: all .15s;
}
.window__ctrl:hover { background: rgba(108,140,255,0.15); color: var(--text-0); }
.window__ctrl--close:hover { background: rgba(255,100,124,0.2); color: var(--danger); }

.window__body {
    flex: 1;
    overflow: auto;
    background: var(--bg-1);
}

.app-placeholder {
    height: 100%;
    display: grid;
    place-items: center;
    text-align: center;
    padding: 24px;
}
.app-placeholder__icon {
    width: 72px; height: 72px;
    border-radius: 20px;
    background: linear-gradient(135deg, rgba(108,140,255,0.2), rgba(155,124,255,0.2));
    border: 1px solid rgba(108,140,255,0.3);
    display: flex; align-items: center; justify-content: center;
    margin: 0 auto 16px;
    color: var(--accent);
}
.app-placeholder__icon svg { width: 36px; height: 36px; }
.app-placeholder h2 { margin: 0 0 8px; font-size: 20px; }
.app-placeholder p { color: var(--text-1); margin: 0; }

/* Taskbar */
.taskbar {
    position: fixed;
    bottom: 0; left: 0; right: 0;
    height: 56px;
    background: rgba(15,22,35,0.75);
    backdrop-filter: blur(24px);
    -webkit-backdrop-filter: blur(24px);
    border-top: 1px solid rgba(108,140,255,0.2);
    display: flex;
    align-items: center;
    padding: 0 12px;
    gap: 8px;
    z-index: 1000;
    box-shadow: 0 -8px 32px rgba(0,0,0,0.35);
}
.taskbar__start-form, .taskbar__app-form, .taskbar__icon-form { margin: 0; }

.taskbar__start {
    width: 42px;
    height: 42px;
    border-radius: 12px;
    border: 1px solid rgba(108,140,255,0.25);
    background: rgba(108,140,255,0.08);
    cursor: pointer;
    display: grid;
    place-items: center;
    transition: all .18s;
}
.taskbar__start:hover, .taskbar__start.is-active {
    background: linear-gradient(135deg, rgba(108,140,255,0.3), rgba(155,124,255,0.3));
    border-color: var(--accent);
    transform: scale(1.05);
}

.taskbar__apps {
    flex: 1;
    display: flex;
    gap: 6px;
    overflow-x: auto;
    padding: 0 4px;
}
.taskbar__app {
    display: flex;
    align-items: center;
    gap: 8px;
    padding: 8px 12px;
    border-radius: 10px;
    background: rgba(255,255,255,0.03);
    border: 1px solid transparent;
    color: var(--text-1);
    cursor: pointer;
    font-size: 12px;
    font-weight: 500;
    white-space: nowrap;
    transition: all .15s;
}
.taskbar__app:hover {
    background: rgba(108,140,255,0.1);
    color: var(--text-0);
}
.taskbar__app.is-active {
    background: rgba(108,140,255,0.18);
    border-color: rgba(108,140,255,0.4);
    color: var(--text-0);
}
.taskbar__app.is-minimized { opacity: 0.6; }
.taskbar__app-icon { width: 16px; height: 16px; display: inline-flex; }
.taskbar__app-icon svg { width: 16px; height: 16px; }

.taskbar__right {
    display: flex;
    align-items: center;
    gap: 8px;
}
.taskbar__icon-btn {
    position: relative;
    width: 38px;
    height: 38px;
    border-radius: 10px;
    background: transparent;
    border: none;
    color: var(--text-1);
    cursor: pointer;
    display: grid;
    place-items: center;
    transition: all .15s;
}
.taskbar__icon-btn:hover { background: rgba(108,140,255,0.12); color: var(--text-0); }
.taskbar__badge {
    position: absolute;
    top: 4px; right: 4px;
    min-width: 16px;
    height: 16px;
    padding: 0 4px;
    border-radius: 8px;
    background: var(--danger);
    color: #fff;
    font-size: 10px;
    font-weight: 700;
    display: grid;
    place-items: center;
}

.taskbar__clock {
    padding: 6px 12px;
    text-align: right;
    line-height: 1.2;
}
.taskbar__time { font-size: 13px; font-weight: 600; }
.taskbar__date { font-size: 10px; color: var(--text-1); }

.taskbar__user {
    display: flex;
    align-items: center;
    gap: 8px;
    padding: 6px 12px 6px 6px;
    border-radius: 10px;
    background: rgba(108,140,255,0.08);
    border: 1px solid rgba(108,140,255,0.18);
}
.taskbar__user-avatar {
    width: 30px; height: 30px;
    border-radius: 8px;
    background: linear-gradient(135deg, var(--accent), var(--accent-2));
    display: grid;
    place-items: center;
    font-weight: 700;
    font-size: 13px;
    color: #fff;
}
.taskbar__user-name { font-size: 12px; font-weight: 600; max-width: 120px; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }

/* Start menu */
.startmenu {
    position: fixed;
    bottom: 68px;
    left: 12px;
    width: 380px;
    max-height: calc(100vh - 96px);
    background: rgba(21,30,45,0.95);
    backdrop-filter: blur(28px);
    -webkit-backdrop-filter: blur(28px);
    border: 1px solid rgba(108,140,255,0.25);
    border-radius: var(--radius-xl);
    box-shadow: var(--shadow-lg);
    padding: 20px;
    z-index: 999;
    animation: startmenu-in .2s ease-out;
}
@keyframes startmenu-in {
    from { opacity: 0; transform: translateY(12px); }
    to { opacity: 1; transform: translateY(0); }
}
.startmenu__header {
    display: flex;
    align-items: center;
    gap: 12px;
    padding-bottom: 16px;
    border-bottom: 1px solid rgba(108,140,255,0.15);
    margin-bottom: 16px;
}
.startmenu__user-avatar {
    width: 44px; height: 44px;
    border-radius: 12px;
    background: linear-gradient(135deg, var(--accent), var(--accent-2));
    display: grid; place-items: center;
    font-weight: 800; font-size: 18px; color: #fff;
}
.startmenu__user-name { font-size: 14px; font-weight: 700; }
.startmenu__user-email { font-size: 11px; color: var(--text-1); }

.startmenu__section-title {
    font-size: 11px;
    text-transform: uppercase;
    letter-spacing: 0.08em;
    color: var(--text-1);
    margin-bottom: 12px;
}
.startmenu__grid {
    display: grid;
    grid-template-columns: repeat(3, 1fr);
    gap: 8px;
    max-height: 320px;
    overflow-y: auto;
}
.startmenu__app-form { margin: 0; }
.startmenu__app {
    width: 100%;
    padding: 14px 8px;
    background: rgba(255,255,255,0.03);
    border: 1px solid transparent;
    border-radius: var(--radius-md);
    color: var(--text-0);
    cursor: pointer;
    display: flex;
    flex-direction: column;
    align-items: center;
    gap: 8px;
    transition: all .15s;
}
.startmenu__app:hover {
    background: rgba(108,140,255,0.14);
    border-color: rgba(108,140,255,0.35);
    transform: translateY(-2px);
}
.startmenu__app-icon { color: var(--accent); }
.startmenu__app-icon svg { width: 22px; height: 22px; }
.startmenu__app-name { font-size: 11px; font-weight: 500; text-align: center; line-height: 1.2; }

.startmenu__footer {
    display: flex;
    justify-content: space-between;
    margin-top: 16px;
    padding-top: 16px;
    border-top: 1px solid rgba(108,140,255,0.15);
}
.startmenu__link {
    font-size: 12px;
    color: var(--text-1);
    text-decoration: none;
    padding: 6px 10px;
    border-radius: 8px;
    transition: all .15s;
}
.startmenu__link:hover { background: rgba(108,140,255,0.1); color: var(--text-0); }

/* Notification center */
.notif-center {
    position: fixed;
    top: 12px;
    right: 12px;
    bottom: 68px;
    width: 380px;
    background: rgba(21,30,45,0.95);
    backdrop-filter: blur(28px);
    -webkit-backdrop-filter: blur(28px);
    border: 1px solid rgba(108,140,255,0.25);
    border-radius: var(--radius-xl);
    box-shadow: var(--shadow-lg);
    padding: 20px;
    z-index: 999;
    display: flex;
    flex-direction: column;
    animation: notif-in .2s ease-out;
}
@keyframes notif-in {
    from { opacity: 0; transform: translateX(12px); }
    to { opacity: 1; transform: translateX(0); }
}
.notif-center__header {
    display: flex;
    justify-content: space-between;
    align-items: center;
    padding-bottom: 16px;
    border-bottom: 1px solid rgba(108,140,255,0.15);
    margin-bottom: 12px;
}
.notif-center__header h2 { margin: 0; font-size: 16px; }
.notif-center__list { flex: 1; overflow-y: auto; display: flex; flex-direction: column; gap: 8px; }
.notif-center__empty { color: var(--text-1); text-align: center; padding: 40px 0; font-size: 13px; }
.notif-item {
    display: flex;
    gap: 12px;
    padding: 12px;
    background: rgba(255,255,255,0.03);
    border: 1px solid rgba(108,140,255,0.12);
    border-radius: var(--radius-md);
}
.notif-item--read { opacity: 0.6; }
.notif-item__level { width: 3px; border-radius: 2px; flex-shrink: 0; background: var(--info); }
.notif-item__level--success { background: var(--success); }
.notif-item__level--error { background: var(--danger); }
.notif-item__level--warning { background: var(--warning); }
.notif-item__body { flex: 1; }
.notif-item__title { font-size: 13px; font-weight: 600; margin-bottom: 4px; }
.notif-item__text { font-size: 12px; color: var(--text-1); margin-bottom: 4px; }
.notif-item__time { font-size: 10px; color: var(--text-1); }

@media (max-width: 760px) {
    .taskbar__user-name { display: none; }
    .taskbar__clock { padding: 6px; }
    .taskbar__date { display: none; }
    .startmenu { left: 8px; right: 8px; width: auto; }
    .notif-center { left: 8px; right: 8px; width: auto; }
    .window { left: 8px !important; right: 8px !important; top: 8px !important; width: calc(100vw - 16px) !important; height: calc(100vh - 80px) !important; }
}
CSSEOF

# ============================================================
# 15. public/assets/css/apps.css
# ============================================================
cat > public/assets/css/apps.css <<'CSSEOF'
/* NEXUS OS — Apps (базовые стили, будут расширены на этапах 4-6) */
.window__body {
    color: var(--text-0);
}
CSSEOF

# ============================================================
# 16. public/assets/css/themes/dark.css
# ============================================================
cat > public/assets/css/themes/dark.css <<'CSSEOF'
/* NEXUS OS — Dark theme (default) */
:root {
    --bg-0: #080B12;
    --bg-1: #101622;
    --bg-2: #151E2D;
    --accent: #6C8CFF;
    --accent-2: #9B7CFF;
    --text-0: #F1F4FC;
    --text-1: #8995AA;
    --success: #45D6A0;
    --danger: #FF647C;
    --warning: #FFB86B;
    --info: #6C8CFF;
}
CSSEOF

# ============================================================
# 17. routes/web.php — обновлённый с desktop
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

    // Notifications (для центра уведомлений)
    $r->post('/notifications/read-all',   'NotificationsController@markAllRead', ['auth', 'csrf']);
};
PHPEOF

# ============================================================
# 18. app/Controllers/NotificationsController.php (заглушка для read-all)
# ============================================================
cat > app/Controllers/NotificationsController.php <<'PHPEOF'
<?php
declare(strict_types=1);
namespace App\Controllers;

use App\Core\Request;
use App\Core\Response;
use App\Core\Session;
use App\Models\UserNotification;

final class NotificationsController
{
    public function index(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        \App\Core\View::render('notifications/index', [
            'title' => 'Notifications',
            'notifications' => UserNotification::listForUser($userId, 100),
        ], 'app');
    }

    public function markAllRead(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        UserNotification::markAllRead($userId);
        Response::redirect('/desktop');
    }
}
PHPEOF

# ============================================================
# 19. Добавить Icons.php в bootstrap
# ============================================================
if ! grep -q "'Icons'" public/index.php; then
    sed -i "s/foreach (\['Html', 'Csrf', 'Flash', 'Path', 'Validator', 'Str'\] as \$helper)/foreach (['Html', 'Csrf', 'Flash', 'Path', 'Validator', 'Str', 'Icons'] as \$helper)/" public/index.php
    echo "✅ Icons.php добавлен в bootstrap"
fi

# ============================================================
# 20. Права + проверка синтаксиса
# ============================================================
chmod -R 775 storage/ 2>/dev/null || true

echo ""
echo "🔍 Проверка PHP-синтаксиса..."
find app config public routes -name "*.php" -exec php -l {} \; | grep -v "No syntax errors" || echo "✅ Все PHP-файлы без ошибок"

echo ""
echo "✅ Этап 3 завершён!"
echo ""
echo "📋 Что делать:"
echo "  1. Перезапусти сервер (если ещё не): pkill -f 'php -S'; php -S 0.0.0.0:8081 -t public public/router.php"
echo "  2. Открой http://localhost:8081/desktop"
echo "  3. Кликай по иконкам — открываются окна"
echo "  4. Жми Start (слева внизу) — меню приложений"
echo "  5. Колокольчик → центр уведомлений"
echo ""