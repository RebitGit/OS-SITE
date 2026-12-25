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
            \Flash::error('Имя слишком длинное');
            app_redirect($request, '/profile');
        }
        if (mb_strlen($bio) > 500) {
            \Flash::error('Описание слишком длинное');
            app_redirect($request, '/profile');
        }

        User::updateProfile($userId, [
            'display_name' => $displayName,
            'bio'          => $bio,
        ]);
        Session::set('user_display', $displayName ?: Session::get('user_name'));
        ActivityLogService::log($userId, 'profile_updated', null, null, [], $request->ip);
        \Flash::success('Профиль обновлён');
        app_redirect($request, '/profile');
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
            foreach ($e->getErrors() as $err) {
                \Flash::error($err);
            }
        }
        app_redirect($request, '/profile');
    }
}
