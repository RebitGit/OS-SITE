<?php
declare(strict_types=1);
namespace App\Controllers\Admin;

use App\Core\Request;
use App\Core\Response;
use App\Core\Session;
use App\Models\User;

final class UsersController
{
    public function index(Request $request): void
    {
        $this->render('admin/users', [
            'title' => 'Admin — Users',
            'admin_active' => 'users',
            'users' => User::all(),
        ]);
    }

    public function show(Request $request, string $id): void
    {
        $target = User::find((int) $id);
        if (!$target) { \Flash::error('Пользователь не найден'); Response::redirect('/admin/users'); }
        $this->render('admin/user-view', [
            'title' => 'Admin — User ' . $target['username'],
            'admin_active' => 'users',
            'target' => $target,
        ]);
    }

    public function block(Request $request, string $id): void
    {
        $adminId = (int) Session::get('user_id');
        if ((int) $id === $adminId) { \Flash::error('Нельзя заблокировать себя'); Response::redirect('/admin/users'); }
        User::block((int) $id);
        \Flash::success('Пользователь заблокирован');
        Response::redirect('/admin/users');
    }

    public function unblock(Request $request, string $id): void
    {
        User::unblock((int) $id);
        \Flash::success('Пользователь разблокирован');
        Response::redirect('/admin/users');
    }

    public function changeRole(Request $request, string $id): void
    {
        $role = (string) $request->post('role', 'user');
        if (!in_array($role, ['user','admin'], true)) $role = 'user';
        User::changeRole((int) $id, $role);
        \Flash::success('Роль изменена: ' . $role);
        Response::redirect('/admin/users');
    }

    private function render(string $template, array $data): void
    {
        $data['user'] = User::find((int) Session::get('user_id'));
        extract($data, EXTR_SKIP);
        ob_start();
        require BASE_PATH . '/resources/views/' . $template . '.php';
        $content = ob_get_clean();
        $data['content'] = $content;
        extract($data, EXTR_SKIP);
        require BASE_PATH . '/resources/views/layouts/admin.php';
    }
}
