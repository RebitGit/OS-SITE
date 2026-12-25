#!/usr/bin/env bash
set -e

echo "🚀 NEXUS OS — Финальная часть (Settings + Monitor + Admin + Routes)"
echo ""

# ============================================================
# 1. app/Services/StorageService.php
# ============================================================
cat > app/Services/StorageService.php <<'PHPEOF'
<?php
declare(strict_types=1);
namespace App\Services;

use App\Core\Database;
use App\Models\UserFile;

final class StorageService
{
    public static function forUser(int $userId): array
    {
        $stats = UserFile::stats($userId);
        $limitMb = (int) ((require BASE_PATH . '/config/security.php')['storage']['limit_mb'] ?? 256);
        $limitBytes = $limitMb * 1024 * 1024;
        $used = $stats['size'];
        $free = max(0, $limitBytes - $used);
        return [
            'files' => $stats['files'],
            'folders' => $stats['folders'],
            'trash' => $stats['trash'],
            'used_bytes' => $used,
            'free_bytes' => $free,
            'limit_bytes' => $limitBytes,
            'percent_used' => $limitBytes > 0 ? round($used / $limitBytes * 100, 1) : 0,
        ];
    }

    public static function globalStats(): array
    {
        $u = (int) (Database::fetchOne('SELECT COUNT(*) AS c FROM users')['c'] ?? 0);
        $f = (int) (Database::fetchOne('SELECT COUNT(*) AS c FROM user_files WHERE kind = "file" AND is_trashed = 0')['c'] ?? 0);
        $folders = (int) (Database::fetchOne('SELECT COUNT(*) AS c FROM user_files WHERE kind = "folder" AND is_trashed = 0')['c'] ?? 0);
        $size = (int) (Database::fetchOne('SELECT COALESCE(SUM(size_bytes), 0) AS s FROM user_files WHERE is_trashed = 0')['s'] ?? 0);
        $notes = (int) (Database::fetchOne('SELECT COUNT(*) AS c FROM user_notes')['c'] ?? 0);
        $events = (int) (Database::fetchOne('SELECT COUNT(*) AS c FROM user_events')['c'] ?? 0);
        $images = (int) (Database::fetchOne('SELECT COUNT(*) AS c FROM gallery_images')['c'] ?? 0);
        $notifs = (int) (Database::fetchOne('SELECT COUNT(*) AS c FROM user_notifications')['c'] ?? 0);
        return compact('u','f','folders','size','notes','events','images','notifs') + [
            'users' => $u, 'files' => $f, 'total_size' => $size,
        ];
    }

    public static function recentActivity(int $limit = 10): array
    {
        return Database::fetchAll(
            'SELECT a.*, u.username FROM user_activity_logs a
             LEFT JOIN users u ON u.id = a.user_id
             ORDER BY a.created_at DESC LIMIT ' . (int) $limit
        );
    }
}
PHPEOF

# ============================================================
# 2. app/Controllers/MonitorController.php
# ============================================================
cat > app/Controllers/MonitorController.php <<'PHPEOF'
<?php
declare(strict_types=1);
namespace App\Controllers;

use App\Core\Request;
use App\Core\Session;
use App\Services\StorageService;
use App\Models\UserNote;
use App\Models\UserEvent;
use App\Models\UserNotification;
use App\Models\GalleryImage;

