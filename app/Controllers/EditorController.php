<?php
declare(strict_types=1);
namespace App\Controllers;

use App\Core\Request;
use App\Core\Response;
use App\Core\Session;
use App\Models\EditorDocument;
use App\Models\UserFile;
use App\Services\FileSystemService;

final class EditorController
{
    public function index(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $tabs = EditorDocument::openTabs($userId);
        $activeTabId = (int) $request->query('tab', 0);
        $activeTab = null;
        foreach ($tabs as $t) {
            if ((int) $t['id'] === $activeTabId) { $activeTab = $t; break; }
        }
        if (!$activeTab && !empty($tabs)) {
            $activeTab = $tabs[0];
        }

        $availableFiles = EditorDocument::listAvailableFiles($userId);

        $fullscreen = !empty($request->query('fullscreen'));
        $this->render('applications/editor/index', [
            'fullscreen' => $fullscreen,
            'title'          => 'Editor',
            'tabs'           => $tabs,
            'activeTab'      => $activeTab,
            'availableFiles' => $availableFiles,
        ]);
    }

    public function open(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $fileId = (int) $request->post('file_id', 0);

        if ($fileId > 0) {
            $file = UserFile::findForUser($fileId, $userId);
            if ($file && $file['kind'] === 'file') {
                $content = '';
                try { $content = FileSystemService::read($userId, $file); } catch (\Throwable $e) {}
                $tabId = EditorDocument::openFromFile($userId, $file, $content);
                app_redirect($request, '/editor?tab=' . $tabId);
            }
        }
        $tabId = EditorDocument::createNew($userId);
        app_redirect($request, '/editor?tab=' . $tabId);
    }

    public function save(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $id = (int) $request->post('id', 0);
        $content = (string) $request->post('content', '');
        EditorDocument::save($userId, $id, $content);
        \Flash::success('Сохранено');
        app_redirect($request, '/editor?tab=' . $id);
    }

    public function rename(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $id = (int) $request->post('id', 0);
        $title = (string) $request->post('title', '');
        EditorDocument::rename($userId, $id, $title);
        \Flash::success('Переименовано: ' . $title);
        app_redirect($request, '/editor?tab=' . $id);
    }

    public function saveAs(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $id = (int) $request->post('id', 0);
        $title = (string) $request->post('title', 'Untitled.txt');
        $content = (string) $request->post('content', '');
        $fileId = EditorDocument::saveAs($userId, $id, $title, $content);
        if ($fileId) {
            \Flash::success('Сохранено как новый файл: ' . $title);
        } else {
            \Flash::error('Не удалось сохранить');
        }
        app_redirect($request, '/editor?tab=' . $id);
    }

    public function closeTab(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $id = (int) $request->post('id', 0);
        EditorDocument::closeTab($userId, $id);
        app_redirect($request, '/editor');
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

    /** Переключить полноэкранный режим редактора. */
    public function fullscreen(Request $request): void
    {
        $id = (int) $request->post('id', 0);
        $_SESSION['editor_fullscreen'] = !empty($_SESSION['editor_fullscreen']) ? false : true;
        app_redirect($request, '/editor?tab=' . $id . '&fullscreen=1');
    }
}
