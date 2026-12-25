<?php
declare(strict_types=1);
namespace App\Controllers;

use App\Core\Request;
use App\Core\Response;
use App\Core\Session;
use App\Services\CalculatorService;

final class CalculatorController
{
    public function index(Request $request): void
    {
        $history = $_SESSION['calc_history'] ?? [];
        $this->render('applications/calculator/index', [
            'title' => 'Calculator',
            'history' => $history,
            'expr' => (string) ($_SESSION['calc_expr'] ?? ''),
            'result' => $_SESSION['calc_result'] ?? null,
            'error' => $_SESSION['calc_error'] ?? null,
        ]);
    }

    public function evaluate(Request $request): void
    {
        $expr = trim((string) $request->post('expr', ''));
        try {
            $result = CalculatorService::evaluate($expr);
            $_SESSION['calc_expr'] = $expr;
            $_SESSION['calc_result'] = $result;
            $_SESSION['calc_error'] = null;
            $history = $_SESSION['calc_history'] ?? [];
            array_unshift($history, ['expr' => $expr, 'result' => $result]);
            $_SESSION['calc_history'] = array_slice($history, 0, 30);
        } catch (\Throwable $e) {
            $_SESSION['calc_expr'] = $expr;
            $_SESSION['calc_result'] = null;
            $_SESSION['calc_error'] = $e->getMessage();
        }
        app_redirect($request, '/calculator');
    }

    private function render(string $template, array $data): void
    {
        $userId = (int) Session::get('user_id');
        $data['user'] = \App\Models\User::find($userId);
        $data['state'] = \App\Models\UserDesktopState::get($userId);
        $data['settings'] = \App\Models\UserSetting::getByUser($userId);
        $data['openApps'] = \App\Models\UserApplication::listOpen($userId);
        $data['notifCount'] = \App\Models\UserNotification::unreadCount($userId);
        $data['apps'] = (require BASE_PATH . '/config/app.php')['apps'] ?? [];
        $data['serverTime'] = date('H:i');
        $data['serverDate'] = date('d.m.Y');

        $templateFile = BASE_PATH . '/resources/views/' . $template . '.php';
        extract($data, EXTR_SKIP);
        ob_start();
        require $templateFile;
        $content = ob_get_clean();
        $data['content'] = $content;
        extract($data, EXTR_SKIP);
        require BASE_PATH . '/resources/views/layouts/app.php';
    }
}
