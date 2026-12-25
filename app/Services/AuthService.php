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
        $_SESSION['show_splash'] = true;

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
