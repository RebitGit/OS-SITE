#!/usr/bin/env bash
set -e

echo "🚀 NEXUS OS — Files modes (browse/trash/search) в Desktop-окне"
echo ""

# ============================================================
# 1. AppViewDataService::filesData — читает режим из сессии
# ============================================================
cat > app/Services/AppViewDataService.php <<'PHPEOF'
<?php
declare(strict_types=1);
namespace App\Services;

use App\Core\Database;
use App\Core\Session;
use App\Models\EditorDocument;
use App\Models\GalleryImage;
use App\Models\UserApplication;
use App\Models\UserDesktopState;
use App\Models\UserEvent;
use App\Models\UserFile;
use App\Models\UserNote;
use App\Models\UserNotification;
use App\Models\UserSetting;

final class AppViewDataService
{
    public static function forApp(string $appKey, int $userId): array
    {
        $base = self::baseData($userId);

        return match ($appKey) {
            'files'      => array_merge($base, self::filesData($userId)),
            'terminal'   => array_merge($base, self::terminalData()),
            'editor'     => array_merge($base, self::editorData($userId)),
            'notes'      => array_merge($base, self::notesData($userId)),
            'calculator' => array_merge($base, self::calculatorData()),
            'calendar'   => array_merge($base, self::calendarData($userId)),
            'gallery'    => array_merge($base, self::galleryData($userId)),
            'settings'   => array_merge($base, self::settingsData($userId)),
            'monitor'    => array_merge($base, self::monitorData($userId)),
            'about'      => array_merge($base, self::aboutData()),
            default      => $base,
        };
    }

    private static function baseData(int $userId): array
    {
        return [
            'user'       => \App\Models\User::find($userId),
            'state'      => UserDesktopState::get($userId),
            'settings'   => UserSetting::getByUser($userId),
            'openApps'   => UserApplication::listOpen($userId),
            'notifCount' => UserNotification::unreadCount($userId),
            'apps'       => (require BASE_PATH . '/config/app.php')['apps'] ?? [],
            'serverTime' => date('H:i'),
            'serverDate' => date('d.m.Y'),
        ];
    }

    private static function filesData(int $userId): array
    {
        $mode = $_SESSION['files_mode'] ?? 'browse';
        $folderId = $_SESSION['files_folder_id'] ?? null;
        $searchQuery = $_SESSION['files_search'] ?? '';
        $stats = UserFile::stats($userId);

        if ($mode === 'trash') {
            return [
                'current'     => null,
                'folderId'    => null,
                'items'       => UserFile::trash($userId),
                'breadcrumbs' => [],
                'stats'       => $stats,
                'type'        => 'all',
                'sort'        => 'name_asc',
                'query'       => '',
                'mode'        => 'trash',
            ];
        }

        if ($mode === 'search' && $searchQuery !== '') {
            return [
                'current'     => null,
                'folderId'    => null,
                'items'       => UserFile::search($userId, $searchQuery, 'all'),
                'breadcrumbs' => [],
                'stats'       => $stats,
                'type'        => 'all',
                'sort'        => 'name_asc',
                'query'       => $searchQuery,
                'mode'        => 'search',
            ];
        }

        // Browse
        $root = UserFile::getRoot($userId);
        if ($folderId === null && $root) {
            $folderId = (int) $root['id'];
        }
        $current = $folderId ? UserFile::findForUser((int) $folderId, $userId) : null;
        $items = UserFile::children($userId, $folderId ? (int) $folderId : null);
        return [
            'current'     => $current,
            'folderId'    => $folderId,
            'items'       => $items,
            'breadcrumbs' => $folderId ? UserFile::breadcrumbs($userId, (int) $folderId) : [],
            'stats'       => $stats,
            'type'        => 'all',
            'sort'        => 'name_asc',
            'query'       => '',
            'mode'        => 'browse',
        ];
    }

    private static function terminalData(): array
    {
        return [
            'lastOutput' => $_SESSION['terminal_last_output'] ?? [],
            'history'    => $_SESSION['terminal_history'] ?? [],
        ];
    }

    private static function editorData(int $userId): array
    {
        $tabs = EditorDocument::openTabs($userId);
        $activeTab = !empty($tabs) ? $tabs[0] : null;
        return ['tabs' => $tabs, 'activeTab' => $activeTab];
    }

    private static function notesData(int $userId): array
    {
        return [
            'notes'    => UserNote::listForUser($userId),
            'category' => 'all',
            'search'   => '',
        ];
    }

    private static function calculatorData(): array
    {
        return [
            'history' => $_SESSION['calc_history'] ?? [],
            'expr'    => (string) ($_SESSION['calc_expr'] ?? ''),
            'result'  => $_SESSION['calc_result'] ?? null,
            'error'   => $_SESSION['calc_error'] ?? null,
        ];
    }

    private static function calendarData(int $userId): array
    {
        $year = (int) date('Y');
        $month = (int) date('n');
        $events = UserEvent::forMonth($userId, $year, $month);
        $byDay = [];
        foreach ($events as $ev) {
            $day = (int) date('j', strtotime($ev['starts_at']));
            $byDay[$day][] = $ev;
        }
        return [
            'year'  => $year,
            'month' => $month,
            'byDay' => $byDay,
            'title' => date('F Y', mktime(0, 0, 0, $month, 1, $year)),
        ];
    }

