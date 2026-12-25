<?php
declare(strict_types=1);
namespace App\Middleware;

use App\Core\Request;
use App\Exceptions\HttpException;

final class CsrfMiddleware
{
    public function handle(Request $request): void
    {
        if (!$request->isPost()) return;
        $cfg = require BASE_PATH . '/config/security.php';
        $name = $cfg['csrf']['token_name'];
        $token = $request->post($name);
        if (!csrf_verify(is_string($token) ? $token : null)) {
            throw new HttpException(419, 'CSRF token mismatch');
        }
    }
}