final class MonitorController
{
    public function index(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $storage = StorageService::forUser($userId);
        $global = StorageService::globalStats();
        $activity = StorageService::recentActivity(15);
        $myNotes = UserNote::count($userId);
        $myEvents = UserEvent::count($userId);
        $myImages = GalleryImage::count($userId);
        $unread = UserNotification::unreadCount($userId);

        $this->render('applications/monitor/index', [
            'title' => 'System Monitor',
            'storage' => $storage,
            'global' => $global,
            'activity' => $activity,
            'myNotes' => $myNotes,
            'myEvents' => $myEvents,
            'myImages' => $myImages,
            'unread' => $unread,
        ]);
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

cat > resources/views/applications/monitor/index.php <<'PHPEOF'
<style>
.mon-app { padding: 20px; }
.mon-grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(220px, 1fr)); gap: 12px; margin-bottom: 20px; }
.mon-card { padding: 18px; background: rgba(21,30,45,0.85); border: 1px solid rgba(108,140,255,0.15); border-radius: 12px; }
.mon-card__label { font-size: 11px; text-transform: uppercase; letter-spacing: 0.06em; color: var(--text-1); margin-bottom: 6px; }
.mon-card__value { font-size: 24px; font-weight: 700; color: var(--text-0); }
.mon-card__sub { font-size: 11px; color: var(--text-1); margin-top: 4px; }
.mon-bar { height: 6px; background: rgba(108,140,255,0.15); border-radius: 3px; overflow: hidden; margin-top: 10px; }
.mon-bar__fill { height: 100%; background: linear-gradient(90deg, var(--accent), var(--accent-2)); border-radius: 3px; }
.mon-section { margin-top: 24px; }
.mon-section__title { font-size: 13px; text-transform: uppercase; letter-spacing: 0.06em; color: var(--text-1); margin-bottom: 12px; }
.mon-table { width: 100%; border-collapse: collapse; font-size: 12px; }
.mon-table th, .mon-table td { padding: 8px 10px; text-align: left; border-bottom: 1px solid rgba(108,140,255,0.1); }
.mon-table th { color: var(--text-1); font-weight: 500; text-transform: uppercase; font-size: 10px; letter-spacing: 0.06em; }
.mon-demo-badge { display: inline-block; padding: 2px 8px; border-radius: 4px; background: rgba(255,184,107,0.15); color: #FFB86B; font-size: 10px; font-weight: 600; }
</style>

<div class="mon-app">
    <h2 style="margin:0 0 20px;">System Monitor</h2>

    <div class="mon-grid">
        <div class="mon-card">
            <div class="mon-card__label">Файлов</div>
            <div class="mon-card__value"><?= (int) $storage['files'] ?></div>
            <div class="mon-card__sub">Папок: <?= (int) $storage['folders'] ?></div>
        </div>
        <div class="mon-card">
            <div class="mon-card__label">Корзина</div>
            <div class="mon-card__value"><?= (int) $storage['trash'] ?></div>
            <div class="mon-card__sub">Файлов удалено</div>
        </div>
        <div class="mon-card">
            <div class="mon-card__label">Занято хранилища</div>
            <div class="mon-card__value"><?= number_format($storage['used_bytes'] / 1024, 1) ?> КБ</div>
            <div class="mon-card__sub">из <?= number_format($storage['limit_bytes'] / 1048576) ?> МБ</div>
            <div class="mon-bar"><div class="mon-bar__fill" style="width: <?= min(100, (float) $storage['percent_used']) ?>%"></div></div>
        </div>
        <div class="mon-card">
            <div class="mon-card__label">Заметок</div>
            <div class="mon-card__value"><?= (int) $myNotes ?></div>
            <div class="mon-card__sub">Ваших заметок</div>
        </div>
        <div class="mon-card">
            <div class="mon-card__label">Событий календаря</div>
            <div class="mon-card__value"><?= (int) $myEvents ?></div>
            <div class="mon-card__sub">Всего событий</div>
        </div>
        <div class="mon-card">
            <div class="mon-card__label">Изображений в галерее</div>
            <div class="mon-card__value"><?= (int) $myImages ?></div>
            <div class="mon-card__sub">Загружено вами</div>
        </div>
        <div class="mon-card">
            <div class="mon-card__label">Пользователей системы</div>
            <div class="mon-card__value"><?= (int) $global['users'] ?></div>
            <div class="mon-card__sub">Всего зарегистрировано</div>
        </div>
        <div class="mon-card">
            <div class="mon-card__label">Непрочитанных уведомлений</div>
            <div class="mon-card__value"><?= (int) $unread ?></div>
            <div class="mon-card__sub">У вас</div>
        </div>
    </div>

    <div class="mon-section">
        <div class="mon-section__title">Серверная информация <span class="mon-demo-badge">DEMO</span></div>
        <div class="mon-grid">
            <div class="mon-card">
                <div class="mon-card__label">PHP</div>
                <div class="mon-card__value" style="font-size:16px;"><?= e(PHP_VERSION) ?></div>
            </div>
            <div class="mon-card">
                <div class="mon-card__label">Server API</div>
                <div class="mon-card__value" style="font-size:16px;"><?= e(PHP_SAPI) ?></div>
            </div>
            <div class="mon-card">
                <div class="mon-card__label">Время работы</div>
                <div class="mon-card__value" style="font-size:16px;"><?= e(date('H:i', time())) ?></div>
                <div class="mon-card__sub">Серверное время UTC</div>
            </div>
            <div class="mon-card">
                <div class="mon-card__label">Memory Peak</div>
                <div class="mon-card__value" style="font-size:16px;"><?= number_format(memory_get_peak_usage() / 1048576, 2) ?> MB</div>
                <div class="mon-card__sub">PHP-процесс</div>
            </div>
        </div>
    </div>

    <div class="mon-section">
        <div class="mon-section__title">Последние действия (audit log)</div>
        <?php if (empty($activity)): ?>
            <div style="color:var(--text-1);font-size:13px;">Нет записей</div>
        <?php else: ?>
            <table class="mon-table">
                <tr><th>Время</th><th>Пользователь</th><th>Действие</th><th>Детали</th></tr>
                <?php foreach ($activity as $a): ?>
                    <tr>
                        <td><?= e(date('d.m H:i', strtotime($a['created_at']))) ?></td>
                        <td><?= e($a['username'] ?? '—') ?></td>
                        <td><?= e($a['action']) ?></td>
                        <td style="color:var(--text-1);"><?= e(mb_substr((string) $a['details'], 0, 60)) ?></td>
                    </tr>
                <?php endforeach; ?>
            </table>
        <?php endif; ?>
    </div>
</div>
PHPEOF

echo "  ✅ Monitor готов"

# ============================================================
# 3. app/Controllers/NotificationsController.php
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
        $notifications = UserNotification::listForUser($userId, 100);
        $this->render('notifications/index', [
            'title' => 'Notifications',
            'notifications' => $notifications,
        ]);
    }

    public function markRead(Request $request, string $id): void
    {
        $userId = (int) Session::get('user_id');
        UserNotification::markRead($userId, (int) $id);
        Response::redirect('/notifications');
    }

    public function markAllRead(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        UserNotification::markAllRead($userId);
        Response::redirect('/desktop');
    }

    public function delete(Request $request, string $id): void
    {
        $userId = (int) Session::get('user_id');
        UserNotification::delete($userId, (int) $id);
        Response::redirect('/notifications');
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

cat > resources/views/notifications/index.php <<'PHPEOF'
<div style="padding: 20px; max-width: 800px; margin: 0 auto;">
    <h2 style="margin: 0 0 16px;">Уведомления</h2>
    <?php if (empty($notifications)): ?>
        <div style="padding: 60px; text-align: center; color: var(--text-1);">
            <div style="font-size: 56px; margin-bottom: 16px;">🔔</div>
            <p>Уведомлений пока нет</p>
        </div>
    <?php else: ?>
        <div style="display: flex; flex-direction: column; gap: 8px;">
            <?php foreach ($notifications as $n): ?>
                <div style="padding: 14px 16px; background: rgba(15,22,35,0.7); border: 1px solid rgba(108,140,255,0.15); border-radius: 10px; border-left: 3px solid <?= $n['level'] === 'success' ? '#45D6A0' : ($n['level'] === 'error' ? '#FF647C' : ($n['level'] === 'warning' ? '#FFB86B' : '#6C8CFF')) ?>; <?= (int) $n['is_read'] ? 'opacity:0.6;' : '' ?>">
                    <div style="display: flex; justify-content: space-between; align-items: start; gap: 12px;">
                        <div style="flex: 1;">
                            <div style="font-weight: 600; margin-bottom: 4px;"><?= e($n['title']) ?></div>
                            <?php if ($n['body']): ?><div style="font-size: 13px; color: var(--text-1); margin-bottom: 6px;"><?= e($n['body']) ?></div><?php endif; ?>
                            <div style="font-size: 11px; color: var(--text-1);"><?= e($n['created_at']) ?> · <?= e($n['type']) ?></div>
                        </div>
                        <div style="display: flex; gap: 6px;">
                            <?php if (!(int) $n['is_read']): ?>
                                <form method="POST" action="/notifications/<?= (int) $n['id'] ?>/read" style="margin:0;">
                                    <?= csrf_field() ?>
                                    <button type="submit" class="btn btn--ghost" style="padding: 4px 10px; font-size: 11px;">Прочитано</button>
                                </form>
                            <?php endif; ?>
                            <form method="POST" action="/notifications/<?= (int) $n['id'] ?>/delete" style="margin:0;">
                                <?= csrf_field() ?>
                                <button type="submit" class="btn btn--ghost" style="padding: 4px 10px; font-size: 11px; color: #FF647C;">✕</button>
                            </form>
                        </div>
                    </div>
                </div>
            <?php endforeach; ?>
        </div>
    <?php endif; ?>
</div>
PHPEOF

echo "  ✅ Notifications готов"

# ============================================================
# 4. app/Controllers/SettingsController.php
# ============================================================
cat > app/Controllers/SettingsController.php <<'PHPEOF'
<?php
declare(strict_types=1);
namespace App\Controllers;

use App\Core\Request;
use App\Core\Response;
use App\Core\Session;
use App\Exceptions\ValidationException;
use App\Models\User;
use App\Models\UserSetting;
use App\Models\UserSession;
use App\Services\AuthService;
use App\Services\StorageService;

final class SettingsController
{
    public function index(Request $request): void
    {
        $this->render('settings/index', ['title' => 'Settings']);
    }

    public function appearance(Request $request): void
    {
        $this->render('settings/appearance', ['title' => 'Appearance']);
    }

    public function saveAppearance(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $data = [
            'theme' => $this->inArray($request->post('theme'), ['dark','midnight','aurora','light'], 'dark'),
            'accent_color' => $this->color($request->post('accent_color'), '#6C8CFF'),
            'secondary_accent' => $this->color($request->post('secondary_accent'), '#9B7CFF'),
            'wallpaper' => $this->inArray($request->post('wallpaper'), ['aurora','nebula','mesh','solid'], 'aurora'),
            'ui_opacity' => min(100, max(60, (int) $request->post('ui_opacity', 92))),
            'ui_scale' => $this->inArray($request->post('ui_scale'), ['compact','normal','comfortable'], 'normal'),
            'taskbar_position' => $this->inArray($request->post('taskbar_position'), ['bottom','top'], 'bottom'),
        ];
        UserSetting::update($userId, $data);
        \Flash::success('Настройки внешнего вида сохранены');
        Response::redirect('/settings/appearance');
    }

    public function personalization(Request $request): void
    {
        $this->render('settings/personalization', ['title' => 'Personalization']);
    }

    public function savePersonalization(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        User::updateProfile($userId, [
            'display_name' => (string) $request->post('display_name', ''),
            'bio' => (string) $request->post('bio', ''),
        ]);
        Session::set('user_display', trim((string) $request->post('display_name', '')) ?: Session::get('user_name'));
        \Flash::success('Профиль сохранён');
        Response::redirect('/settings/personalization');
    }

    public function system(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $this->render('settings/system', [
            'title' => 'System Info',
            'user' => User::find($userId),
            'storage' => StorageService::forUser($userId),
        ]);
    }

    public function notifications(Request $request): void
    {
        $this->render('settings/notifications', ['title' => 'Notifications']);
    }

    public function saveNotifications(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $data = [
            'notif_toast_enabled' => $request->post('notif_toast_enabled') ? 1 : 0,
            'notif_sound_enabled' => $request->post('notif_sound_enabled') ? 1 : 0,
            'notif_history_limit' => min(200, max(10, (int) $request->post('notif_history_limit', 50))),
            'show_clock_seconds' => $request->post('show_clock_seconds') ? 1 : 0,
            'auto_lock_minutes' => max(0, (int) $request->post('auto_lock_minutes', 0)),
        ];
        UserSetting::update($userId, $data);
        \Flash::success('Настройки уведомлений сохранены');
        Response::redirect('/settings/notifications');
    }

    public function security(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $sessions = UserSession::listForUser($userId);
        $logins = \App\Core\Database::fetchAll(
            'SELECT * FROM user_login_history WHERE user_id = ? ORDER BY created_at DESC LIMIT 20',
            [$userId]
        );
        $this->render('settings/security', [
            'title' => 'Security',
            'sessions' => $sessions,
            'logins' => $logins,
            'currentSessionId' => session_id(),
        ]);
    }

    public function changePassword(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        try {
            AuthService::changePassword(
                $userId,
                (string) $request->post('current_password', ''),
                (string) $request->post('password', ''),
                (string) $request->post('password_confirm', '')
            );
            \Flash::success('Пароль изменён');
        } catch (ValidationException $e) {
            foreach ($e->getErrors() as $err) \Flash::error($err);
        }
        Response::redirect('/settings/security');
    }

    public function revokeSession(Request $request, string $id): void
    {
        $userId = (int) Session::get('user_id');
        $session = \App\Core\Database::fetchOne('SELECT * FROM user_sessions WHERE id = ? AND user_id = ?', [(int) $id, $userId]);
        if ($session) {
            UserSession::revoke($userId, (int) $id);
            if ($session['session_id'] === session_id()) {
                \Flash::success('Текущая сессия отозвана. Войдите заново.');
                Response::redirect('/login');
            }
            \Flash::success('Сессия отозвана');
        }
        Response::redirect('/settings/security');
    }

    private function inArray(mixed $v, array $allowed, string $default): string
    {
        return in_array($v, $allowed, true) ? (string) $v : $default;
    }

    private function color(mixed $v, string $default): string
    {
        return is_string($v) && preg_match('/^#[0-9A-Fa-f]{6}$/', $v) ? strtoupper($v) : $default;
    }

    private function render(string $template, array $data): void
    {
        $userId = (int) Session::get('user_id');
        $data['user'] = \App\Models\User::find($userId);
        $data['state'] = \App\Models\UserDesktopState::get($userId);
        $data['settings'] = UserSetting::getByUser($userId);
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

# ============================================================
# 5. Views Settings (6 файлов)
# ============================================================

cat > resources/views/settings/index.php <<'PHPEOF'
<div style="padding: 20px; max-width: 860px; margin: 0 auto;">
    <h2 style="margin: 0 0 20px;">Системные настройки</h2>
    <div style="display:grid;grid-template-columns:repeat(auto-fill,minmax(220px,1fr));gap:12px;">
        <?php foreach ([
            ['/settings/appearance', '🎨', 'Appearance', 'Темы, обои, цвета'],
            ['/settings/personalization', '👤', 'Personalization', 'Имя, био, аватар'],
            ['/settings/system', '💻', 'System Info', 'Версия, хранилище'],
            ['/settings/notifications', '🔔', 'Notifications', 'Настройки уведомлений'],
            ['/settings/security', '🔐', 'Security', 'Пароль, сессии, история'],
        ] as [$url, $icon, $title, $desc]): ?>
            <a href="<?= $url ?>" style="padding:20px;background:rgba(21,30,45,0.85);border:1px solid rgba(108,140,255,0.15);border-radius:12px;text-decoration:none;color:var(--text-0);display:block;transition:all .15s;" onmouseover="this.style.borderColor='#6C8CFF'" onmouseout="this.style.borderColor='rgba(108,140,255,0.15)'">
                <div style="font-size:32px;margin-bottom:8px;"><?= $icon ?></div>
                <div style="font-weight:700;margin-bottom:4px;"><?= $title ?></div>
                <div style="font-size:12px;color:var(--text-1);"><?= $desc ?></div>
            </a>
        <?php endforeach; ?>
    </div>
</div>
PHPEOF

cat > resources/views/settings/appearance.php <<'PHPEOF'
<div style="padding: 20px; max-width: 700px; margin: 0 auto;">
    <h2 style="margin: 0 0 20px;">Appearance</h2>
    <form method="POST" action="/settings/appearance">
        <?= csrf_field() ?>
        <div class="field">
            <label>Тема</label>
            <select name="theme" style="padding:10px;border-radius:8px;background:rgba(255,255,255,0.03);border:1px solid rgba(108,140,255,0.2);color:var(--text-0);">
                <?php foreach (['dark'=>'Dark','midnight'=>'Midnight','aurora'=>'Aurora','light'=>'Light'] as $k=>$v): ?>
                    <option value="<?= $k ?>" <?= ($settings['theme'] ?? 'dark') === $k ? 'selected' : '' ?>><?= $v ?></option>
                <?php endforeach; ?>
            </select>
        </div>
        <div class="field">
            <label>Акцентный цвет (HEX)</label>
            <input type="text" name="accent_color" value="<?= e($settings['accent_color'] ?? '#6C8CFF') ?>" pattern="^#[0-9A-Fa-f]{6}$" placeholder="#6C8CFF">
        </div>
        <div class="field">
            <label>Дополнительный акцент (HEX)</label>
            <input type="text" name="secondary_accent" value="<?= e($settings['secondary_accent'] ?? '#9B7CFF') ?>" pattern="^#[0-9A-Fa-f]{6}$">
        </div>
        <div class="field">
            <label>Обои</label>
            <select name="wallpaper" style="padding:10px;border-radius:8px;background:rgba(255,255,255,0.03);border:1px solid rgba(108,140,255,0.2);color:var(--text-0);">
                <?php foreach (['aurora'=>'Aurora','nebula'=>'Nebula','mesh'=>'Mesh','solid'=>'Solid'] as $k=>$v): ?>
                    <option value="<?= $k ?>" <?= ($settings['wallpaper'] ?? 'aurora') === $k ? 'selected' : '' ?>><?= $v ?></option>
                <?php endforeach; ?>
            </select>
        </div>
        <div class="field">
            <label>Прозрачность интерфейса: <?= (int) ($settings['ui_opacity'] ?? 92) ?>%</label>
            <input type="range" name="ui_opacity" min="60" max="100" value="<?= (int) ($settings['ui_opacity'] ?? 92) ?>" style="width:100%;">
        </div>
        <div class="field">
            <label>Размер элементов</label>
            <select name="ui_scale" style="padding:10px;border-radius:8px;background:rgba(255,255,255,0.03);border:1px solid rgba(108,140,255,0.2);color:var(--text-0);">
                <?php foreach (['compact'=>'Компактный','normal'=>'Обычный','comfortable'=>'Комфортный'] as $k=>$v): ?>
                    <option value="<?= $k ?>" <?= ($settings['ui_scale'] ?? 'normal') === $k ? 'selected' : '' ?>><?= $v ?></option>
                <?php endforeach; ?>
            </select>
        </div>
        <div class="field">
            <label>Панель задач</label>
            <select name="taskbar_position" style="padding:10px;border-radius:8px;background:rgba(255,255,255,0.03);border:1px solid rgba(108,140,255,0.2);color:var(--text-0);">
                <option value="bottom" <?= ($settings['taskbar_position'] ?? 'bottom') === 'bottom' ? 'selected' : '' ?>>Снизу</option>
                <option value="top" <?= ($settings['taskbar_position'] ?? '') === 'top' ? 'selected' : '' ?>>Сверху</option>
            </select>
        </div>
        <button type="submit" class="btn btn--primary">Сохранить</button>
        <a href="/settings" class="btn btn--ghost">← Назад</a>
    </form>
</div>
PHPEOF

cat > resources/views/settings/personalization.php <<'PHPEOF'
<div style="padding: 20px; max-width: 700px; margin: 0 auto;">
    <h2 style="margin: 0 0 20px;">Personalization</h2>
    <form method="POST" action="/settings/personalization">
        <?= csrf_field() ?>
        <div class="field">
            <label>Отображаемое имя</label>
            <input type="text" name="display_name" value="<?= e($user['display_name'] ?? '') ?>" maxlength="64">
        </div>
        <div class="field">
            <label>О себе</label>
            <textarea name="bio" rows="4" maxlength="500"><?= e($user['bio'] ?? '') ?></textarea>
        </div>
        <button type="submit" class="btn btn--primary">Сохранить</button>
        <a href="/settings" class="btn btn--ghost">← Назад</a>
    </form>
</div>
PHPEOF

cat > resources/views/settings/system.php <<'PHPEOF'
<div style="padding: 20px; max-width: 700px; margin: 0 auto;">
    <h2 style="margin: 0 0 20px;">System Info</h2>
    <div style="padding: 20px; background: rgba(21,30,45,0.85); border: 1px solid rgba(108,140,255,0.15); border-radius: 12px;">
        <table style="width:100%;border-collapse:collapse;font-size:13px;">
            <tr><td style="padding:8px 0;color:var(--text-1);">NEXUS OS версия</td><td style="padding:8px 0;font-weight:600;">1.0.0</td></tr>
            <tr><td style="padding:8px 0;color:var(--text-1);">Пользователь</td><td style="padding:8px 0;"><?= e($user['username']) ?></td></tr>
            <tr><td style="padding:8px 0;color:var(--text-1);">Email</td><td style="padding:8px 0;"><?= e($user['email']) ?></td></tr>
            <tr><td style="padding:8px 0;color:var(--text-1);">Роль</td><td style="padding:8px 0;"><?= e($user['role']) ?></td></tr>
            <tr><td style="padding:8px 0;color:var(--text-1);">Дата регистрации</td><td style="padding:8px 0;"><?= e($user['created_at']) ?></td></tr>
            <tr><td style="padding:8px 0;color:var(--text-1);">Последний вход</td><td style="padding:8px 0;"><?= e($user['last_login_at'] ?? '—') ?></td></tr>
            <tr><td style="padding:8px 0;color:var(--text-1);">Файлов</td><td style="padding:8px 0;"><?= (int) $storage['files'] ?></td></tr>
            <tr><td style="padding:8px 0;color:var(--text-1);">Папок</td><td style="padding:8px 0;"><?= (int) $storage['folders'] ?></td></tr>
            <tr><td style="padding:8px 0;color:var(--text-1);">Занято</td><td style="padding:8px 0;"><?= number_format($storage['used_bytes'] / 1024, 1) ?> КБ / <?= number_format($storage['limit_bytes'] / 1048576) ?> МБ</td></tr>
        </table>
    </div>
    <a href="/settings" class="btn btn--ghost" style="margin-top:16px;display:inline-block;">← Назад</a>
</div>
PHPEOF

cat > resources/views/settings/notifications.php <<'PHPEOF'
<div style="padding: 20px; max-width: 700px; margin: 0 auto;">
    <h2 style="margin: 0 0 20px;">Notifications</h2>
    <form method="POST" action="/settings/notifications">
        <?= csrf_field() ?>
        <label style="display:flex;gap:8px;align-items:center;margin-bottom:12px;">
            <input type="checkbox" name="notif_toast_enabled" value="1" <?= !empty($settings['notif_toast_enabled']) ? 'checked' : '' ?>>
            Показывать toast-уведомления
        </label>
        <label style="display:flex;gap:8px;align-items:center;margin-bottom:12px;">
            <input type="checkbox" name="notif_sound_enabled" value="1" <?= !empty($settings['notif_sound_enabled']) ? 'checked' : '' ?>>
            Звуковые уведомления
        </label>
        <label style="display:flex;gap:8px;align-items:center;margin-bottom:12px;">
            <input type="checkbox" name="show_clock_seconds" value="1" <?= !empty($settings['show_clock_seconds']) ? 'checked' : '' ?>>
            Показывать секунды в часах
        </label>
        <div class="field">
            <label>Лимит истории уведомлений</label>
            <input type="number" name="notif_history_limit" min="10" max="200" value="<?= (int) ($settings['notif_history_limit'] ?? 50) ?>">
        </div>
        <div class="field">
            <label>Автоблокировка (минут, 0 = выкл)</label>
            <input type="number" name="auto_lock_minutes" min="0" max="240" value="<?= (int) ($settings['auto_lock_minutes'] ?? 0) ?>">
        </div>
        <button type="submit" class="btn btn--primary">Сохранить</button>
        <a href="/settings" class="btn btn--ghost">← Назад</a>
    </form>
</div>
PHPEOF

cat > resources/views/settings/security.php <<'PHPEOF'
<div style="padding: 20px; max-width: 800px; margin: 0 auto;">
    <h2 style="margin: 0 0 20px;">Security</h2>

    <h3 style="margin: 20px 0 12px; font-size: 14px; color: var(--text-1); text-transform: uppercase;">Смена пароля</h3>
    <form method="POST" action="/settings/security/password" style="padding: 16px; background: rgba(21,30,45,0.85); border: 1px solid rgba(108,140,255,0.15); border-radius: 12px; margin-bottom: 20px;">
        <?= csrf_field() ?>
        <div class="field">
            <label>Текущий пароль</label>
            <input type="password" name="current_password" required>
        </div>
        <div class="field">
            <label>Новый пароль</label>
            <input type="password" name="password" required minlength="8">
        </div>
        <div class="field">
            <label>Повторите новый пароль</label>
            <input type="password" name="password_confirm" required minlength="8">
        </div>
        <button type="submit" class="btn btn--primary">Сменить пароль</button>
    </form>

    <h3 style="margin: 20px 0 12px; font-size: 14px; color: var(--text-1); text-transform: uppercase;">Активные сессии</h3>
    <div style="padding: 16px; background: rgba(21,30,45,0.85); border: 1px solid rgba(108,140,255,0.15); border-radius: 12px; margin-bottom: 20px;">
        <?php if (empty($sessions)): ?>
            <div style="color: var(--text-1); font-size: 13px;">Нет активных сессий</div>
        <?php else: ?>
            <?php foreach ($sessions as $s): ?>
                <div style="display:flex;justify-content:space-between;align-items:center;padding:10px 0;border-bottom:1px solid rgba(108,140,255,0.08);">
                    <div>
                        <div style="font-size:13px;font-weight:600;"><?= e($s['ip_address']) ?> <?= $s['session_id'] === ($currentSessionId ?? '') ? '<span style="color:#45D6A0;">(текущая)</span>' : '' ?></div>
                        <div style="font-size:11px;color:var(--text-1);"><?= e($s['user_agent']) ?></div>
                        <div style="font-size:11px;color:var(--text-1);">Последняя активность: <?= e($s['last_activity']) ?></div>
                    </div>
                    <form method="POST" action="/settings/security/sessions/<?= (int) $s['id'] ?>/revoke" style="margin:0;">
                        <?= csrf_field() ?>
                        <button type="submit" class="btn btn--ghost" style="padding:6px 12px;font-size:12px;color:#FF647C;">Отозвать</button>
                    </form>
                </div>
            <?php endforeach; ?>
        <?php endif; ?>
    </div>

    <h3 style="margin: 20px 0 12px; font-size: 14px; color: var(--text-1); text-transform: uppercase;">История входов</h3>
    <div style="padding: 16px; background: rgba(21,30,45,0.85); border: 1px solid rgba(108,140,255,0.15); border-radius: 12px;">
        <?php if (empty($logins)): ?>
            <div style="color: var(--text-1); font-size: 13px;">Нет записей</div>
        <?php else: ?>
            <?php foreach ($logins as $l): ?>
                <div style="display:flex;justify-content:space-between;padding:8px 0;border-bottom:1px solid rgba(108,140,255,0.08);font-size:12px;">
                    <span><?= e($l['created_at']) ?></span>
                    <span style="color: <?= (int) $l['success'] ? '#45D6A0' : '#FF647C' ?>;"><?= (int) $l['success'] ? '✓ Успешно' : '✕ Ошибка' ?></span>
                    <span style="color: var(--text-1);"><?= e($l['ip_address']) ?></span>
                </div>
            <?php endforeach; ?>
        <?php endif; ?>
    </div>

    <a href="/settings" class="btn btn--ghost" style="margin-top:16px;display:inline-block;">← Назад</a>
</div>
PHPEOF

echo "  ✅ Settings + Views готовы"

# ============================================================
# 6. layouts/admin.php
# ============================================================
cat > resources/views/layouts/admin.php <<'PHPEOF'
<!DOCTYPE html>
<html lang="ru">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title><?= e($title ?? 'Admin') ?> — NEXUS OS</title>
    <link rel="stylesheet" href="/assets/css/base.css">
    <link rel="stylesheet" href="/assets/css/themes/dark.css">
    <link rel="stylesheet" href="/assets/css/admin.css">
</head>
<body class="admin-body">
    <aside class="admin-sidebar">
        <div class="admin-brand">
            <span class="admin-brand__logo">🛡</span>
            <span class="admin-brand__name">NEXUS Admin</span>
        </div>
        <nav class="admin-nav">
            <a href="/admin" class="admin-nav__link <?= ($admin_active ?? '') === 'dashboard' ? 'is-active' : '' ?>">📊 Dashboard</a>
            <a href="/admin/users" class="admin-nav__link <?= ($admin_active ?? '') === 'users' ? 'is-active' : '' ?>">👥 Users</a>
            <a href="/admin/system" class="admin-nav__link <?= ($admin_active ?? '') === 'system' ? 'is-active' : '' ?>">💻 System</a>
            <a href="/admin/logs/logins" class="admin-nav__link <?= ($admin_active ?? '') === 'logs' ? 'is-active' : '' ?>">📋 Logs</a>
        </nav>
        <div class="admin-sidebar__footer">
            <a href="/desktop" class="admin-nav__link">← На рабочий стол</a>
            <form method="POST" action="/logout" style="margin:8px 0 0;">
                <?= csrf_field() ?>
                <button type="submit" class="admin-nav__link" style="background:transparent;border:none;width:100%;text-align:left;cursor:pointer;">🚪 Выйти</button>
            </form>
        </div>
    </aside>

    <main class="admin-main">
        <?php include BASE_PATH . '/resources/views/partials/flash.php'; ?>
        <?= $content ?>
    </main>
</body>
</html>
PHPEOF

# ============================================================
# 7. public/assets/css/admin.css
# ============================================================
cat > public/assets/css/admin.css <<'CSSEOF'
.admin-body { display: grid; grid-template-columns: 240px 1fr; min-height: 100vh; background: var(--bg-0); }
.admin-sidebar { background: var(--bg-1); border-right: 1px solid rgba(108,140,255,0.15); padding: 20px 12px; display: flex; flex-direction: column; position: sticky; top: 0; height: 100vh; overflow-y: auto; }
.admin-brand { display: flex; align-items: center; gap: 8px; padding: 12px; margin-bottom: 20px; font-size: 15px; font-weight: 800; letter-spacing: 0.04em; }
.admin-brand__logo { font-size: 20px; }
.admin-nav { display: flex; flex-direction: column; gap: 4px; }
.admin-nav__link { display: flex; align-items: center; gap: 8px; padding: 10px 12px; border-radius: 8px; color: var(--text-1); text-decoration: none; font-size: 13px; font-weight: 500; transition: all .15s; }
.admin-nav__link:hover { background: rgba(108,140,255,0.1); color: var(--text-0); }
.admin-nav__link.is-active { background: linear-gradient(135deg, rgba(108,140,255,0.25), rgba(155,124,255,0.25)); color: var(--text-0); border: 1px solid rgba(108,140,255,0.3); }
.admin-sidebar__footer { margin-top: auto; padding-top: 20px; border-top: 1px solid rgba(108,140,255,0.1); }
.admin-main { padding: 24px; min-width: 0; overflow-x: hidden; }
.admin-main h1, .admin-main h2 { margin: 0 0 20px; }
.admin-stat-grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(180px, 1fr)); gap: 12px; margin-bottom: 24px; }
.admin-stat { padding: 18px; background: rgba(21,30,45,0.85); border: 1px solid rgba(108,140,255,0.15); border-radius: 12px; }
.admin-stat__label { font-size: 11px; text-transform: uppercase; letter-spacing: 0.06em; color: var(--text-1); margin-bottom: 6px; }
.admin-stat__value { font-size: 26px; font-weight: 700; color: var(--text-0); }
.admin-table { width: 100%; border-collapse: collapse; background: rgba(21,30,45,0.85); border: 1px solid rgba(108,140,255,0.15); border-radius: 12px; overflow: hidden; font-size: 13px; }
.admin-table th { padding: 12px 14px; text-align: left; background: rgba(15,22,35,0.7); font-size: 11px; text-transform: uppercase; letter-spacing: 0.06em; color: var(--text-1); font-weight: 500; }
.admin-table td { padding: 12px 14px; border-top: 1px solid rgba(108,140,255,0.08); }
.admin-table tr:hover td { background: rgba(108,140,255,0.05); }
.admin-badge { display: inline-block; padding: 2px 8px; border-radius: 4px; font-size: 10px; font-weight: 600; text-transform: uppercase; }
.admin-badge--admin { background: rgba(155,124,255,0.2); color: #9B7CFF; }
.admin-badge--user { background: rgba(108,140,255,0.2); color: #6C8CFF; }
.admin-badge--active { background: rgba(69,214,160,0.2); color: #45D6A0; }
.admin-badge--blocked { background: rgba(255,100,124,0.2); color: #FF647C; }
.admin-btn { padding: 6px 12px; border-radius: 6px; font-size: 12px; font-weight: 600; cursor: pointer; border: none; background: rgba(108,140,255,0.15); color: var(--text-0); text-decoration: none; display: inline-block; }
.admin-btn:hover { background: rgba(108,140,255,0.25); }
.admin-btn--danger { background: rgba(255,100,124,0.15); color: #FF647C; }
.admin-btn--danger:hover { background: rgba(255,100,124,0.25); }
CSSEOF

echo "  ✅ Admin layout + CSS готовы"

# ============================================================
# 8. Admin Controllers
# ============================================================

cat > app/Controllers/Admin/DashboardController.php <<'PHPEOF'
<?php
declare(strict_types=1);
namespace App\Controllers\Admin;

use App\Core\Request;
use App\Core\Session;
use App\Services\StorageService;

final class DashboardController
{
    public function index(Request $request): void
    {
        $stats = StorageService::globalStats();
        $activity = StorageService::recentActivity(10);
        $this->render('admin/dashboard', [
            'title' => 'Admin — Dashboard',
            'admin_active' => 'dashboard',
            'stats' => $stats,
            'activity' => $activity,
        ]);
    }

    private function render(string $template, array $data): void
    {
        $data['user'] = \App\Models\User::find((int) Session::get('user_id'));
        extract($data, EXTR_SKIP);
        ob_start();
        require BASE_PATH . '/resources/views/' . $template . '.php';
        $content = ob_get_clean();
        $data['content'] = $content;
        extract($data, EXTR_SKIP);
        require BASE_PATH . '/resources/views/layouts/admin.php';
    }
}
PHPEOF

cat > app/Controllers/Admin/UsersController.php <<'PHPEOF'
<?php
declare(strict_types=1);
namespace App\Controllers\Admin;

use App\Core\Request;
use App\Core\Response;
use App\Core\Session;
use App\Models\User;

final class UsersController
{
    public function index(Request $request): void
    {
        $this->render('admin/users', [
            'title' => 'Admin — Users',
            'admin_active' => 'users',
            'users' => User::all(),
        ]);
    }

    public function show(Request $request, string $id): void
    {
        $target = User::find((int) $id);
        if (!$target) { \Flash::error('Пользователь не найден'); Response::redirect('/admin/users'); }
        $this->render('admin/user-view', [
            'title' => 'Admin — User ' . $target['username'],
            'admin_active' => 'users',
            'target' => $target,
        ]);
    }

    public function block(Request $request, string $id): void
    {
        $adminId = (int) Session::get('user_id');
        if ((int) $id === $adminId) { \Flash::error('Нельзя заблокировать себя'); Response::redirect('/admin/users'); }
        User::block((int) $id);
        \Flash::success('Пользователь заблокирован');
        Response::redirect('/admin/users');
    }

    public function unblock(Request $request, string $id): void
    {
        User::unblock((int) $id);
        \Flash::success('Пользователь разблокирован');
        Response::redirect('/admin/users');
    }

    public function changeRole(Request $request, string $id): void
    {
        $role = (string) $request->post('role', 'user');
        if (!in_array($role, ['user','admin'], true)) $role = 'user';
        User::changeRole((int) $id, $role);
        \Flash::success('Роль изменена: ' . $role);
        Response::redirect('/admin/users');
    }

    private function render(string $template, array $data): void
    {
        $data['user'] = User::find((int) Session::get('user_id'));
        extract($data, EXTR_SKIP);
        ob_start();
        require BASE_PATH . '/resources/views/' . $template . '.php';
        $content = ob_get_clean();
        $data['content'] = $content;
        extract($data, EXTR_SKIP);
        require BASE_PATH . '/resources/views/layouts/admin.php';
    }
}
PHPEOF

cat > app/Controllers/Admin/SystemController.php <<'PHPEOF'
<?php
declare(strict_types=1);
namespace App\Controllers\Admin;

use App\Core\Request;
use App\Core\Session;
use App\Services\StorageService;

final class SystemController
{
    public function index(Request $request): void
    {
        $cfg = require BASE_PATH . '/config/app.php';
        $stats = StorageService::globalStats();
        $this->render('admin/system', [
            'title' => 'Admin — System',
            'admin_active' => 'system',
            'version' => $cfg['version'] ?? '1.0.0',
            'stats' => $stats,
            'php_version' => PHP_VERSION,
            'sapi' => PHP_SAPI,
            'db_version' => (string) (\App\Core\Database::fetchOne('SELECT VERSION() AS v')['v'] ?? '—'),
            'env' => $cfg['env'] ?? 'production',
            'debug' => !empty($cfg['debug']),
        ]);
    }

    private function render(string $template, array $data): void
    {
        $data['user'] = \App\Models\User::find((int) Session::get('user_id'));
        extract($data, EXTR_SKIP);
        ob_start();
        require BASE_PATH . '/resources/views/' . $template . '.php';
        $content = ob_get_clean();
        $data['content'] = $content;
        extract($data, EXTR_SKIP);
        require BASE_PATH . '/resources/views/layouts/admin.php';
    }
}
PHPEOF

cat > app/Controllers/Admin/LogsController.php <<'PHPEOF'
<?php
declare(strict_types=1);
namespace App\Controllers\Admin;

use App\Core\Request;
use App\Core\Session;

final class LogsController
{
    public function logins(Request $request): void
    {
        $logins = \App\Core\Database::fetchAll(
            'SELECT * FROM user_login_history ORDER BY created_at DESC LIMIT 200'
        );
        $this->render('admin/logs', [
            'title' => 'Admin — Login History',
            'admin_active' => 'logs',
            'tab' => 'logins',
            'logins' => $logins,
            'activities' => [],
        ]);
    }

    public function activity(Request $request): void
    {
        $activities = \App\Core\Database::fetchAll(
            'SELECT * FROM user_activity_logs ORDER BY created_at DESC LIMIT 200'
        );
        $this->render('admin/logs', [
            'title' => 'Admin — Activity Log',
            'admin_active' => 'logs',
            'tab' => 'activity',
            'logins' => [],
            'activities' => $activities,
        ]);
    }

    public function adminOps(Request $request): void
    {
        $activities = \App\Core\Database::fetchAll(
            'SELECT * FROM user_activity_logs WHERE action LIKE "admin_%" ORDER BY created_at DESC LIMIT 200'
        );
        $this->render('admin/logs', [
            'title' => 'Admin — Admin Operations',
            'admin_active' => 'logs',
            'tab' => 'admin',
            'logins' => [],
            'activities' => $activities,
        ]);
    }

    private function render(string $template, array $data): void
    {
        $data['user'] = \App\Models\User::find((int) Session::get('user_id'));
        extract($data, EXTR_SKIP);
        ob_start();
        require BASE_PATH . '/resources/views/' . $template . '.php';
        $content = ob_get_clean();
        $data['content'] = $content;
        extract($data, EXTR_SKIP);
        require BASE_PATH . '/resources/views/layouts/admin.php';
    }
}
PHPEOF

# ============================================================
# 9. Admin Views
# ============================================================

cat > resources/views/admin/dashboard.php <<'PHPEOF'
<h1>📊 Dashboard</h1>
<div class="admin-stat-grid">
    <div class="admin-stat">
        <div class="admin-stat__label">Пользователей</div>
        <div class="admin-stat__value"><?= (int) $stats['users'] ?></div>
    </div>
    <div class="admin-stat">
        <div class="admin-stat__label">Файлов</div>
        <div class="admin-stat__value"><?= (int) $stats['files'] ?></div>
    </div>
    <div class="admin-stat">
        <div class="admin-stat__label">Папок</div>
        <div class="admin-stat__value"><?= (int) $stats['folders'] ?></div>
    </div>
    <div class="admin-stat">
        <div class="admin-stat__label">Занято</div>
        <div class="admin-stat__value" style="font-size:18px;"><?= number_format($stats['total_size'] / 1024, 1) ?> КБ</div>
    </div>
    <div class="admin-stat">
        <div class="admin-stat__label">Заметок</div>
        <div class="admin-stat__value"><?= (int) $stats['notes'] ?></div>
    </div>
    <div class="admin-stat">
        <div class="admin-stat__label">Событий</div>
        <div class="admin-stat__value"><?= (int) $stats['events'] ?></div>
    </div>
    <div class="admin-stat">
        <div class="admin-stat__label">Изображений</div>
        <div class="admin-stat__value"><?= (int) $stats['images'] ?></div>
    </div>
    <div class="admin-stat">
        <div class="admin-stat__label">Уведомлений</div>
        <div class="admin-stat__value"><?= (int) $stats['notifs'] ?></div>
    </div>
</div>

<h2 style="font-size:16px;">Последние действия</h2>
<table class="admin-table">
    <tr><th>Время</th><th>Пользователь</th><th>Действие</th><th>Детали</th></tr>
    <?php foreach ($activity as $a): ?>
        <tr>
            <td><?= e(date('d.m H:i', strtotime($a['created_at']))) ?></td>
            <td><?= e($a['username'] ?? '—') ?></td>
            <td><?= e($a['action']) ?></td>
            <td style="color:var(--text-1);"><?= e(mb_substr((string) $a['details'], 0, 60)) ?></td>
        </tr>
    <?php endforeach; ?>
</table>
PHPEOF

cat > resources/views/admin/users.php <<'PHPEOF'
<h1>👥 Users</h1>
<table class="admin-table">
    <tr>
        <th>ID</th><th>Username</th><th>Email</th><th>Role</th><th>Status</th><th>Registered</th><th>Actions</th>
    </tr>
    <?php foreach ($users as $u): ?>
        <tr>
            <td><?= (int) $u['id'] ?></td>
            <td><?= e($u['username']) ?></td>
            <td><?= e($u['email']) ?></td>
            <td><span class="admin-badge admin-badge--<?= e($u['role']) ?>"><?= e($u['role']) ?></span></td>
            <td><span class="admin-badge admin-badge--<?= e($u['status']) ?>"><?= e($u['status']) ?></span></td>
            <td><?= e(date('d.m.Y', strtotime($u['created_at']))) ?></td>
            <td>
                <a href="/admin/users/<?= (int) $u['id'] ?>" class="admin-btn">Просмотр</a>
                <?php if ($u['status'] === 'active'): ?>
                    <form method="POST" action="/admin/users/<?= (int) $u['id'] ?>/block" style="display:inline;margin:0;">
                        <?= csrf_field() ?>
                        <button type="submit" class="admin-btn admin-btn--danger">Блок</button>
                    </form>
                <?php else: ?>
                    <form method="POST" action="/admin/users/<?= (int) $u['id'] ?>/unblock" style="display:inline;margin:0;">
                        <?= csrf_field() ?>
                        <button type="submit" class="admin-btn">Разблокировать</button>
                    </form>
                <?php endif; ?>
                <form method="POST" action="/admin/users/<?= (int) $u['id'] ?>/role" style="display:inline;margin:0;">
                    <?= csrf_field() ?>
                    <select name="role" style="padding:4px 8px;border-radius:4px;background:rgba(255,255,255,0.05);border:1px solid rgba(108,140,255,0.2);color:var(--text-0);font-size:11px;">
                        <option value="user" <?= $u['role'] === 'user' ? 'selected' : '' ?>>user</option>
                        <option value="admin" <?= $u['role'] === 'admin' ? 'selected' : '' ?>>admin</option>
                    </select>
                    <button type="submit" class="admin-btn">OK</button>
                </form>
            </td>
        </tr>
    <?php endforeach; ?>
</table>
PHPEOF

cat > resources/views/admin/user-view.php <<'PHPEOF'
<h1>👤 <?= e($target['username']) ?></h1>
<div style="padding:20px;background:rgba(21,30,45,0.85);border:1px solid rgba(108,140,255,0.15);border-radius:12px;max-width:600px;">
    <table style="width:100%;font-size:13px;">
        <tr><td style="padding:8px 0;color:var(--text-1);">ID</td><td><?= (int) $target['id'] ?></td></tr>
        <tr><td style="padding:8px 0;color:var(--text-1);">Username</td><td><?= e($target['username']) ?></td></tr>
        <tr><td style="padding:8px 0;color:var(--text-1);">Email</td><td><?= e($target['email']) ?></td></tr>
        <tr><td style="padding:8px 0;color:var(--text-1);">Display Name</td><td><?= e($target['display_name']) ?></td></tr>
        <tr><td style="padding:8px 0;color:var(--text-1);">Role</td><td><span class="admin-badge admin-badge--<?= e($target['role']) ?>"><?= e($target['role']) ?></span></td></tr>
        <tr><td style="padding:8px 0;color:var(--text-1);">Status</td><td><span class="admin-badge admin-badge--<?= e($target['status']) ?>"><?= e($target['status']) ?></span></td></tr>
        <tr><td style="padding:8px 0;color:var(--text-1);">Bio</td><td><?= e($target['bio']) ?></td></tr>
        <tr><td style="padding:8px 0;color:var(--text-1);">Registered</td><td><?= e($target['created_at']) ?></td></tr>
        <tr><td style="padding:8px 0;color:var(--text-1);">Last Login</td><td><?= e($target['last_login_at'] ?? '—') ?></td></tr>
    </table>
</div>
<a href="/admin/users" class="admin-btn" style="margin-top:16px;display:inline-block;">← Назад</a>
PHPEOF

cat > resources/views/admin/system.php <<'PHPEOF'
<h1>💻 System</h1>
<div style="padding:20px;background:rgba(21,30,45,0.85);border:1px solid rgba(108,140,255,0.15);border-radius:12px;max-width:600px;">
    <table style="width:100%;font-size:13px;">
        <tr><td style="padding:8px 0;color:var(--text-1);">NEXUS OS Version</td><td><?= e($version) ?></td></tr>
        <tr><td style="padding:8px 0;color:var(--text-1);">Environment</td><td><?= e($env) ?></td></tr>
        <tr><td style="padding:8px 0;color:var(--text-1);">Debug Mode</td><td><?= $debug ? '✅ ON' : '❌ OFF' ?></td></tr>
        <tr><td style="padding:8px 0;color:var(--text-1);">PHP Version</td><td><?= e($php_version) ?></td></tr>
        <tr><td style="padding:8px 0;color:var(--text-1);">SAPI</td><td><?= e($sapi) ?></td></tr>
        <tr><td style="padding:8px 0;color:var(--text-1);">Database</td><td><?= e($db_version) ?></td></tr>
        <tr><td style="padding:8px 0;color:var(--text-1);">Users</td><td><?= (int) $stats['users'] ?></td></tr>
        <tr><td style="padding:8px 0;color:var(--text-1);">Files</td><td><?= (int) $stats['files'] ?></td></tr>
        <tr><td style="padding:8px 0;color:var(--text-1);">Total Storage</td><td><?= number_format($stats['total_size'] / 1024, 1) ?> КБ</td></tr>
    </table>
</div>
PHPEOF

cat > resources/views/admin/logs.php <<'PHPEOF'
<h1>📋 Logs</h1>
<div style="display:flex;gap:8px;margin-bottom:16px;">
    <a href="/admin/logs/logins" class="admin-btn <?= ($tab ?? '') === 'logins' ? '' : '' ?>" style="<?= ($tab ?? '') === 'logins' ? 'background:rgba(108,140,255,0.3);' : '' ?>">Login History</a>
    <a href="/admin/logs/activity" class="admin-btn" style="<?= ($tab ?? '') === 'activity' ? 'background:rgba(108,140,255,0.3);' : '' ?>">Activity</a>
    <a href="/admin/logs/admin" class="admin-btn" style="<?= ($tab ?? '') === 'admin' ? 'background:rgba(108,140,255,0.3);' : '' ?>">Admin Ops</a>
</div>

<?php if (($tab ?? '') === 'logins'): ?>
    <table class="admin-table">
        <tr><th>Time</th><th>User</th><th>Email</th><th>Success</th><th>IP</th><th>UA</th></tr>
        <?php foreach ($logins as $l): ?>
            <tr>
                <td><?= e($l['created_at']) ?></td>
                <td><?= (int) ($l['user_id'] ?? 0) ?: '—' ?></td>
                <td><?= e($l['email']) ?></td>
                <td><span class="admin-badge admin-badge--<?= (int) $l['success'] ? 'active' : 'blocked' ?>"><?= (int) $l['success'] ? 'OK' : 'FAIL' ?></span></td>
                <td><?= e($l['ip_address']) ?></td>
                <td style="font-size:11px;color:var(--text-1);"><?= e(mb_substr($l['user_agent'], 0, 40)) ?></td>
            </tr>
        <?php endforeach; ?>
    </table>
<?php else: ?>
    <table class="admin-table">
        <tr><th>Time</th><th>User ID</th><th>Action</th><th>Subject</th><th>Details</th></tr>
        <?php foreach ($activities as $a): ?>
            <tr>
                <td><?= e($a['created_at']) ?></td>
                <td><?= (int) ($a['user_id'] ?? 0) ?: '—' ?></td>
                <td><?= e($a['action']) ?></td>
                <td><?= e(($a['subject_type'] ?? '') . ':' . ($a['subject_id'] ?? '')) ?></td>
                <td style="font-size:11px;color:var(--text-1);"><?= e(mb_substr((string) $a['details'], 0, 60)) ?></td>
            </tr>
        <?php endforeach; ?>
    </table>
<?php endif; ?>
PHPEOF

echo "  ✅ Admin views готовы"

# ============================================================
# 10. routes/web.php — ПОЛНЫЙ
# ============================================================
cat > routes/web.php <<'PHPEOF'
<?php
declare(strict_types=1);

use App\Core\Router;

return static function (Router $r): void {
    // Root & Health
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

    // Terminal
    $r->get('/terminal',                  'TerminalController@index',      ['auth']);
    $r->post('/terminal/execute',         'TerminalController@execute',    ['auth', 'csrf']);
    $r->post('/terminal/clear',           'TerminalController@clear',      ['auth', 'csrf']);

    // Editor
    $r->get('/editor',                    'EditorController@index',        ['auth']);
    $r->post('/editor/open',              'EditorController@open',         ['auth', 'csrf']);
    $r->post('/editor/save',              'EditorController@save',         ['auth', 'csrf']);
    $r->post('/editor/close-tab',         'EditorController@closeTab',     ['auth', 'csrf']);

    // Notes
    $r->get('/notes',                     'NotesController@index',         ['auth']);
    $r->get('/notes/new',                 'NotesController@createForm',    ['auth']);
    $r->post('/notes',                    'NotesController@store',         ['auth', 'csrf']);
    $r->get('/notes/{id}/edit',           'NotesController@edit',          ['auth']);
    $r->post('/notes/{id}',               'NotesController@update',        ['auth', 'csrf']);
    $r->post('/notes/{id}/delete',        'NotesController@delete',        ['auth', 'csrf']);
    $r->post('/notes/{id}/pin',           'NotesController@togglePin',     ['auth', 'csrf']);

    // Calculator
    $r->get('/calculator',                'CalculatorController@index',    ['auth']);
    $r->post('/calculator/evaluate',      'CalculatorController@evaluate', ['auth', 'csrf']);

    // Calendar
    $r->get('/calendar',                          'CalendarController@month',      ['auth']);
    $r->get('/calendar/list',                     'CalendarController@list',       ['auth']);
    $r->get('/calendar/events/new',               'CalendarController@createForm', ['auth']);
    $r->post('/calendar/events',                  'CalendarController@store',      ['auth', 'csrf']);
    $r->get('/calendar/events/{id}/edit',         'CalendarController@edit',       ['auth']);
    $r->post('/calendar/events/{id}',             'CalendarController@update',     ['auth', 'csrf']);
    $r->post('/calendar/events/{id}/delete',      'CalendarController@delete',     ['auth', 'csrf']);

    // Gallery
    $r->get('/gallery',                   'GalleryController@index',       ['auth']);
    $r->get('/gallery/{id}',              'GalleryController@view',        ['auth']);
    $r->get('/gallery/image/{id}',        'GalleryController@serve',       ['auth']);
    $r->post('/gallery/upload',           'GalleryController@upload',      ['auth', 'csrf']);
    $r->post('/gallery/{id}/delete',      'GalleryController@delete',      ['auth', 'csrf']);

    // Settings
    $r->get('/settings',                              'SettingsController@index',            ['auth']);
    $r->get('/settings/appearance',                   'SettingsController@appearance',       ['auth']);
    $r->post('/settings/appearance',                  'SettingsController@saveAppearance',   ['auth', 'csrf']);
    $r->get('/settings/personalization',              'SettingsController@personalization',  ['auth']);
    $r->post('/settings/personalization',             'SettingsController@savePersonalization', ['auth', 'csrf']);
    $r->get('/settings/system',                       'SettingsController@system',           ['auth']);
    $r->get('/settings/notifications',                'SettingsController@notifications',    ['auth']);
    $r->post('/settings/notifications',               'SettingsController@saveNotifications',['auth', 'csrf']);
    $r->get('/settings/security',                     'SettingsController@security',         ['auth']);
    $r->post('/settings/security/password',           'SettingsController@changePassword',   ['auth', 'csrf']);
    $r->post('/settings/security/sessions/{id}/revoke','SettingsController@revokeSession',   ['auth', 'csrf']);

    // Monitor / About / Notifications
    $r->get('/monitor',                   'MonitorController@index',       ['auth']);
    $r->get('/about',                     'AboutController@index',         ['auth']);
    $r->get('/notifications',             'NotificationsController@index', ['auth']);
    $r->post('/notifications/read-all',   'NotificationsController@markAllRead', ['auth', 'csrf']);
    $r->post('/notifications/{id}/read',  'NotificationsController@markRead',    ['auth', 'csrf']);
    $r->post('/notifications/{id}/delete','NotificationsController@delete',      ['auth', 'csrf']);

    // Admin
    $r->get('/admin',                     'Admin\\DashboardController@index',      ['auth', 'admin']);
    $r->get('/admin/users',               'Admin\\UsersController@index',          ['auth', 'admin']);
    $r->get('/admin/users/{id}',          'Admin\\UsersController@show',           ['auth', 'admin']);
    $r->post('/admin/users/{id}/block',   'Admin\\UsersController@block',          ['auth', 'admin', 'csrf']);
    $r->post('/admin/users/{id}/unblock', 'Admin\\UsersController@unblock',        ['auth', 'admin', 'csrf']);
    $r->post('/admin/users/{id}/role',    'Admin\\UsersController@changeRole',     ['auth', 'admin', 'csrf']);
    $r->get('/admin/system',              'Admin\\SystemController@index',         ['auth', 'admin']);
    $r->get('/admin/logs/logins',         'Admin\\LogsController@logins',          ['auth', 'admin']);
    $r->get('/admin/logs/activity',       'Admin\\LogsController@activity',        ['auth', 'admin']);
    $r->get('/admin/logs/admin',          'Admin\\LogsController@adminOps',        ['auth', 'admin']);
};
PHPEOF

# ============================================================
# 11. About view
# ============================================================
cat > resources/views/applications/about/index.php <<'PHPEOF'
<div style="padding: 40px; max-width: 640px; margin: 0 auto; text-align: center;">
    <div style="font-size: 72px; margin-bottom: 16px;">🌌</div>
    <h1 style="margin: 0 0 8px; font-size: 32px; background: linear-gradient(135deg, #6C8CFF, #9B7CFF); -webkit-background-clip: text; background-clip: text; color: transparent;">NEXUS OS</h1>
    <p style="color: var(--text-1); margin: 0 0 32px; font-size: 14px;">Your digital universe.</p>

    <div style="padding: 20px; background: rgba(21,30,45,0.85); border: 1px solid rgba(108,140,255,0.15); border-radius: 12px; margin-bottom: 20px;">
        <table style="width:100%;font-size:13px;text-align:left;">
            <tr><td style="padding:6px 0;color:var(--text-1);">Версия</td><td style="padding:6px 0;">1.0.0</td></tr>
            <tr><td style="padding:6px 0;color:var(--text-1);">PHP</td><td style="padding:6px 0;"><?= e(PHP_VERSION) ?></td></tr>
            <tr><td style="padding:6px 0;color:var(--text-1);">Стек</td><td style="padding:6px 0;">PHP 8.2 + MySQL + HTML5 + CSS3</td></tr>
            <tr><td style="padding:6px 0;color:var(--text-1);">JavaScript</td><td style="padding:6px 0;color:#45D6A0;">❌ Не используется</td></tr>
            <tr><td style="padding:6px 0;color:var(--text-1);">Пользователь</td><td style="padding:6px 0;"><?= e($user['username'] ?? '') ?></td></tr>
        </table>
    </div>

    <p style="font-size: 12px; color: var(--text-1); line-height: 1.6;">
        NEXUS OS — браузерная имитация операционной системы, построенная на PHP, HTML и CSS без JavaScript.<br>
        Полноценный рабочий стол, приложения, файловая система, терминал, настройки и админ-панель.
    </p>
</div>
PHPEOF

# ============================================================
# 12. Финальные проверки
# ============================================================
chmod -R 775 storage/ 2>/dev/null || true

# Убрать дубликаты use Session (на всякий случай)
find resources/views -name "*.php" -exec sed -i '/^<?php use App\\Core\\Session; ?>$/d' {} \; 2>/dev/null || true

# Заменить голые Session:: на полный путь
find resources/views -name "*.php" -exec sed -i 's|\([^\\]\)Session::|\1\\App\\Core\\Session::|g' {} \; 2>/dev/null || true

echo ""
echo "🔍 Проверка PHP-синтаксиса..."
find app config public routes -name "*.php" -exec php -l {} \; | grep -v "No syntax errors" || echo "✅ Все PHP-файлы без ошибок"

echo ""
echo "✅ ЭТАПЫ 5-9 ЗАВЕРШЕНЫ! NEXUS OS готов!"
echo ""
echo "📋 Что делать:"
echo "  1. Перезапусти сервер: pkill -f 'php -S'; php -S 0.0.0.0:8081 -t public public/router.php"
echo "  2. Открой:"
echo "     • /terminal     — терминал"
echo "     • /editor       — редактор"
echo "     • /notes        — заметки"
echo "     • /calculator   — калькулятор"
echo "     • /calendar     — календарь"
echo "     • /gallery      — галерея"
echo "     • /settings     — настройки"
echo "     • /monitor      — монитор"
echo "     • /notifications — уведомления"
echo "     • /admin        — админ-панель"
echo ""
echo "🎉 Все 10 приложений + Admin Panel готовы!"
echo ""