    private static function galleryData(int $userId): array
    {
        return [
            'images'   => GalleryImage::listForUser($userId, 'all', 'date_desc'),
            'category' => 'all',
            'sort'     => 'date_desc',
        ];
    }

    private static function settingsData(int $userId): array
    {
        return ['storage' => StorageService::forUser($userId)];
    }

    private static function monitorData(int $userId): array
    {
        $storage = StorageService::forUser($userId);
        $global = StorageService::globalStats();
        $activity = StorageService::recentActivity(15);
        return [
            'storage'   => $storage,
            'global'    => $global,
            'activity'  => $activity,
            'myNotes'   => UserNote::count($userId),
            'myEvents'  => UserEvent::count($userId),
            'myImages'  => GalleryImage::count($userId),
            'unread'    => UserNotification::unreadCount($userId),
        ];
    }

    private static function aboutData(): array
    {
        return ['version' => (require BASE_PATH . '/config/app.php')['version'] ?? '1.0.0'];
    }
}
PHPEOF

php -l app/Services/AppViewDataService.php

# ============================================================
# 2. DesktopController — добавить методы для режимов Files
# ============================================================
cat > /tmp/methods_add.php <<'PHPEOF'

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
PHPEOF

# Вставить методы перед закрывающей скобкой класса
if ! grep -q "function filesTrash" app/Controllers/DesktopController.php; then
    php -r '
    $f = "app/Controllers/DesktopController.php";
    $c = file_get_contents($f);
    $add = file_get_contents("/tmp/methods_add.php");
    // Заменяем последнюю }
    $c = preg_replace("/\}\s*$/", $add . "\n}\n", $c);
    file_put_contents($f, $c);
    echo "✅ DesktopController::filesTrash и др. добавлены\n";
    '
else
    echo "ℹ️  DesktopController: методы Files уже есть"
fi

php -l app/Controllers/DesktopController.php

# ============================================================
# 3. routes/web.php — добавить маршруты Files modes
# ============================================================
if ! grep -q "desktop/apps/files/trash" routes/web.php; then
    php -r '
    $f = "routes/web.php";
    $c = file_get_contents($f);
    $add = "\n    // Files modes (внутри Desktop)\n"
         . "    \$r->post(\"/desktop/apps/files/trash\",     \"DesktopController@filesTrash\",      [\"auth\", \"csrf\"]);\n"
         . "    \$r->post(\"/desktop/apps/files/browse\",    \"DesktopController@filesBrowse\",     [\"auth\", \"csrf\"]);\n"
         . "    \$r->post(\"/desktop/apps/files/search\",    \"DesktopController@filesSearch\",     [\"auth\", \"csrf\"]);\n"
         . "    \$r->post(\"/desktop/apps/files/open-folder\", \"DesktopController@filesOpenFolder\", [\"auth\", \"csrf\"]);\n";
    $c = preg_replace("/\}\s*$/", $add . "}\n", $c);
    file_put_contents($f, $c);
    echo "✅ routes/web.php обновлён\n";
    '
else
    echo "ℹ️  routes: Files modes уже есть"
fi

php -l routes/web.php

# ============================================================
# 4. files/index.php — кнопки режимов
# ============================================================
# Заменим кнопки «Корзина» и «Все файлы» на POST-формы
if ! grep -q "desktop/apps/files/trash" resources/views/applications/files/index.php; then
    # Заменить ссылку на корзину
    sed -i 's|<a href="/files/trash" class="files__nav-link|<a href="#" onclick="document.getElementById(\x27form-trash\x27).submit(); return false;" class="files__nav-link|' resources/views/applications/files/index.php

    # Вставить скрытую форму для корзины (перед </aside>)
    php -r '
    $f = "resources/views/applications/files/index.php";
    $c = file_get_contents($f);
    $form = "\n    <!-- Скрытая форма: перейти в корзину -->\n"
          . "    <form method=\"POST\" action=\"/desktop/apps/files/trash\" id=\"form-trash\" style=\"display:none;\">\n"
          . "        <?= csrf_field() ?>\n"
          . "    </form>\n"
          . "    <!-- Скрытая форма: вернуться в корень -->\n"
          . "    <form method=\"POST\" action=\"/desktop/apps/files/browse\" id=\"form-browse\" style=\"display:none;\">\n"
          . "        <?= csrf_field() ?>\n"
          . "    </form>\n";
    // Вставить перед </aside>
    $c = str_replace("</aside>", $form . "</aside>", $c);
    file_put_contents($f, $c);
    echo "✅ files/index.php обновлён (формы для режимов)\n";
    '
fi

echo ""
echo "🔍 Проверка PHP-синтаксиса..."
find app config public routes -name "*.php" -exec php -l {} \; | grep -v "No syntax errors" || echo "✅ Все PHP-файлы без ошибок"

echo ""
echo "✅ ГОТОВО! Files modes в Desktop-окне"
echo ""
echo "📋 Что делать:"
echo "  1. Перезапусти сервер: pkill -f 'php -S'; php -S 0.0.0.0:8081 -t public public/router.php"
echo "  2. Открой /desktop"
echo "  3. Кликни Files — увидишь окно Files"
echo "  4. Нажми «Корзина» → окно останется, покажет корзину"
echo "  5. Нажми «Все файлы» → окно останется, покажет корень"
echo ""