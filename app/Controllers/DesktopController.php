<?php
declare(strict_types=1);
namespace App\Controllers;

use App\Core\Request;
use App\Core\Response;
use App\Core\Session;
use App\Core\View;
use App\Models\User;
use App\Models\UserApplication;
use App\Models\UserDesktopState;
use App\Models\UserNotification;
use App\Models\UserSetting;
use App\Services\ActivityLogService;
use App\Services\ApplicationService;
use App\Services\AppViewDataService;

final class DesktopController
{
    public function index(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $user   = User::find($userId);
        $state  = UserDesktopState::get($userId);
        $settings = UserSetting::getByUser($userId);
        $openApps = UserApplication::listOpen($userId);
        $notifCount = UserNotification::unreadCount($userId);

        // Для каждого открытого приложения собираем его данные
        $appDataMap = [];
        foreach ($openApps as $app) {
            $appDataMap[(int) $app['id']] = AppViewDataService::forApp($app['app_key'], $userId);
        }

        $todayNotes = \App\Core\Database::query('SELECT * FROM calendar_notes WHERE user_id = ? AND note_date = ? AND remind = 1', [$userId, date('Y-m-d')])->fetchAll();
        View::render('desktop/index', [
            'todayNotes' => $todayNotes,
            'title'      => 'Desktop',
            'user'       => $user,
            'state'      => $state,
            'settings'   => $settings,
            'openApps'   => $openApps,
            'notifCount' => $notifCount,
            'apps'       => (require BASE_PATH . '/config/app.php')['apps'] ?? [],
            'serverTime' => date('H:i'),
            'serverDate' => date('d.m.Y'),
            'appDataMap' => $appDataMap,
        ], 'app');
    }

    public function toggleStartMenu(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        UserDesktopState::toggleStartMenu($userId);
        Response::redirect('/desktop');
    }

    public function toggleNotifCenter(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        UserDesktopState::toggleNotifCenter($userId);
        Response::redirect('/desktop');
    }

    /** Открыть приложение как окно на рабочем столе. */
    public function openApp(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $appKey = (string) $request->post('app_key', '');
        if ($appKey === 'browser') {
            @exec('DISPLAY=:0 nohup chromium --no-sandbox --new-window https://ya.ru >/tmp/chromium.log 2>&1 &');
            Response::redirect('/desktop');
            return;
        }
        $res = ApplicationService::open($userId, $appKey);
        if (!$res['ok']) {
            \Flash::error('Приложение не найдено');
        }
        Response::redirect('/desktop');
    }

    public function closeApp(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $id = (int) $request->post('id', 0);
        ApplicationService::close($userId, $id);
        Response::redirect('/desktop');
    }

    public function activateApp(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $id = (int) $request->post('id', 0);
        ApplicationService::activate($userId, $id);
        Response::redirect('/desktop');
    }

    public function minimizeApp(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $id = (int) $request->post('id', 0);
        ApplicationService::minimize($userId, $id);
        Response::redirect('/desktop');
    }

    /** Развернуть на весь экран. */
    public function maximizeApp(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $id = (int) $request->post('id', 0);
        $app = UserApplication::find($userId, $id);
        if (!$app) { Response::redirect('/desktop'); }

        // Сохраняем исходные размеры в state_json
        $state = json_decode($app['state_json'] ?? '{}', true) ?: [];
        if (empty($state['maximized'])) {
            $state['restore'] = [
                'w' => (int) $app['size_w'],
                'h' => (int) $app['size_h'],
                'x' => (int) $app['position_x'],
                'y' => (int) $app['position_y'],
            ];
            $state['maximized'] = true;
        }

        \App\Core\Database::execute(
            'UPDATE user_applications SET state_json = ? WHERE id = ? AND user_id = ?',
            [json_encode($state), $id, $userId]
        );
        Response::redirect('/desktop');
    }

