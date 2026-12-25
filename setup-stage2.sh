#!/usr/bin/env bash
set -e

echo "🚀 NEXUS OS — Этап 2: Авторизация"
echo ""

# ============================================================
# 1. app/Models/User.php
# ============================================================
cat > app/Models/User.php <<'PHPEOF'
<?php
declare(strict_types=1);
namespace App\Models;

use App\Core\Database;

final class User
{
    public static function find(int $id): ?array
    {
        return Database::fetchOne('SELECT * FROM users WHERE id = ?', [$id]);
    }

    public static function findByEmail(string $email): ?array
    {
        return Database::fetchOne('SELECT * FROM users WHERE email = ?', [strtolower($email)]);
    }

    public static function findByUsername(string $username): ?array
    {
        return Database::fetchOne('SELECT * FROM users WHERE username = ?', [$username]);
    }

    public static function create(array $data): int
    {
        return Database::insert(
            'INSERT INTO users (username, email, password_hash, display_name, role, status, email_verified)
             VALUES (?, ?, ?, ?, ?, ?, ?)',
            [
                $data['username'],
                strtolower($data['email']),
                $data['password_hash'],
                $data['display_name'] ?? $data['username'],
                $data['role'] ?? 'user',
                $data['status'] ?? 'active',
                $data['email_verified'] ?? 0,
            ]
        );
    }

    public static function verifyPassword(array $user, string $password): bool
    {
        return password_verify($password, $user['password_hash']);
    }

    public static function updatePassword(int $id, string $newHash): void
    {
        Database::execute(
            'UPDATE users SET password_hash = ?, updated_at = CURRENT_TIMESTAMP WHERE id = ?',
            [$newHash, $id]
        );
    }

    public static function updateProfile(int $id, array $data): void
    {
        Database::execute(
            'UPDATE users SET display_name = ?, bio = ?, updated_at = CURRENT_TIMESTAMP WHERE id = ?',
            [
                $data['display_name'] ?? '',
                $data['bio'] ?? '',
                $id,
            ]
        );
    }

    public static function touchLogin(int $id): void
    {
        Database::execute('UPDATE users SET last_login_at = CURRENT_TIMESTAMP WHERE id = ?', [$id]);
    }

    public static function block(int $id): void
    {
        Database::execute('UPDATE users SET status = ? WHERE id = ?', ['blocked', $id]);
    }

    public static function unblock(int $id): void
    {
        Database::execute('UPDATE users SET status = ? WHERE id = ?', ['active', $id]);
    }

    public static function changeRole(int $id, string $role): void
    {
        Database::execute('UPDATE users SET role = ? WHERE id = ?', [$role, $id]);
    }

    public static function all(): array
    {
        return Database::fetchAll('SELECT * FROM users ORDER BY created_at DESC');
    }

    public static function count(): int
    {
        return (int) (Database::fetchOne('SELECT COUNT(*) AS c FROM users')['c'] ?? 0);
    }
}
PHPEOF

# ============================================================
# 2. app/Models/UserSetting.php
# ============================================================
cat > app/Models/UserSetting.php <<'PHPEOF'
<?php
declare(strict_types=1);
namespace App\Models;

use App\Core\Database;

final class UserSetting
{
    public static function getByUser(int $userId): ?array
    {
        return Database::fetchOne('SELECT * FROM user_settings WHERE user_id = ?', [$userId]);
    }

    public static function createDefault(int $userId): void
    {
        Database::insert('INSERT IGNORE INTO user_settings (user_id) VALUES (?)', [$userId]);
    }

    public static function update(int $userId, array $data): void
    {
        $allowed = [
            'theme', 'accent_color', 'secondary_accent', 'wallpaper',
            'ui_opacity', 'ui_scale', 'taskbar_position',
            'notif_toast_enabled', 'notif_sound_enabled', 'notif_history_limit',
            'show_clock_seconds', 'auto_lock_minutes',
        ];
        $set = [];
        $params = [];
        foreach ($allowed as $col) {
            if (array_key_exists($col, $data)) {
                $set[] = "$col = ?";
                $params[] = $data[$col];
            }
        }
        if (empty($set)) return;
        $params[] = $userId;
        Database::execute(
            'UPDATE user_settings SET ' . implode(', ', $set) . ', updated_at = CURRENT_TIMESTAMP WHERE user_id = ?',
            $params
        );
    }
}
PHPEOF

# ============================================================
# 3. app/Models/UserSession.php
# ============================================================
cat > app/Models/UserSession.php <<'PHPEOF'
<?php
declare(strict_types=1);
namespace App\Models;

use App\Core\Database;

final class UserSession
{
    public static function register(int $userId, string $sessionId, string $ip, string $ua): void
    {
        Database::execute('DELETE FROM user_sessions WHERE session_id = ?', [$sessionId]);
        Database::insert(
            'INSERT INTO user_sessions (user_id, session_id, ip_address, user_agent, last_activity)
             VALUES (?, ?, ?, ?, CURRENT_TIMESTAMP)',
            [$userId, $sessionId, $ip, $ua]
        );
    }

    public static function touch(string $sessionId): void
    {
        Database::execute('UPDATE user_sessions SET last_activity = CURRENT_TIMESTAMP WHERE session_id = ?', [$sessionId]);
    }

    public static function isActive(int $userId, string $sessionId): bool
    {
        $row = Database::fetchOne(
            'SELECT id FROM user_sessions WHERE user_id = ? AND session_id = ?',
            [$userId, $sessionId]
        );
        return $row !== null;
    }

