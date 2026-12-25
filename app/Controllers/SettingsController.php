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
    /** Главная страница — выбор раздела (или активный раздел из сессии). */
    public function index(Request $request): void
    {
        $section = $_SESSION['settings_section'] ?? 'appearance';
        $_SESSION['settings_section'] = $section;
        $this->renderSection($section, $request);
    }

    /** POST /desktop/apps/settings/section — переключить раздел. */
    public function openSection(Request $request): void
    {
        $section = (string) $request->post('section', 'appearance');
        if (!in_array($section, ['appearance','personalization','system','notifications','security','about'], true)) {
            $section = 'appearance';
        }
        $_SESSION['settings_section'] = $section;
        Response::redirect('/desktop');
    }

    public function appearance(Request $request): void
    {
        $_SESSION['settings_section'] = 'appearance';
        $this->renderSection('appearance', $request);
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
            'timezone' => $this->validTimezone($request->post('timezone'), 'Europe/Moscow'),
        ];
        UserSetting::update($userId, $data);
        \Flash::success('Настройки внешнего вида сохранены');
        Response::redirect('/desktop');
    }

    public function personalization(Request $request): void
    {
        $_SESSION['settings_section'] = 'personalization';
        $this->renderSection('personalization', $request);
    }

    public function savePersonalization(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $displayName = trim((string) $request->post('display_name', ''));
        $bio = trim((string) $request->post('bio', ''));
        $avatar = trim((string) $request->post('avatar_path', ''));
        if (mb_strlen($displayName) > 64) $displayName = mb_substr($displayName, 0, 64);
        if (mb_strlen($bio) > 500) $bio = mb_substr($bio, 0, 500);
        User::updateProfile($userId, [
            'display_name' => $displayName,
            'bio' => $bio,
            'avatar_path' => $avatar ?: null,
        ]);
        Session::set('user_display', $displayName ?: Session::get('user_name'));
        \Flash::success('Профиль сохранён');
        Response::redirect('/desktop');
    }

    public function system(Request $request): void
    {
        $_SESSION['settings_section'] = 'system';
        $this->renderSection('system', $request);
    }

    public function notifications(Request $request): void
    {
        $_SESSION['settings_section'] = 'notifications';
        $this->renderSection('notifications', $request);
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
        Response::redirect('/desktop');
    }

    public function security(Request $request): void
    {
        $_SESSION['settings_section'] = 'security';
        $this->renderSection('security', $request);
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
        Response::redirect('/desktop');
    }

    public function revokeSession(Request $request, string $id): void
    {
        $userId = (int) Session::get('user_id');
        $session = \App\Core\Database::fetchOne(
            'SELECT * FROM user_sessions WHERE id = ? AND user_id = ?',
            [(int) $id, $userId]
        );
        if ($session) {
            UserSession::revoke($userId, (int) $id);
            if ($session['session_id'] === session_id()) {
                \Flash::success('Текущая сессия отозвана');
                Response::redirect('/login');
            }
            \Flash::success('Сессия отозвана');
        }
        Response::redirect('/desktop');
    }

    public function about(Request $request): void
    {
        $_SESSION['settings_section'] = 'about';
        $this->renderSection('about', $request);
    }

    private function renderSection(string $section, Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $user = User::find($userId);
        $settings = UserSetting::getByUser($userId);
        $storage = StorageService::forUser($userId);
        $sessions = $section === 'security' ? UserSession::listForUser($userId) : [];
        $logins = $section === 'security' ? \App\Core\Database::fetchAll(
            'SELECT * FROM user_login_history WHERE user_id = ? ORDER BY created_at DESC LIMIT 20',
            [$userId]
        ) : [];

        $this->render('applications/settings/index', [
            'title'      => 'System Settings',
            'section'    => $section,
            'user'       => $user,
            'settings'   => $settings,
            'storage'    => $storage,
            'sessions'   => $sessions,
            'logins'     => $logins,
            'currentSid' => session_id(),
        ]);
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
        $data['state'] = \App\Models\UserDesktopState::get($userId);
        $data['openApps'] = \App\Models\UserApplication::listOpen($userId);
        $data['notifCount'] = \App\Models\UserNotification::unreadCount($userId);
        $data['apps'] = (require BASE_PATH . '/config/app.php')['apps'] ?? [];
        $data['serverTime'] = date('H:i');
        $data['serverDate'] = date('d.m.Y');

        $templateFile = BASE_PATH . '/resources/views/' . $template . '.php';
        if (!is_file($templateFile)) {
            throw new \RuntimeException("View not found: $template");
        }
        extract($data, EXTR_SKIP);
        ob_start();
        require $templateFile;
        $content = ob_get_clean();
        $data['content'] = $content;
        extract($data, EXTR_SKIP);
        require BASE_PATH . '/resources/views/layouts/app.php';
    }


    private function validTimezone(mixed $tz, string $default): string
    {
        if (!is_string($tz) || $tz === '') return $default;
        try { new \DateTimeZone($tz); return $tz; }
        catch (\Throwable $e) { return $default; }
    }
}