    /** Восстановить размеры. */
    public function restoreApp(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $id = (int) $request->post('id', 0);
        $app = UserApplication::find($userId, $id);
        if (!$app) { Response::redirect('/desktop'); }

        $state = json_decode($app['state_json'] ?? '{}', true) ?: [];
        $restore = $state['restore'] ?? ['w' => 900, 'h' => 580, 'x' => 80, 'y' => 80];
        $state['maximized'] = false;
        unset($state['restore']);

        \App\Core\Database::execute(
            'UPDATE user_applications SET state_json = ?, size_w = ?, size_h = ?, position_x = ?, position_y = ? WHERE id = ? AND user_id = ?',
            [json_encode($state), (int) $restore['w'], (int) $restore['h'], (int) $restore['x'], (int) $restore['y'], $id, $userId]
        );
        Response::redirect('/desktop');
    }

    public function lock(Request $request): void
    {
        Session::set('locked', true);
        Response::redirect('/desktop/lock');
    }

    public function lockScreen(Request $request): void
    {
        View::render('desktop/lock', [
            'title' => 'Locked',
            'user'  => User::find((int) Session::get('user_id')),
        ]);
    }

    public function unlock(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $user = User::find($userId);
        $password = (string) $request->post('password', '');

        if (!$user || !password_verify($password, $user['password_hash'])) {
            \Flash::error('Неверный пароль');
            Response::redirect('/desktop/lock');
        }
        Session::forget('locked');
        ActivityLogService::log($userId, 'unlocked', null, null, [], $request->ip);
        Response::redirect('/desktop');
    }

    public function shutdown(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        if ($userId) {
            ActivityLogService::log($userId, 'shutdown', null, null, [], $request->ip);
        }
        Session::destroy();
        View::render('desktop/shutdown', ['title' => 'Shutting down']);
    }

    /** Files: корзина (режим). */
    public function filesTrash(Request $request): void
    {
        $_SESSION['files_mode'] = 'trash';
        $_SESSION['files_folder_id'] = null;
        $_SESSION['files_search'] = '';
        Response::redirect('/desktop');
    }

    /** Files: корень (browse). */
    public function filesBrowse(Request $request): void
    {
        $_SESSION['files_mode'] = 'browse';
        $_SESSION['files_folder_id'] = null;
        $_SESSION['files_search'] = '';
        Response::redirect('/desktop');
    }

    /** Files: поиск. */
    public function filesSearch(Request $request): void
    {
        $_SESSION['files_mode'] = 'search';
        $_SESSION['files_search'] = trim((string) $request->post('q', ''));
        Response::redirect('/desktop');
    }

    /** Files: открыть папку. */
    public function filesOpenFolder(Request $request): void
    {
        $_SESSION['files_mode'] = 'browse';
        $folderId = (int) $request->post('folder_id', 0);
        $_SESSION['files_folder_id'] = $folderId > 0 ? $folderId : null;
        Response::redirect('/desktop');
    }


    /** Закрепить/открепить приложение в Start Menu. */
    public function togglePin(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $appKey = (string) $request->post('app_key', '');
        if ($appKey !== '') {
            \App\Models\UserDesktopSetting::togglePin($userId, $appKey);
        }
        Response::redirect('/desktop');
    }

    /** Поиск по приложениям и файлам (в Start Menu). */
    public function search(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $q = trim((string) $request->post('q', ''));
        $_SESSION['desktop_search'] = $q;

        if ($q !== '') {
            $apps = (require BASE_PATH . '/config/app.php')['apps'] ?? [];
            $found = [];
            foreach ($apps as $key => $meta) {
                if (stripos($meta['name'], $q) !== false || stripos($key, $q) !== false) {
                    $found[] = ['key' => $key, 'name' => $meta['name'], 'icon' => $meta['icon']];
                }
            }
            $_SESSION['desktop_search_results'] = $found;
        } else {
            $_SESSION['desktop_search_results'] = [];
        }
        Response::redirect('/desktop');
    }