    public static function listForUser(int $userId): array
    {
        return Database::fetchAll(
            'SELECT * FROM user_sessions WHERE user_id = ? ORDER BY last_activity DESC',
            [$userId]
        );
    }

    public static function revoke(int $userId, int $id): void
    {
        Database::execute('DELETE FROM user_sessions WHERE id = ? AND user_id = ?', [$id, $userId]);
    }

    public static function revokeBySessionId(int $userId, string $sessionId): void
    {
        Database::execute('DELETE FROM user_sessions WHERE user_id = ? AND session_id = ?', [$userId, $sessionId]);
    }

    public static function revokeAllExcept(int $userId, string $currentSessionId): void
    {
        Database::execute('DELETE FROM user_sessions WHERE user_id = ? AND session_id <> ?', [$userId, $currentSessionId]);
    }
}
PHPEOF

# ============================================================
# 4. app/Models/LoginAttempt.php
# ============================================================
cat > app/Models/LoginAttempt.php <<'PHPEOF'
<?php
declare(strict_types=1);
namespace App\Models;

use App\Core\Database;

final class LoginAttempt
{
    public static function record(string $email, string $ip): void
    {
        Database::insert(
            'INSERT INTO login_attempts (email, ip_address) VALUES (?, ?)',
            [strtolower($email), $ip]
        );
    }

    public static function countRecent(string $email, string $ip, int $windowSeconds): int
    {
        $row = Database::fetchOne(
            'SELECT COUNT(*) AS c FROM login_attempts
             WHERE email = ? AND ip_address = ?
               AND attempted_at > DATE_SUB(NOW(), INTERVAL ? SECOND)',
            [strtolower($email), $ip, $windowSeconds]
        );
        return (int) ($row['c'] ?? 0);
    }

    public static function clear(string $email, string $ip): void
    {
        Database::execute(
            'DELETE FROM login_attempts WHERE email = ? AND ip_address = ?',
            [strtolower($email), $ip]
        );
    }
}
PHPEOF

# ============================================================
# 5. app/Models/PasswordResetToken.php
# ============================================================
cat > app/Models/PasswordResetToken.php <<'PHPEOF'
<?php
declare(strict_types=1);
namespace App\Models;

use App\Core\Database;

final class PasswordResetToken
{
    public static function create(int $userId, string $rawToken, int $ttlMinutes): void
    {
        $hash = hash('sha256', $rawToken);
        Database::execute('DELETE FROM password_reset_tokens WHERE user_id = ? AND used_at IS NULL', [$userId]);
        Database::insert(
            'INSERT INTO password_reset_tokens (user_id, token_hash, expires_at)
             VALUES (?, ?, DATE_ADD(NOW(), INTERVAL ? MINUTE))',
            [$userId, $hash, $ttlMinutes]
        );
    }

    public static function findValid(string $rawToken): ?array
    {
        $hash = hash('sha256', $rawToken);
        return Database::fetchOne(
            'SELECT * FROM password_reset_tokens
             WHERE token_hash = ? AND used_at IS NULL AND expires_at > NOW()',
            [$hash]
        );
    }

    public static function markUsed(int $id): void
    {
        Database::execute('UPDATE password_reset_tokens SET used_at = NOW() WHERE id = ?', [$id]);
    }
}
PHPEOF

# ============================================================
# 6. app/Services/ActivityLogService.php
# ============================================================
cat > app/Services/ActivityLogService.php <<'PHPEOF'
<?php
declare(strict_types=1);
namespace App\Services;

use App\Core\Database;

final class ActivityLogService
{
    public static function log(
        ?int $userId,
        string $action,
        ?string $subjectType = null,
        ?int $subjectId = null,
        array $details = [],
        string $ip = ''
    ): void {
        try {
            Database::insert(
                'INSERT INTO user_activity_logs (user_id, action, subject_type, subject_id, details, ip_address)
                 VALUES (?, ?, ?, ?, ?, ?)',
                [
                    $userId,
                    $action,
                    $subjectType,
                    $subjectId,
                    $details ? json_encode($details, JSON_UNESCAPED_UNICODE) : null,
                    $ip,
                ]
            );
        } catch (\Throwable $e) {
            error_log('[ActivityLog] ' . $e->getMessage());
        }
    }
}
PHPEOF

# ============================================================
# 7. app/Services/AuthService.php
# ============================================================
cat > app/Services/AuthService.php <<'PHPEOF'
<?php
declare(strict_types=1);
namespace App\Services;

use App\Core\Database;
use App\Core\Session;
use App\Exceptions\ValidationException;
use App\Models\LoginAttempt;
use App\Models\PasswordResetToken;
use App\Models\User;
use App\Models\UserSession;
use App\Models\UserSetting;

