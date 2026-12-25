<?php
declare(strict_types=1);
namespace App\Controllers;

use App\Core\Request;
use App\Core\Response;
use App\Core\Session;
use App\Models\UserNote;

final class NotesController
{
    public function index(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $category = $request->query('category') ?: ($_SESSION['notes_category'] ?? 'all');
        $search = trim((string) $request->query('q', '')) ?: ($_SESSION['notes_search'] ?? '');

        $notes = UserNote::listForUser($userId, $category, $search ?: null);

        $this->render('applications/notes/index', [
            'title'    => 'Notes',
            'notes'    => $notes,
            'category' => $category,
            'search'   => $search,
            'mode'     => 'list',
            'note'     => null,
        ]);
    }

    public function createForm(Request $request): void
    {
        $_SESSION['notes_mode'] = 'create';
        $_SESSION['notes_edit_id'] = null;
        Response::redirect('/desktop');
    }

    public function store(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        UserNote::create($userId, [
            'title'      => (string) $request->post('title', ''),
            'body'       => (string) $request->post('body', ''),
            'category'   => (string) $request->post('category', 'general'),
            'color'      => (string) $request->post('color', '#6C8CFF'),
            'is_pinned'  => (bool) $request->post('is_pinned', false),
        ]);
        $_SESSION['notes_mode'] = 'list';
        $_SESSION['notes_edit_id'] = null;
        \Flash::success('Заметка создана');
        Response::redirect('/desktop');
    }

    public function edit(Request $request, string $id): void
    {
        $_SESSION['notes_mode'] = 'edit';
        $_SESSION['notes_edit_id'] = (int) $id;
        Response::redirect('/desktop');
    }

    public function update(Request $request, string $id): void
    {
        $userId = (int) Session::get('user_id');
        UserNote::update($userId, (int) $id, [
            'title'      => (string) $request->post('title', ''),
            'body'       => (string) $request->post('body', ''),
            'category'   => (string) $request->post('category', 'general'),
            'color'      => (string) $request->post('color', '#6C8CFF'),
            'is_pinned'  => (bool) $request->post('is_pinned', false),
        ]);
        $_SESSION['notes_mode'] = 'list';
        $_SESSION['notes_edit_id'] = null;
        \Flash::success('Заметка обновлена');
        Response::redirect('/desktop');
    }

    public function delete(Request $request, string $id): void
    {
        $userId = (int) Session::get('user_id');
        UserNote::delete($userId, (int) $id);
        \Flash::success('Заметка удалена');
        Response::redirect('/desktop');
    }

    public function togglePin(Request $request, string $id): void
    {
        $userId = (int) Session::get('user_id');
        UserNote::togglePin($userId, (int) $id);
        Response::redirect('/desktop');
    }

    public function openCreate(Request $request): void
    {
        $_SESSION['notes_mode'] = 'create';
        $_SESSION['notes_edit_id'] = null;
        Response::redirect('/desktop');
    }

    public function openEdit(Request $request): void
    {
        $_SESSION['notes_mode'] = 'edit';
        $_SESSION['notes_edit_id'] = (int) $request->post('id', 0);
        Response::redirect('/desktop');
    }

    public function openList(Request $request): void
    {
        $_SESSION['notes_mode'] = 'list';
        $_SESSION['notes_edit_id'] = null;
        Response::redirect('/desktop');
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