    /** Snap-зоны: привязать окно к левой/правой половине. */
    public function snapApp(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $id = (int) $request->post('id', 0);
        $zone = (string) $request->post('zone', 'left');
        $app = UserApplication::find($userId, $id);
        if (!$app) { Response::redirect('/desktop'); }

        // Размеры экрана (предполагаем 1920×1080 - taskbar 56)
        $w = 960; $h = 968;
        $x = 0; $y = 0;

        switch ($zone) {
            case 'left':
                $x = 0; $w = 960;
                break;
            case 'right':
                $x = 960; $w = 960;
                break;
            case 'max':
                $x = 0; $y = 0; $w = 1920; $h = 968;
                break;
            case 'center':
                $x = 480; $w = 960; $h = 700;
                break;
            default:
                $x = 80; $y = 80; $w = 900; $h = 580;
        }

        \App\Core\Database::execute(
            'UPDATE user_applications SET position_x = ?, position_y = ?, size_w = ?, size_h = ? WHERE id = ? AND user_id = ?',
            [$x, $y, $w, $h, $id, $userId]
        );
        Response::redirect('/desktop');
    }

    /** Показать мини-календарь (всплывающая панель у часов). */
    public function showCalendar(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $state = \App\Models\UserDesktopState::get($userId);
        // Тоггл в сессии
        $_SESSION['show_mini_calendar'] = empty($_SESSION['show_mini_calendar']);
        Response::redirect('/desktop');
    }

    /** Закрыть все окна (Show desktop). */
    public function showDesktop(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        \App\Core\Database::execute('UPDATE user_applications SET is_minimized = 1 WHERE user_id = ?', [$userId]);
        Response::redirect('/desktop');
    }


    public function moveApp(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $id = (int) $request->post('id', 0);
        $app = UserApplication::find($userId, $id);
        if (!$app) { Response::redirect('/desktop'); }
        if ($request->post('x') !== null && $request->post('y') !== null) {
            $x = max(0, (int) $request->post('x', 0));
            $y = max(0, (int) $request->post('y', 0));
            \App\Core\Database::execute('UPDATE user_applications SET position_x = ?, position_y = ? WHERE id = ? AND user_id = ?', [$x, $y, $id, $userId]);
            Response::redirect('/desktop');
        }
        $dx = (int) $request->post('dx', 0);
        $dy = (int) $request->post('dy', 0);
        $x = max(0, (int) $app['position_x'] + $dx);
        $y = max(0, (int) $app['position_y'] + $dy);
        \App\Core\Database::execute('UPDATE user_applications SET position_x = ?, position_y = ? WHERE id = ? AND user_id = ?', [$x, $y, $id, $userId]);
        Response::redirect('/desktop');
    }

    /** Начать «перетаскивание» — окно ждёт клика по месту. */
    public function startMove(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $id = (int) $request->post('id', 0);
        $app = UserApplication::find($userId, $id);
        if ($app) {
            $_SESSION['moving_app_id'] = $id;
            \Flash::info('Кликните по рабочему столу, куда переместить окно');
        }
        Response::redirect('/desktop');
    }

    /** Отменить режим перемещения. */
    public function cancelMove(Request $request): void
    {
        unset($_SESSION['moving_app_id']);
        Response::redirect('/desktop');
    }

    /** Разместить окно в координатах клика. */
    public function placeApp(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $id = (int) ($_SESSION['moving_app_id'] ?? 0);
        if (!$id) {
            Response::redirect('/desktop');
        }
        $app = UserApplication::find($userId, $id);
        if (!$app) {
            unset($_SESSION['moving_app_id']);
            Response::redirect('/desktop');
        }
        $x = (int) $request->post('place_x', 0);
        $y = (int) $request->post('place_y', 0);
        // Центрируем окно относительно точки клика
        $x = max(0, $x - (int) ($app['size_w'] / 2));
        $y = max(0, $y - 20);
        \App\Core\Database::execute(
            'UPDATE user_applications SET position_x = ?, position_y = ? WHERE id = ? AND user_id = ?',
            [$x, $y, $id, $userId]
        );
        unset($_SESSION['moving_app_id']);
        \Flash::success('Окно перемещено');
        Response::redirect('/desktop');
    }
}