final class AuthService
{
    public static function register(array $data, string $ip, string $ua): array
    {
        $security = require BASE_PATH . '/config/security.php';
        $v = new \Validator($data);

        $v->required('username', 'Введите имя пользователя')
          ->min('username', 3, 'Минимум 3 символа')
          ->max('username', 32, 'Максимум 32 символа')
          ->regex('username', '/^[a-zA-Z0-9_.-]+$/', 'Только буквы, цифры, _.-');

        $v->required('email', 'Введите email')
          ->email('email', 'Некорректный email')
          ->max('email', 190, 'Слишком длинный email');

        $v->required('password', 'Введите пароль')
          ->min('password', $security['password']['min_length'], 'Пароль слишком короткий')
          ->same('password_confirm', 'password', 'Пароли не совпадают');

        if ($v->fails()) {
            throw new ValidationException($v->errors());
        }

        if (User::findByUsername($data['username'])) {
            throw new ValidationException(['username' => 'Имя пользователя уже занято']);
        }
        if (User::findByEmail($data['email'])) {
            throw new ValidationException(['email' => 'Email уже зарегистрирован']);
        }

        $hash = password_hash($data['password'], $security['password']['algorithm']);

        return Database::transaction(function () use ($data, $hash) {
            $userId = User::create([
                'username'      => $data['username'],
                'email'         => $data['email'],
                'password_hash' => $hash,
                'display_name'  => $data['username'],
                'role'          => 'user',
                'status'        => 'active',
            ]);

            UserSetting::createDefault($userId);

            Database::insert(
                'INSERT IGNORE INTO user_desktop_state (user_id) VALUES (?)',
                [$userId]
            );

            Database::insert(
                'INSERT INTO user_files (user_id, parent_id, kind, name) VALUES (?, NULL, ?, ?)',
                [$userId, 'folder', '/']
            );

            return ['id' => $userId, 'username' => $data['username'], 'email' => $data['email']];
        });
    }

    public static function login(string $email, string $password, string $ip, string $ua): array
    {
        $security = require BASE_PATH . '/config/security.php';
        $email = strtolower(trim($email));

        $attempts = LoginAttempt::countRecent($email, $ip, $security['login']['window_seconds']);
        if ($attempts >= $security['login']['max_attempts']) {
            self::recordLoginHistory(null, $email, false, $ip, $ua);
            throw new ValidationException([
                'email' => 'Слишком много попыток входа. Попробуйте позже.'
            ]);
        }

        $user = User::findByEmail($email);

        if (!$user || !User::verifyPassword($user, $password)) {
            LoginAttempt::record($email, $ip);
            self::recordLoginHistory($user['id'] ?? null, $email, false, $ip, $ua);
            throw new ValidationException(['email' => 'Неверный email или пароль']);
        }

        if ($user['status'] === 'blocked') {
            self::recordLoginHistory((int) $user['id'], $email, false, $ip, $ua);
            throw new ValidationException(['email' => 'Аккаунт заблокирован администратором']);
        }

        LoginAttempt::clear($email, $ip);
        User::touchLogin((int) $user['id']);

        Session::regenerate();
        Session::set('user_id', (int) $user['id']);
        Session::set('user_role', $user['role']);
        Session::set('user_name', $user['username']);
        Session::set('user_display', $user['display_name'] ?: $user['username']);
        Session::set('user_email', $user['email']);

        UserSession::register((int) $user['id'], session_id(), $ip, $ua);
        self::recordLoginHistory((int) $user['id'], $email, true, $ip, $ua);
        ActivityLogService::log((int) $user['id'], 'login', null, null, [], $ip);

        return $user;
    }

    public static function logout(): void
    {
        $userId = Session::get('user_id');
        if ($userId) {
            UserSession::revokeBySessionId((int) $userId, session_id());
            ActivityLogService::log((int) $userId, 'logout', null, null, [], $_SERVER['REMOTE_ADDR'] ?? '');
        }
        Session::destroy();
    }

    public static function createPasswordReset(string $email): ?string
    {
        $user = User::findByEmail($email);
        if (!$user) return null;
        $security = require BASE_PATH . '/config/security.php';
        $raw = bin2hex(random_bytes(32));
        PasswordResetToken::create((int) $user['id'], $raw, $security['reset_token']['ttl_minutes']);
        return $raw;
    }

    public static function resetPassword(string $token, string $password, string $passwordConfirm): void
    {
        $security = require BASE_PATH . '/config/security.php';
        $v = new \Validator(['password' => $password, 'password_confirm' => $passwordConfirm]);
        $v->required('password')
          ->min('password', $security['password']['min_length'], 'Пароль слишком короткий')
          ->same('password_confirm', 'password', 'Пароли не совпадают');
        if ($v->fails()) {
            throw new ValidationException($v->errors());
        }

        $record = PasswordResetToken::findValid($token);
        if (!$record) {
            throw new ValidationException(['token' => 'Токен недействителен или истёк']);
        }

        $hash = password_hash($password, $security['password']['algorithm']);
        User::updatePassword((int) $record['user_id'], $hash);
        PasswordResetToken::markUsed((int) $record['id']);
        Database::execute('DELETE FROM user_sessions WHERE user_id = ?', [$record['user_id']]);
    }

    public static function changePassword(int $userId, string $current, string $new, string $confirm): void
    {
        $security = require BASE_PATH . '/config/security.php';
        $user = User::find($userId);
        if (!$user || !User::verifyPassword($user, $current)) {
            throw new ValidationException(['current_password' => 'Текущий пароль неверен']);
        }
        $v = new \Validator(['password' => $new, 'password_confirm' => $confirm]);
        $v->required('password')
          ->min('password', $security['password']['min_length'], 'Пароль слишком короткий')
          ->same('password_confirm', 'password', 'Пароли не совпадают');
        if ($v->fails()) {
            throw new ValidationException($v->errors());
        }
        $hash = password_hash($new, $security['password']['algorithm']);
        User::updatePassword($userId, $hash);
        UserSession::revokeAllExcept($userId, session_id());
        ActivityLogService::log($userId, 'password_changed', null, null, [], $_SERVER['REMOTE_ADDR'] ?? '');
    }

