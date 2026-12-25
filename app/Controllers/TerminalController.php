<?php
declare(strict_types=1);
namespace App\Controllers;

use App\Core\Request;
use App\Core\Response;
use App\Core\Session;
use App\Services\TerminalService;

final class TerminalController
{
    public function index(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $data = $this->buildViewData($userId);
        $data['title'] = 'Terminal';
        $data['history'] = $_SESSION['terminal_history'] ?? [];
        $data['lastOutput'] = $_SESSION['terminal_last_output'] ?? [];

        $this->render('applications/terminal/index', $data);
    }

    public function execute(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $input = (string) $request->post('command', '');
        $output = TerminalService::execute($userId, $input, '/');

        $history = $_SESSION['terminal_history'] ?? [];
        if (trim($input) !== '') {
            $history[] = $input;
            if (count($history) > 100) $history = array_slice($history, -100);
            $_SESSION['terminal_history'] = $history;
        }
        $_SESSION['terminal_last_output'] = $output;

        app_redirect($request, '/terminal');
    }

    public function clear(Request $request): void
    {
        $_SESSION['terminal_last_output'] = [['type' => 'clear', 'text' => '']];
        app_redirect($request, '/terminal');
    }

    private function buildViewData(int $userId): array
    {
        return [
            'user'       => \App\Models\User::find($userId),
            'state'      => \App\Models\UserDesktopState::get($userId),
            'settings'   => \App\Models\UserSetting::getByUser($userId),
            'openApps'   => \App\Models\UserApplication::listOpen($userId),
            'notifCount' => \App\Models\UserNotification::unreadCount($userId),
            'apps'       => (require BASE_PATH . '/config/app.php')['apps'] ?? [],
            'serverTime' => date('H:i'),
            'serverDate' => date('d.m.Y'),
        ];
    }

    private function render(string $template, array $data): void
    {
        $templateFile = BASE_PATH . '/resources/views/' . $template . '.php';
        if (!is_file($templateFile)) {
            throw new \RuntimeException("View not found: $template");
        }
        extract($data, EXTR_SKIP);
        ob_start();
        require $templateFile;
        $content = ob_get_clean();
        $data['content'] = $content;
        extract($data, EXTR_SKIP);
        require BASE_PATH . '/resources/views/layouts/app.php';
    }
}
