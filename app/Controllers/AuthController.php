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
            \Flash::success('Добро пожаловать в NEXUS OS');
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

            \Flash::success('Аккаунт создан. Войдите в систему.');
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
            'title'     => 'Forgot password',
            'sent'      => false,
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
            \Flash::success('Пароль изменён. Войдите с новым паролем.');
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