    private static function recordLoginHistory(?int $userId, string $email, bool $success, string $ip, string $ua): void
    {
        try {
            Database::insert(
                'INSERT INTO user_login_history (user_id, email, success, ip_address, user_agent)
                 VALUES (?, ?, ?, ?, ?)',
                [$userId, $email, $success ? 1 : 0, $ip, substr($ua, 0, 255)]
            );
        } catch (\Throwable $e) {
            error_log('[LoginHistory] ' . $e->getMessage());
        }
    }
}
PHPEOF

# ============================================================
# 8. app/Controllers/AuthController.php
# ============================================================
cat > app/Controllers/AuthController.php <<'PHPEOF'
<?php
declare(strict_types=1);
namespace App\Controllers;

use App\Core\Request;
use App\Core\Response;
use App\Core\Session;
use App\Core\View;
use App\Exceptions\ValidationException;
use App\Services\AuthService;

final class AuthController
{
    public function showLogin(Request $request): void
    {
        View::render('auth/login', [
            'title'  => 'Sign in',
            'errors' => [],
            'email'  => '',
        ], 'auth');
    }

    public function login(Request $request): void
    {
        try {
            AuthService::login(
                (string) $request->post('email', ''),
                (string) $request->post('password', ''),
                $request->ip,
                $request->userAgent
            );
            Flash::success('Добро пожаловать в NEXUS OS');
            Response::redirect('/desktop');
        } catch (ValidationException $e) {
            View::render('auth/login', [
                'title'  => 'Sign in',
                'errors' => $e->getErrors(),
                'email'  => (string) $request->post('email', ''),
            ], 'auth');
        }
    }

    public function showRegister(Request $request): void
    {
        View::render('auth/register', [
            'title'  => 'Create account',
            'errors' => [],
            'data'   => [],
        ], 'auth');
    }

    public function register(Request $request): void
    {
        try {
            AuthService::register([
                'username'         => (string) $request->post('username', ''),
                'email'            => (string) $request->post('email', ''),
                'password'         => (string) $request->post('password', ''),
                'password_confirm' => (string) $request->post('password_confirm', ''),
            ], $request->ip, $request->userAgent);

            Flash::success('Аккаунт создан. Войдите в систему.');
            Response::redirect('/login');
        } catch (ValidationException $e) {
            View::render('auth/register', [
                'title'  => 'Create account',
                'errors' => $e->getErrors(),
                'data'   => [
                    'username' => (string) $request->post('username', ''),
                    'email'    => (string) $request->post('email', ''),
                ],
            ], 'auth');
        }
    }

    public function showForgot(Request $request): void
    {
        View::render('auth/forgot', [
            'title' => 'Forgot password',
            'sent'  => false,
            'debugLink' => null,
        ], 'auth');
    }

    public function sendReset(Request $request): void
    {
        $email = (string) $request->post('email', '');
        $token = AuthService::createPasswordReset($email);

        if ($token !== null) {
            $link = (getenv('APP_URL') ?: 'http://localhost') . '/reset-password/' . $token;
            error_log("[NEXUS RESET] $email -> $link");
            $debugLink = (getenv('APP_DEBUG') === 'true') ? $link : null;
        } else {
            $debugLink = null;
        }

        View::render('auth/forgot', [
            'title'     => 'Forgot password',
            'sent'      => true,
            'debugLink' => $debugLink,
        ], 'auth');
    }

    public function showReset(Request $request, string $token): void
    {
        View::render('auth/reset', [
            'title'  => 'Reset password',
            'token'  => $token,
            'errors' => [],
        ], 'auth');
    }

    public function resetPassword(Request $request): void
    {
        $token = (string) $request->post('token', '');
        try {
            AuthService::resetPassword(
                $token,
                (string) $request->post('password', ''),
                (string) $request->post('password_confirm', '')
            );
            Flash::success('Пароль изменён. Войдите с новым паролем.');
            Response::redirect('/login');
        } catch (ValidationException $e) {
            View::render('auth/reset', [
                'title'  => 'Reset password',
                'token'  => $token,
                'errors' => $e->getErrors(),
            ], 'auth');
        }
    }

    public function logout(Request $request): void
    {
        AuthService::logout();
        Response::redirect('/login');
    }
}
PHPEOF

# ============================================================
# 9. app/Controllers/ProfileController.php
# ============================================================
cat > app/Controllers/ProfileController.php <<'PHPEOF'
<?php
declare(strict_types=1);
namespace App\Controllers;

use App\Core\Request;
use App\Core\Response;
use App\Core\Session;
use App\Core\View;
use App\Exceptions\ValidationException;
use App\Models\User;
use App\Services\AuthService;
use App\Services\ActivityLogService;

final class ProfileController
{
    public function show(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $user = User::find($userId);
        View::render('auth/profile', [
            'title'  => 'Profile',
            'user'   => $user,
            'errors' => [],
        ], 'auth');
    }

    public function update(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $displayName = trim((string) $request->post('display_name', ''));
        $bio = trim((string) $request->post('bio', ''));

        if (mb_strlen($displayName) > 64) {
            Flash::error('Имя слишком длинное');
            Response::redirect('/profile');
        }
        if (mb_strlen($bio) > 500) {
            Flash::error('Описание слишком длинное');
            Response::redirect('/profile');
        }

        User::updateProfile($userId, [
            'display_name' => $displayName,
            'bio'          => $bio,
        ]);
        Session::set('user_display', $displayName ?: Session::get('user_name'));
        ActivityLogService::log($userId, 'profile_updated', null, null, [], $request->ip);
        Flash::success('Профиль обновлён');
        Response::redirect('/profile');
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
            Flash::success('Пароль изменён');
        } catch (ValidationException $e) {
            foreach ($e->getErrors() as $err) {
                Flash::error($err);
            }
        }
        Response::redirect('/profile');
    }
}
PHPEOF

