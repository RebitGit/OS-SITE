<?php
declare(strict_types=1);

use App\Core\Request;
use App\Core\Response;

if (!function_exists('app_redirect')) {
    function app_redirect(Request $request, string $fallback = '/desktop'): never
    {
        Response::redirect('/desktop');
    }
}
