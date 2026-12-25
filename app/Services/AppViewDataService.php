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
        $mode = $_SESSION['notes_mode'] ?? 'list';
        $editId = $_SESSION['notes_edit_id'] ?? null;
        $note = null;
        if ($mode === 'edit' && $editId) {
            $note = UserNote::findForUser($userId, (int) $editId);
        }
        return [
            'notes'    => UserNote::listForUser($userId),
            'category' => $_SESSION['notes_category'] ?? 'all',
            'search'   => $_SESSION['notes_search'] ?? '',
            'mode'     => $mode,
            'note'     => $note,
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
        $section = $_SESSION['settings_section'] ?? 'appearance';
        $sessions = [];
        $logins = [];
        if ($section === 'security') {
            $sessions = \App\Models\UserSession::listForUser($userId);
            $logins = \App\Core\Database::fetchAll(
                'SELECT * FROM user_login_history WHERE user_id = ? ORDER BY created_at DESC LIMIT 20',
                [$userId]
            );
        }
        return [
            'storage'    => StorageService::forUser($userId),
            'section'    => $section,
            'sessions'   => $sessions,
            'logins'     => $logins,
            'currentSid' => session_id(),
        ];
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