# ============================================================
# 10. resources/views/layouts/auth.php
# ============================================================
cat > resources/views/layouts/auth.php <<'PHPEOF'
<!DOCTYPE html>
<html lang="ru">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title><?= e($title ?? 'NEXUS OS') ?> — NEXUS OS</title>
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
        <header class="auth-brand">
            <div class="auth-brand__logo">
                <svg width="28" height="28" viewBox="0 0 28 28" fill="none" xmlns="http://www.w3.org/2000/svg">
                    <rect x="2" y="2" width="10" height="10" rx="2.5" fill="url(#g1)"/>
                    <rect x="16" y="2" width="10" height="10" rx="2.5" fill="url(#g1)" opacity="0.6"/>
                    <rect x="2" y="16" width="10" height="10" rx="2.5" fill="url(#g1)" opacity="0.6"/>
                    <rect x="16" y="16" width="10" height="10" rx="2.5" fill="url(#g1)"/>
                    <defs>
                        <linearGradient id="g1" x1="0" y1="0" x2="28" y2="28" gradientUnits="userSpaceOnUse">
                            <stop stop-color="#6C8CFF"/>
                            <stop offset="1" stop-color="#9B7CFF"/>
                        </linearGradient>
                    </defs>
                </svg>
                <span>NEXUS OS</span>
            </div>
            <p class="auth-brand__slogan">Your digital universe.</p>
        </header>

        <main class="auth-main">
            <?php include BASE_PATH . '/resources/views/partials/flash.php'; ?>
            <?= $content ?>
        </main>

        <footer class="auth-footer">
            <span>NEXUS OS v1.0.0</span>
            <span>·</span>
            <span>Browser-based Virtual Operating System</span>
        </footer>
    </div>
</body>
</html>
PHPEOF

# ============================================================
# 11. resources/views/partials/flash.php
# ============================================================
cat > resources/views/partials/flash.php <<'PHPEOF'
<?php if (class_exists('Flash')): ?>
    <?php foreach (Flash::pull() as $f): ?>
        <div class="flash flash--<?= e($f['type']) ?>" role="alert">
            <span class="flash__dot"></span>
            <span class="flash__text"><?= e($f['message']) ?></span>
        </div>
    <?php endforeach; ?>
<?php endif; ?>
PHPEOF

# ============================================================
# 12. resources/views/auth/login.php
# ============================================================
cat > resources/views/auth/login.php <<'PHPEOF'
<form method="POST" action="/login" class="auth-card" autocomplete="off">
    <?= csrf_field() ?>
    <h1 class="auth-card__title">Вход в систему</h1>
    <p class="auth-card__subtitle">Используйте учётную запись NEXUS OS</p>

    <?php if (!empty($errors)): ?>
        <div class="auth-errors">
            <?php foreach ($errors as $err): ?>
                <div class="auth-error"><?= e($err) ?></div>
            <?php endforeach; ?>
        </div>
    <?php endif; ?>

    <div class="field">
        <label for="email">Email</label>
        <input type="email" id="email" name="email" value="<?= e($email ?? '') ?>" placeholder="you@nexus.local" required autofocus>
    </div>

    <div class="field">
        <label for="password">Пароль</label>
        <input type="password" id="password" name="password" placeholder="••••••••" required>
    </div>

    <button type="submit" class="btn btn--primary btn--block">Войти</button>

    <div class="auth-card__links">
        <a href="/forgot-password">Забыли пароль?</a>
        <span>·</span>
        <a href="/register">Создать аккаунт</a>
    </div>
</form>
PHPEOF

# ============================================================
# 13. resources/views/auth/register.php
# ============================================================
cat > resources/views/auth/register.php <<'PHPEOF'
<form method="POST" action="/register" class="auth-card" autocomplete="off">
    <?= csrf_field() ?>
    <h1 class="auth-card__title">Создать аккаунт</h1>
    <p class="auth-card__subtitle">Новый пользователь NEXUS OS</p>

    <?php if (!empty($errors)): ?>
        <div class="auth-errors">
            <?php foreach ($errors as $err): ?>
                <div class="auth-error"><?= e($err) ?></div>
            <?php endforeach; ?>
        </div>
    <?php endif; ?>

    <div class="field">
        <label for="username">Имя пользователя</label>
        <input type="text" id="username" name="username" value="<?= e($data['username'] ?? '') ?>" placeholder="nexus_user" required minlength="3" maxlength="32" autofocus>
    </div>

    <div class="field">
        <label for="email">Email</label>
        <input type="email" id="email" name="email" value="<?= e($data['email'] ?? '') ?>" placeholder="you@nexus.local" required>
    </div>

    <div class="field">
        <label for="password">Пароль</label>
        <input type="password" id="password" name="password" placeholder="Минимум 8 символов" required minlength="8">
    </div>

    <div class="field">
        <label for="password_confirm">Повторите пароль</label>
        <input type="password" id="password_confirm" name="password_confirm" placeholder="••••••••" required minlength="8">
    </div>

    <button type="submit" class="btn btn--primary btn--block">Создать аккаунт</button>

    <div class="auth-card__links">
        <span>Уже есть аккаунт?</span>
        <a href="/login">Войти</a>
    </div>
</form>
PHPEOF

