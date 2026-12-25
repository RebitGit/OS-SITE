<?php
declare(strict_types=1);
namespace App\Controllers;

use App\Core\Request;
use App\Core\Response;
use App\Core\Session;
use App\Models\GalleryImage;

final class GalleryController
{
    public function index(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $category = $request->query('cat') ?: 'all';
        $sort = $request->query('sort') ?: 'date_desc';
        $images = GalleryImage::listForUser($userId, $category, $sort);
        $this->render('applications/gallery/index', [
            'title' => 'Gallery',
            'images' => $images,
            'category' => $category,
            'sort' => $sort,
        ]);
    }

    public function view(Request $request, string $id): void
    {
        $userId = (int) Session::get('user_id');
        $img = GalleryImage::findForUser($userId, (int) $id);
        if (!$img) { \Flash::error('Изображение не найдено'); Response::redirect('/gallery'); }
        $this->render('applications/gallery/view', [
            'title' => $img['title'] ?: $img['original_name'],
            'image' => $img,
        ]);
    }

    public function serve(Request $request, string $id): void
    {
        $userId = (int) Session::get('user_id');
        $img = GalleryImage::findForUser($userId, (int) $id);
        if (!$img) { http_response_code(404); exit; }

        $dir = BASE_PATH . '/storage/gallery/' . $userId . '/';
        $storage = $img['storage_name'];
        $extMap = ['image/png' => 'png', 'image/jpeg' => 'jpg', 'image/gif' => 'gif', 'image/webp' => 'webp'];
        $ext = $extMap[$img['mime_type']] ?? 'bin';

        // Ищем файл: с расширением, без расширения, любой с этим префиксом
        $candidates = [
            $dir . $storage . '.' . $ext,
            $dir . $storage,
        ];
        $path = null;
        foreach ($candidates as $cand) {
            if (is_file($cand)) { $path = $cand; break; }
        }
        if (!$path && is_dir($dir)) {
            $files = glob($dir . $storage . '.*');
            if (!empty($files)) { $path = $files[0]; }
        }
        if (!$path) { error_log("[Gallery] not found: " . $storage); http_response_code(404); exit; }

        // Очистка буфера — важно!
        while (ob_get_level() > 0) { ob_end_clean(); }

        header('Content-Type: ' . $img['mime_type']);
        header('Content-Length: ' . filesize($path));
        header('Cache-Control: private, max-age=3600');
        header('X-Content-Type-Options: nosniff');
        readfile($path);
        exit;
    }

    public function upload(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $file = $request->file('image');
        if (!$file || $file['error'] !== UPLOAD_ERR_OK) {
            \Flash::error('Файл не выбран');
            Response::redirect('/desktop');
        }
        $security = require BASE_PATH . '/config/security.php';
        $cfg = $security['upload'];
        if ($file['size'] > $cfg['max_size_mb'] * 1024 * 1024) {
            \Flash::error('Файл слишком большой');
            Response::redirect('/desktop');
        }
        $finfo = new \finfo(FILEINFO_MIME_TYPE);
        $mime = $finfo->file($file['tmp_name']) ?: '';
        if (!in_array($mime, $cfg['allowed_image_mime'], true)) {
            \Flash::error('Только PNG/JPG/GIF/WebP');
            Response::redirect('/desktop');
        }
        $extMap = ['image/png' => 'png', 'image/jpeg' => 'jpg', 'image/gif' => 'gif', 'image/webp' => 'webp'];
        $ext = $extMap[$mime] ?? 'bin';
        $storageName = \Str::uuid4();
        $dir = BASE_PATH . '/storage/gallery/' . $userId;
        if (!is_dir($dir)) @mkdir($dir, 0775, true);
        $dest = $dir . '/' . $storageName . '.' . $ext;
        if (!move_uploaded_file($file['tmp_name'], $dest)) {
            \Flash::error('Ошибка сохранения');
            Response::redirect('/desktop');
        }
        $dim = @getimagesize($dest);
        GalleryImage::create($userId, [
            'title' => (string) $request->post('title', pathinfo($file['name'], PATHINFO_FILENAME)),
            'description' => (string) $request->post('description', ''),
            'category' => (string) $request->post('category', 'general'),
            'original_name' => $file['name'],
            'storage_name' => $storageName,
            'mime_type' => $mime,
            'size_bytes' => filesize($dest),
            'width' => $dim[0] ?? null,
            'height' => $dim[1] ?? null,
        ]);
        \Flash::success('Изображение загружено');
        Response::redirect('/desktop');
    }

    public function delete(Request $request, string $id): void
    {
        $userId = (int) Session::get('user_id');
        $storageName = GalleryImage::delete($userId, (int) $id);
        if ($storageName) {
            $dir = BASE_PATH . '/storage/gallery/' . $userId . '/';
            foreach (['png','jpg','gif','webp','bin',''] as $ext) {
                $path = $dir . $storageName . ($ext ? '.' . $ext : '');
                if (is_file($path)) @unlink($path);
            }
        }
        \Flash::success('Изображение удалено');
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
