<?php
declare(strict_types=1);

use App\Core\Session;

if (!function_exists('csrf_token')) {
    function csrf_token(): string
    {
        $cfg = require BASE_PATH . '/config/security.php';
        $key = $cfg['csrf']['token_name'];

        $token = Session::get($key);
        if (!is_string($token) || strlen($token) !== 64) {
            $token = bin2hex(random_bytes(32));
            Session::set($key, $token);
        }
        return $token;
    }
}

if (!function_exists('csrf_field')) {
    function csrf_field(): string
    {
        $cfg = require BASE_PATH . '/config/security.php';
        $name = $cfg['csrf']['token_name'];
        return '<input type="hidden" name="' . e($name) . '" value="' . e(csrf_token()) . '">';
    }
}

if (!function_exists('csrf_verify')) {
    function csrf_verify(?string $token): bool
    {
        $cfg = require BASE_PATH . '/config/security.php';
        $key = $cfg['csrf']['token_name'];
        $expected = Session::get($key);
        if (!is_string($expected) || !is_string($token) || $token === '') {
            return false;
        }
        return hash_equals($expected, $token);
    }
}