# ============================================================
# 14. resources/views/auth/forgot.php
# ============================================================
cat > resources/views/auth/forgot.php <<'PHPEOF'
<div class="auth-card">
    <h1 class="auth-card__title">Восстановление пароля</h1>
    <p class="auth-card__subtitle">Укажите email — мы сформируем ссылку для сброса</p>

    <?php if (!empty($sent)): ?>
        <div class="flash flash--success">
            <span class="flash__dot"></span>
            <span class="flash__text">Если такой email зарегистрирован — ссылка отправлена.</span>
        </div>
        <?php if (!empty($debugLink)): ?>
            <div class="auth-debug">
                <p><strong>Debug-ссылка (APP_DEBUG=true):</strong></p>
                <a href="<?= e($debugLink) ?>"><?= e($debugLink) ?></a>
            </div>
        <?php endif; ?>
        <div class="auth-card__links" style="margin-top:16px;">
            <a href="/login">← Вернуться ко входу</a>
        </div>
    <?php else: ?>
        <form method="POST" action="/forgot-password" autocomplete="off">
            <?= csrf_field() ?>
            <div class="field">
                <label for="email">Email</label>
                <input type="email" id="email" name="email" placeholder="you@nexus.local" required autofocus>
            </div>
            <button type="submit" class="btn btn--primary btn--block">Отправить ссылку</button>
        </form>
        <div class="auth-card__links">
            <a href="/login">← Вернуться ко входу</a>
        </div>
    <?php endif; ?>
</div>
PHPEOF

# ============================================================
# 15. resources/views/auth/reset.php
# ============================================================
cat > resources/views/auth/reset.php <<'PHPEOF'
<form method="POST" action="/reset-password" class="auth-card" autocomplete="off">
    <?= csrf_field() ?>
    <input type="hidden" name="token" value="<?= e($token ?? '') ?>">

    <h1 class="auth-card__title">Новый пароль</h1>
    <p class="auth-card__subtitle">Введите новый пароль для вашей учётной записи</p>

    <?php if (!empty($errors)): ?>
        <div class="auth-errors">
            <?php foreach ($errors as $err): ?>
                <div class="auth-error"><?= e($err) ?></div>
            <?php endforeach; ?>
        </div>
    <?php endif; ?>

    <div class="field">
        <label for="password">Новый пароль</label>
        <input type="password" id="password" name="password" placeholder="Минимум 8 символов" required minlength="8" autofocus>
    </div>

    <div class="field">
        <label for="password_confirm">Повторите пароль</label>
        <input type="password" id="password_confirm" name="password_confirm" placeholder="••••••••" required minlength="8">
    </div>

    <button type="submit" class="btn btn--primary btn--block">Сбросить пароль</button>

    <div class="auth-card__links">
        <a href="/login">← Вернуться ко входу</a>
    </div>
</form>
PHPEOF

# ============================================================
# 16. resources/views/auth/profile.php
# ============================================================
cat > resources/views/auth/profile.php <<'PHPEOF'
<div class="auth-card auth-card--wide">
    <h1 class="auth-card__title">Профиль</h1>
    <p class="auth-card__subtitle">@<?= e($user['username'] ?? '') ?> · <?= e($user['email'] ?? '') ?></p>

    <form method="POST" action="/profile" class="profile-form">
        <?= csrf_field() ?>
        <div class="field">
            <label for="display_name">Отображаемое имя</label>
            <input type="text" id="display_name" name="display_name" value="<?= e($user['display_name'] ?? '') ?>" maxlength="64">
        </div>
        <div class="field">
            <label for="bio">О себе</label>
            <textarea id="bio" name="bio" rows="3" maxlength="500" placeholder="Немного о себе..."><?= e($user['bio'] ?? '') ?></textarea>
        </div>
        <button type="submit" class="btn btn--primary">Сохранить профиль</button>
    </form>

    <hr style="border-color: rgba(108,140,255,0.15); margin: 28px 0;">

    <h2 class="auth-card__title" style="font-size:16px; margin-bottom: 12px;">Сменить пароль</h2>
    <form method="POST" action="/profile/password" class="profile-form">
        <?= csrf_field() ?>
        <div class="field">
            <label for="current_password">Текущий пароль</label>
            <input type="password" id="current_password" name="current_password" required>
        </div>
        <div class="field">
            <label for="password">Новый пароль</label>
            <input type="password" id="password" name="password" required minlength="8">
        </div>
        <div class="field">
            <label for="password_confirm">Повторите новый пароль</label>
            <input type="password" id="password_confirm" name="password_confirm" required minlength="8">
        </div>
        <button type="submit" class="btn btn--ghost">Изменить пароль</button>
    </form>

    <div class="auth-card__links" style="margin-top: 24px;">
        <form method="POST" action="/logout" style="display:inline;">
            <?= csrf_field() ?>
            <button type="submit" class="btn btn--ghost" style="padding: 6px 14px; font-size: 13px;">Выйти из аккаунта</button>
        </form>
    </div>
</div>
PHPEOF

# ============================================================
# 17. public/assets/css/base.css
# ============================================================
cat > public/assets/css/base.css <<'CSSEOF'
/* NEXUS OS — Base styles */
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
    --radius-sm: 8px;
    --radius-md: 12px;
    --radius-lg: 16px;
    --radius-xl: 20px;
    --shadow-md: 0 10px 30px rgba(0,0,0,0.4);
    --shadow-lg: 0 20px 60px rgba(0,0,0,0.55);
    --font: 'Inter', system-ui, -apple-system, 'Segoe UI', Roboto, sans-serif;
    --font-mono: 'JetBrains Mono', 'Fira Code', Consolas, monospace;
}

* { box-sizing: border-box; }

