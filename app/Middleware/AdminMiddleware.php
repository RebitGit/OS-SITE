<?php
declare(strict_types=1);
namespace App\Middleware;

use App\Core\Request;
use App\Core\Response;
use App\Core\Session;
use App\Exceptions\ForbiddenException;

final class AdminMiddleware
{
    public function handle(Request $request): void
    {
        if (!Session::has('user_id')) {
            Response::redirect('/login');
        }
        if (Session::get('user_role') !== 'admin') {
            throw new ForbiddenException('Administrator access required');
        }
    }
}
