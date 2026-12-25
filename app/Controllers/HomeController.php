<?php
declare(strict_types=1);
namespace App\Controllers;

use App\Core\Request;
use App\Core\Response;
use App\Core\Session;

final class HomeController
{
    public function index(Request $request): void
    {
        if (Session::has('user_id')) {
            Response::redirect('/desktop');
        }
        Response::redirect('/login');
    }

    public function health(Request $request): void
    {
        Response::json([
            'status'  => 'ok',
            'name'    => 'NEXUS OS',
            'version' => '1.0.0',
            'time'    => date('c'),
        ]);
    }
}