html, body {
    margin: 0;
    padding: 0;
    font-family: var(--font);
    font-size: 14px;
    line-height: 1.5;
    color: var(--text-0);
    background: var(--bg-0);
    -webkit-font-smoothing: antialiased;
    -moz-osx-font-smoothing: grayscale;
}

a { color: var(--accent); text-decoration: none; transition: color .15s; }
a:hover { color: #8DA5FF; }

input, textarea, select, button {
    font-family: inherit;
    font-size: inherit;
}

.btn {
    display: inline-flex;
    align-items: center;
    justify-content: center;
    gap: 8px;
    padding: 10px 20px;
    border: 1px solid transparent;
    border-radius: var(--radius-md);
    font-weight: 600;
    font-size: 13px;
    cursor: pointer;
    transition: all .18s ease;
    text-decoration: none;
    white-space: nowrap;
}
.btn--primary {
    background: linear-gradient(135deg, var(--accent), var(--accent-2));
    color: #fff;
    box-shadow: 0 6px 20px rgba(108,140,255,0.35);
}
.btn--primary:hover {
    transform: translateY(-1px);
    box-shadow: 0 8px 24px rgba(108,140,255,0.5);
    color: #fff;
}
.btn--ghost {
    background: rgba(108,140,255,0.08);
    border-color: rgba(108,140,255,0.25);
    color: var(--text-0);
}
.btn--ghost:hover {
    background: rgba(108,140,255,0.16);
    border-color: rgba(108,140,255,0.4);
    color: var(--text-0);
}
.btn--block { width: 100%; }

.field {
    display: flex;
    flex-direction: column;
    gap: 6px;
    margin-bottom: 16px;
}
.field label {
    font-size: 12px;
    font-weight: 600;
    color: var(--text-1);
    letter-spacing: 0.02em;
    text-transform: uppercase;
}
.field input,
.field textarea {
    width: 100%;
    padding: 11px 14px;
    background: rgba(255,255,255,0.03);
    border: 1px solid rgba(108,140,255,0.2);
    border-radius: var(--radius-md);
    color: var(--text-0);
    font-size: 14px;
    transition: border-color .15s, background .15s, box-shadow .15s;
    outline: none;
}
.field input:focus,
.field textarea:focus {
    border-color: var(--accent);
    background: rgba(108,140,255,0.06);
    box-shadow: 0 0 0 3px rgba(108,140,255,0.15);
}
.field input::placeholder,
.field textarea::placeholder { color: #5A6478; }
.field textarea { resize: vertical; min-height: 80px; }

.flash {
    display: flex;
    align-items: center;
    gap: 10px;
    padding: 12px 16px;
    border-radius: var(--radius-md);
    background: rgba(108,140,255,0.08);
    border: 1px solid rgba(108,140,255,0.2);
    margin-bottom: 16px;
    font-size: 13px;
}
.flash__dot {
    width: 8px;
    height: 8px;
    border-radius: 50%;
    background: var(--accent);
    flex-shrink: 0;
}
.flash--success { background: rgba(69,214,160,0.08); border-color: rgba(69,214,160,0.3); }
.flash--success .flash__dot { background: var(--success); }
.flash--error { background: rgba(255,100,124,0.08); border-color: rgba(255,100,124,0.3); }
.flash--error .flash__dot { background: var(--danger); }
.flash--warning { background: rgba(255,184,107,0.08); border-color: rgba(255,184,107,0.3); }
.flash--warning .flash__dot { background: var(--warning); }
.flash--info .flash__dot { background: var(--info); }
CSSEOF

# ============================================================
# 18. public/assets/css/auth.css
# ============================================================
cat > public/assets/css/auth.css <<'CSSEOF'
/* NEXUS OS — Auth pages */
.auth-body {
    min-height: 100vh;
    display: flex;
    align-items: center;
    justify-content: center;
    padding: 40px 20px;
    background: var(--bg-0);
    overflow-x: hidden;
    position: relative;
}

.auth-bg {
    position: fixed;
    inset: 0;
    z-index: 0;
    overflow: hidden;
    pointer-events: none;
}
.auth-bg__glow {
    position: absolute;
    width: 600px;
    height: 600px;
    border-radius: 50%;
    filter: blur(120px);
    opacity: 0.5;
}
.auth-bg__glow--1 {
    top: -200px;
    left: -200px;
    background: radial-gradient(circle, var(--accent) 0%, transparent 70%);
    animation: auth-glow-float 18s ease-in-out infinite;
}
.auth-bg__glow--2 {
    bottom: -200px;
    right: -200px;
    background: radial-gradient(circle, var(--accent-2) 0%, transparent 70%);
    animation: auth-glow-float 22s ease-in-out infinite reverse;
}
@keyframes auth-glow-float {
    0%, 100% { transform: translate(0, 0); }
    50% { transform: translate(60px, -40px); }
}
.auth-bg__grid {
    position: absolute;
    inset: 0;
    background-image:
        linear-gradient(rgba(108,140,255,0.04) 1px, transparent 1px),
        linear-gradient(90deg, rgba(108,140,255,0.04) 1px, transparent 1px);
    background-size: 48px 48px;
    mask-image: radial-gradient(ellipse at center, black 0%, transparent 75%);
    -webkit-mask-image: radial-gradient(ellipse at center, black 0%, transparent 75%);
}

.auth-shell {
    position: relative;
    z-index: 1;
    width: 100%;
    max-width: 440px;
}

.auth-brand {
    text-align: center;
    margin-bottom: 32px;
}
.auth-brand__logo {
    display: inline-flex;
    align-items: center;
    gap: 10px;
    font-size: 20px;
    font-weight: 800;
    letter-spacing: 0.08em;
    color: var(--text-0);
}
.auth-brand__slogan {
    margin: 6px 0 0;
    font-size: 12px;
    color: var(--text-1);
    letter-spacing: 0.12em;
    text-transform: uppercase;
}

.auth-main {
    animation: auth-card-in .4s ease-out;
}
@keyframes auth-card-in {
    from { opacity: 0; transform: translateY(12px); }
    to { opacity: 1; transform: translateY(0); }
}

.auth-card {
    padding: 32px;
    background: rgba(21,30,45,0.78);
    backdrop-filter: blur(24px);
    -webkit-backdrop-filter: blur(24px);
    border: 1px solid rgba(108,140,255,0.18);
    border-radius: var(--radius-xl);
    box-shadow: var(--shadow-lg), inset 0 1px 0 rgba(255,255,255,0.04);
}
.auth-card--wide { max-width: 520px; }
.auth-card__title {
    margin: 0 0 4px;
    font-size: 22px;
    font-weight: 700;
    color: var(--text-0);
    letter-spacing: -0.01em;
}
.auth-card__subtitle {
    margin: 0 0 24px;
    font-size: 13px;
    color: var(--text-1);
}
.auth-card__links {
    margin-top: 20px;
    display: flex;
    justify-content: center;
    gap: 10px;
    font-size: 13px;
    color: var(--text-1);
}
.auth-card__links a { color: var(--accent); }
.auth-card__links a:hover { color: #8DA5FF; text-decoration: underline; }

.auth-errors {
    margin-bottom: 18px;
    padding: 12px 14px;
    background: rgba(255,100,124,0.08);
    border: 1px solid rgba(255,100,124,0.3);
    border-radius: var(--radius-md);
}
.auth-error {
    font-size: 13px;
    color: #FFB4C0;
    line-height: 1.5;
}
.auth-error + .auth-error { margin-top: 6px; }

.auth-debug {
    padding: 12px 14px;
    background: rgba(255,184,107,0.08);
    border: 1px solid rgba(255,184,107,0.25);
    border-radius: var(--radius-md);
    font-size: 12px;
    color: var(--text-0);
    word-break: break-all;
}
.auth-debug a { color: var(--warning); }

.auth-footer {
    margin-top: 24px;
    display: flex;
    justify-content: center;
    gap: 8px;
    font-size: 11px;
    color: #5A6478;
    letter-spacing: 0.04em;
}

.profile-form { margin: 0; }

@media (max-width: 520px) {
    .auth-body { padding: 24px 16px; }
    .auth-card { padding: 24px 20px; }
    .auth-card__title { font-size: 20px; }
}
CSSEOF

# ============================================================
# 19. routes/web.php — обновлённый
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

    // Desktop (placeholder — будет реализован на Этапе 3)
    $r->get('/desktop', 'DesktopController@index', ['auth']);
};
PHPEOF

# ============================================================
# 20. Заглушка DesktopController (чтобы /desktop не давал 404)
# ============================================================
cat > app/Controllers/DesktopController.php <<'PHPEOF'
<?php
declare(strict_types=1);
namespace App\Controllers;

use App\Core\Request;
use App\Core\Session;
use App\Core\Response;

final class DesktopController
{
    public function index(Request $request): void
    {
        // Этап 3: полноценный рабочий стол. Пока — заглушка.
        $name = e(Session::get('user_display', 'User'));
        echo "<!DOCTYPE html><html><head><meta charset='UTF-8'><title>Desktop — NEXUS OS</title>";
        echo "<link rel='stylesheet' href='/assets/css/base.css'>";
        echo "<style>body{display:grid;place-items:center;min-height:100vh;margin:0;}";
        echo ".card{padding:48px;background:#151E2D;border:1px solid rgba(108,140,255,.2);border-radius:20px;text-align:center;}";
        echo "h1{margin:0 0 8px;}p{color:#8995AA;margin:0 0 24px;}";
        echo ".btn{display:inline-block;padding:10px 24px;background:#6C8CFF;color:#fff;text-decoration:none;border-radius:10px;font-weight:600;}</style>";
        echo "</head><body><div class='card'>";
        echo "<h1>👋 Добро пожаловать, $name!</h1>";
        echo "<p>Авторизация работает. Рабочий стол будет реализован на Этапе 3.</p>";
        echo "<form method='POST' action='/logout' style='display:inline;'>";
        echo csrf_field();
        echo "<button type='submit' class='btn'>Выйти</button>";
        echo "</form> ";
        echo "<a class='btn' href='/profile' style='margin-left:8px;background:#2A3654;'>Профиль</a>";
        echo "</div></body></html>";
    }
}
PHPEOF

# ============================================================
# 21. Права
# ============================================================
chmod -R 775 storage/ 2>/dev/null || true

# ============================================================
# 22. Проверка синтаксиса
# ============================================================
echo ""
echo "🔍 Проверка PHP-синтаксиса..."
find app config public routes -name "*.php" -exec php -l {} \; | grep -v "No syntax errors" || echo "✅ Все PHP-файлы без ошибок"

echo ""
echo "✅ Этап 2 завершён!"
echo ""
echo "📋 Что делать:"
echo "  1. Перезапусти сервер: pkill -f 'php -S'; php -S 0.0.0.0:8081 -t public public/index.php"
echo "  2. Открой http://localhost:8081/login"
echo "  3. Проверь вход: admin@nexus.local / Admin#1234"
echo "  4. Проверь регистрацию: http://localhost:8081/register"
echo "  5. Проверь сброс пароля: http://localhost:8081/forgot-password"
echo ""