#!/usr/bin/env bash
set -e

echo "🪟 NEXUS OS — Windows-подобные функции"
echo ""

# ============================================================
# 1. app/Models/UserDesktopSetting.php — закреплённые приложения
# ============================================================
cat > app/Models/UserDesktopSetting.php <<'PHPEOF'
<?php
declare(strict_types=1);
namespace App\Models;

use App\Core\Database;

final class UserDesktopSetting
{
    public static function get(int $userId): array
    {
        $row = Database::fetchOne('SELECT * FROM user_desktop_state WHERE user_id = ?', [$userId]);
        if (!$row) {
            Database::insert('INSERT IGNORE INTO user_desktop_state (user_id) VALUES (?)', [$userId]);
            $row = Database::fetchOne('SELECT * FROM user_desktop_state WHERE user_id = ?', [$userId]);
        }
        return $row ?: [];
    }

    public static function getPinned(int $userId): array
    {
        $row = Database::fetchOne('SELECT pinned_apps FROM user_desktop_state WHERE user_id = ?', [$userId]);
        $json = $row['pinned_apps'] ?? null;
        if (!$json) return ['files', 'terminal', 'editor', 'calculator'];
        $arr = json_decode($json, true);
        return is_array($arr) ? $arr : [];
    }

    public static function togglePin(int $userId, string $appKey): void
    {
        $pinned = self::getPinned($userId);
        if (in_array($appKey, $pinned, true)) {
            $pinned = array_values(array_filter($pinned, fn($k) => $k !== $appKey));
        } else {
            $pinned[] = $appKey;
        }
        Database::execute(
            'UPDATE user_desktop_state SET pinned_apps = ? WHERE user_id = ?',
            [json_encode($pinned), $userId]
        );
    }

    public static function getRecentFiles(int $userId, int $limit = 10): array
    {
        return Database::fetchAll(
            'SELECT id, name, extension, size_bytes, updated_at
             FROM user_files
             WHERE user_id = ? AND kind = "file" AND is_trashed = 0
             ORDER BY updated_at DESC LIMIT ' . (int) $limit,
            [$userId]
        );
    }
}
PHPEOF

php -l app/Models/UserDesktopSetting.php

# ============================================================
# 2. ALTER TABLE — добавить pinned_apps в user_desktop_state
# ============================================================
mysql -u nexus -pnexus_secret nexus_os 2>/dev/null <<'SQL' || true
ALTER TABLE user_desktop_state ADD COLUMN pinned_apps JSON NULL;
SQL

echo "  ✅ UserDesktopSetting готов"

# ============================================================
# 3. app/Controllers/DesktopController.php — добавить:
#    - pinApp / unpinApp
#    - search
#    - snap (left/right/max/restore)
# ============================================================
cat > /tmp/add_desktop_methods.php <<'PHPEOF'
<?php
$f = 'app/Controllers/DesktopController.php';
$c = file_get_contents($f);

$methods = <<<'METHODS'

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
METHODS;

$c = preg_replace('/\}\s*$/', $methods . "\n}\n", $c);
file_put_contents($f, $c);
echo "✅ DesktopController — добавлены Windows-методы\n";
PHPEOF

php /tmp/add_desktop_methods.php
php -l app/Controllers/DesktopController.php

# ============================================================
# 4. routes/web.php — добавить маршруты
# ============================================================
if ! grep -q "desktop/toggle-pin" routes/web.php; then
    cat > /tmp/add_routes_windows.php <<'PHPEOF'
<?php
$f = 'routes/web.php';
$c = file_get_contents($f);

$needle = "\$r->post('/desktop/apps/restore',         'DesktopController@restoreApp',      ['auth', 'csrf']);";
$replace = $needle . "\n\n    // Windows-like features\n"
    . "    \$r->post('/desktop/toggle-pin',           'DesktopController@togglePin',       ['auth', 'csrf']);\n"
    . "    \$r->post('/desktop/search',               'DesktopController@search',          ['auth', 'csrf']);\n"
    . "    \$r->post('/desktop/apps/snap',            'DesktopController@snapApp',         ['auth', 'csrf']);\n"
    . "    \$r->post('/desktop/show-calendar',         'DesktopController@showCalendar',    ['auth', 'csrf']);\n"
    . "    \$r->post('/desktop/show-desktop',          'DesktopController@showDesktop',     ['auth', 'csrf']);";

$c = str_replace($needle, $replace, $c);
file_put_contents($f, $c);
echo "✅ routes: Windows-функции добавлены\n";
PHPEOF

    php /tmp/add_routes_windows.php
fi

grep -c "desktop/toggle-pin\|desktop/search\|apps/snap" routes/web.php
php -l routes/web.php

# ============================================================
# 5. resources/views/partials/startmenu.php — поиск + закреплённые
# ============================================================
cat > resources/views/partials/startmenu.php <<'PHPEOF'
<?php
$settings = $settings ?? [];
$state = $state ?? [];
$apps = $apps ?? [];
$user = $user ?? null;
$userDisplay = \App\Core\Session::get('user_display') ?: \App\Core\Session::get('user_name') ?: 'User';
$userEmail = \App\Core\Session::get('user_email', '');
$userRole = \App\Core\Session::get('user_role', 'user');
$userId = (int) \App\Core\Session::get('user_id');
$pinned = \App\Models\UserDesktopSetting::getPinned($userId);
$searchQuery = $_SESSION['desktop_search'] ?? '';
$searchResults = $_SESSION['desktop_search_results'] ?? [];
?>
<div class="startmenu">
    <div class="startmenu__header">
        <div class="startmenu__user-avatar">
            <?= strtoupper(mb_substr($userDisplay, 0, 1)) ?>
        </div>
        <div class="startmenu__user-info">
            <div class="startmenu__user-name"><?= e($userDisplay) ?></div>
            <div class="startmenu__user-email"><?= e($userEmail) ?></div>
        </div>
    </div>

    <!-- Поиск -->
    <form method="POST" action="/desktop/search" style="margin-bottom: 16px;">
        <?= csrf_field() ?>
        <input type="text" name="q" value="<?= e($searchQuery) ?>" placeholder="🔍 Поиск приложений..." style="width: 100%; padding: 10px 14px; background: rgba(255,255,255,0.03); border: 1px solid rgba(108,140,255,0.2); border-radius: 10px; color: var(--text-0); font-size: 13px; font-family: inherit; box-sizing: border-box;">
    </form>

    <?php if ($searchQuery !== ''): ?>
        <!-- Результаты поиска -->
        <?php if (empty($searchResults)): ?>
            <div style="padding: 20px; text-align: center; color: var(--text-1); font-size: 12px;">Ничего не найдено</div>
        <?php else: ?>
            <?php foreach ($searchResults as $r): ?>
                <form method="POST" action="/desktop/apps/open" style="margin: 4px 0;">
                    <?= csrf_field() ?>
                    <input type="hidden" name="app_key" value="<?= e($r['key']) ?>">
                    <button type="submit" class="startmenu__app" style="width: 100%; flex-direction: row; justify-content: flex-start; padding: 10px;">
                        <span class="startmenu__app-icon"><?= app_icon($r['icon']) ?></span>
                        <span><?= e($r['name']) ?></span>
                    </button>
                </form>
            <?php endforeach; ?>
        <?php endif; ?>
    <?php else: ?>

        <!-- Закреплённые -->
        <?php if (!empty($pinned)): ?>
            <div class="startmenu__section-title">📌 Закреплённые</div>
            <div class="startmenu__grid" style="margin-bottom: 16px;">
                <?php foreach ($pinned as $pinKey): ?>
                    <?php if (isset($apps[$pinKey])): ?>
                        <form method="POST" action="/desktop/apps/open" class="startmenu__app-form">
                            <?= csrf_field() ?>
                            <input type="hidden" name="app_key" value="<?= e($pinKey) ?>">
                            <button type="submit" class="startmenu__app">
                                <span class="startmenu__app-icon"><?= app_icon($apps[$pinKey]['icon']) ?></span>
                                <span class="startmenu__app-name"><?= e($apps[$pinKey]['name']) ?></span>
                            </button>
                        </form>
                    <?php endif; ?>
                <?php endforeach; ?>
            </div>
        <?php endif; ?>

        <!-- Все приложения -->
        <div class="startmenu__section-title">Все приложения</div>
        <div class="startmenu__grid">
            <?php foreach ($apps as $key => $meta): ?>
                <form method="POST" action="/desktop/apps/open" class="startmenu__app-form" style="position: relative;">
                    <?= csrf_field() ?>
                    <input type="hidden" name="app_key" value="<?= e($key) ?>">
                    <button type="submit" class="startmenu__app">
                        <span class="startmenu__app-icon"><?= app_icon($meta['icon']) ?></span>
                        <span class="startmenu__app-name"><?= e($meta['name']) ?></span>
                    </button>
                </form>
                <form method="POST" action="/desktop/toggle-pin" style="position: absolute; top: 4px; right: 4px; margin: 0;">
                    <?= csrf_field() ?>
                    <input type="hidden" name="app_key" value="<?= e($key) ?>">
                    <button type="submit" title="<?= in_array($key, $pinned, true) ? 'Открепить' : 'Закрепить' ?>" style="background: transparent; border: none; color: <?= in_array($key, $pinned, true) ? '#FFB86B' : '#5A6478' ?>; cursor: pointer; font-size: 14px; padding: 2px;">
                        <?= in_array($key, $pinned, true) ? '📌' : '📍' ?>
                    </button>
                </form>
            <?php endforeach; ?>
        </div>
    <?php endif; ?>

    <div class="startmenu__footer">
        <a href="/settings" class="startmenu__link">⚙ Настройки</a>
        <a href="/profile" class="startmenu__link">👤 Профиль</a>
        <?php if ($userRole === 'admin'): ?>
            <a href="/admin" class="startmenu__link">🛡 Админ</a>
        <?php endif; ?>
    </div>

    <div class="startmenu__power" style="margin-top: 12px; padding-top: 12px; border-top: 1px solid rgba(108,140,255,0.15); display: flex; gap: 6px; flex-wrap: wrap;">
        <form method="POST" action="/desktop/lock" style="margin: 0; flex: 1;">
            <?= csrf_field() ?>
            <button type="submit" class="btn btn--ghost" style="width: 100%; padding: 6px 10px; font-size: 11px;">🔒 Lock</button>
        </form>
        <form method="POST" action="/logout" style="margin: 0; flex: 1;">
            <?= csrf_field() ?>
            <button type="submit" class="btn btn--ghost" style="width: 100%; padding: 6px 10px; font-size: 11px;">🚪 Выйти</button>
        </form>
        <a href="/desktop/shutdown" class="btn btn--ghost" style="flex: 1; padding: 6px 10px; font-size: 11px; color: #FF647C; text-align: center;">⏻ Выкл</a>
    </div>
</div>
PHPEOF

# ============================================================
# 6. resources/views/partials/taskbar.php — часы + Show Desktop
# ============================================================
cat > /tmp/patch_taskbar.php <<'PHPEOF'
<?php
$f = 'resources/views/partials/taskbar.php';
$c = file_get_contents($f);

// Заменить часы на кликабельные (показать мини-календарь)
if (strpos($c, 'show-calendar') === false) {
    $c = str_replace(
        '<div class="taskbar__clock">',
        '<form method="POST" action="/desktop/show-calendar" style="margin:0;"><input type="hidden" name="_csrf" value="<?= csrf_token() ?>"><button type="submit" class="taskbar__clock" style="background:transparent;border:none;cursor:pointer;color:inherit;">',
        $c
    );
    $c = str_replace(
        '<div class="taskbar__time"><?= e($serverTime ?? date(\'H:i\')) ?></div>
            <div class="taskbar__date"><?= e($serverDate ?? date(\'d.m.Y\')) ?></div>
        </div>',
        '<div class="taskbar__time"><?= e($serverTime ?? date(\'H:i\')) ?></div><div class="taskbar__date"><?= e($serverDate ?? date(\'d.m.Y\')) ?></div></button></form>',
        $c
    );
}

// Добавить Show Desktop (справа, перед кнопкой logout)
if (strpos($c, 'show-desktop') === false) {
    $c = str_replace(
        '<form method="POST" action="/logout" class="taskbar__icon-form">',
        '<form method="POST" action="/desktop/show-desktop" class="taskbar__icon-form">' . "\n"
            . '            <?= csrf_field() ?>' . "\n"
            . '            <button type="submit" class="taskbar__icon-btn" title="Show Desktop"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><rect x="3" y="3" width="18" height="18" rx="2"/></svg></button>' . "\n"
            . '        </form>' . "\n"
            . '        <form method="POST" action="/logout" class="taskbar__icon-form">',
        $c
    );
}

file_put_contents($f, $c);
echo "✅ taskbar обновлён (часы кликабельны, Show Desktop)\n";
PHPEOF

php /tmp/patch_taskbar.php
php -l resources/views/partials/taskbar.php

# ============================================================
# 7. resources/views/partials/mini-calendar.php — мини-календарь
# ============================================================
cat > resources/views/partials/mini-calendar.php <<'PHPEOF'
<?php
if (empty($_SESSION['show_mini_calendar'])) return;
$year = (int) date('Y');
$month = (int) date('n');
$firstDay = (int) date('N', mktime(0, 0, 0, $month, 1, $year));
$daysInMonth = (int) date('t', mktime(0, 0, 0, $month, 1, $year));
$today = date('Y-n-j');
?>
<div class="mini-calendar">
    <div class="mini-calendar__header">
        <span><?= date('F Y', mktime(0, 0, 0, $month, 1, $year)) ?></span>
    </div>
    <div class="mini-calendar__grid">
        <?php foreach (['Пн','Вт','Ср','Чт','Пт','Сб','Вс'] as $d): ?>
            <div class="mini-calendar__dow"><?= $d ?></div>
        <?php endforeach; ?>
        <?php for ($i = 1; $i < $firstDay; $i++): ?>
            <div class="mini-calendar__day mini-calendar__day--empty"></div>
        <?php endfor; ?>
        <?php for ($d = 1; $d <= $daysInMonth; $d++): ?>
            <div class="mini-calendar__day <?= "$year-$month-$d" === $today ? 'mini-calendar__day--today' : '' ?>"><?= $d ?></div>
        <?php endfor; ?>
    </div>
</div>
<style>
.mini-calendar {
    position: fixed; bottom: 70px; right: 12px; width: 280px;
    background: rgba(21,30,45,0.98);
    backdrop-filter: blur(28px);
    border: 1px solid rgba(108,140,255,0.25);
    border-radius: 16px;
    padding: 16px;
    z-index: 998;
    box-shadow: var(--shadow-lg);
}
.mini-calendar__header { text-align: center; font-size: 14px; font-weight: 700; margin-bottom: 12px; }
.mini-calendar__grid { display: grid; grid-template-columns: repeat(7, 1fr); gap: 2px; }
.mini-calendar__dow { padding: 4px; text-align: center; font-size: 10px; color: var(--text-1); text-transform: uppercase; }
.mini-calendar__day { padding: 6px 4px; text-align: center; font-size: 12px; border-radius: 6px; }
.mini-calendar__day--empty { }
.mini-calendar__day--today { background: var(--accent); color: #fff; font-weight: 700; }
</style>
PHPEOF

# Подключить в layout
php -r '
$f = "resources/views/layouts/app.php";
$c = file_get_contents($f);
if (strpos($c, "mini-calendar.php") === false) {
    $c = str_replace(
        "<!-- Notification center overlay -->",
        "<?php include BASE_PATH . \x27/resources/views/partials/mini-calendar.php\x27; ?>\n\n    <!-- Notification center overlay -->",
        $c
    );
    file_put_contents($f, $c);
    echo "✅ mini-calendar подключён в layout\n";
}
'

# ============================================================
# 8. resources/views/desktop/index.php — Snap-зоны + контекстное меню
# ============================================================
cat > /tmp/patch_desktop_view.php <<'PHPEOF'
<?php
$f = 'resources/views/desktop/index.php';
$c = file_get_contents($f);

// В заголовок окна добавить кнопки Snap-зон (только для активных окон)
if (strpos($c, 'window__snap') === false) {
    $snapButtons = <<<'SNAP'
                    <form method="POST" action="/desktop/apps/snap" class="window__ctrl-form">
                        <?= csrf_field() ?>
                        <input type="hidden" name="id" value="<?= (int) $app['id'] ?>">
                        <input type="hidden" name="zone" value="left">
                        <button type="submit" class="window__ctrl window__ctrl--snap" title="Слева">◧</button>
                    </form>
                    <form method="POST" action="/desktop/apps/snap" class="window__ctrl-form">
                        <?= csrf_field() ?>
                        <input type="hidden" name="id" value="<?= (int) $app['id'] ?>">
                        <input type="hidden" name="zone" value="right">
                        <button type="submit" class="window__ctrl window__ctrl--snap" title="Справа">◨</button>
                    </form>
SNAP;
    $c = str_replace(
        '<!-- Свернуть -->',
        $snapButtons . "\n                    <!-- Свернуть -->",
        $c
    );
}

file_put_contents($f, $c);
echo "✅ desktop view: Snap-зоны добавлены\n";
PHPEOF

php /tmp/patch_desktop_view.php
php -l resources/views/desktop/index.php

# ============================================================
# 9. CSS — Snap-кнопки + контекстное меню
# ============================================================
cat >> public/assets/css/desktop.css <<'CSSEOF'

/* Snap buttons */
.window__ctrl--snap:hover { background: rgba(108,140,255,0.2); color: #6C8CFF; }

/* Show desktop button */
.taskbar__icon-btn[title="Show Desktop"]:hover { background: rgba(108,140,255,0.2); }

/* Clock button — убрать border */
button.taskbar__clock {
    background: transparent;
    border: none;
    cursor: pointer;
    color: inherit;
    font-family: inherit;
}
button.taskbar__clock:hover { background: rgba(108,140,255,0.1); border-radius: 8px; }
CSSEOF

# ============================================================
# 10. Проверка
# ============================================================
echo ""
echo "🔍 Проверка PHP-синтаксиса..."
find app config public routes -name "*.php" -exec php -l {} \; | grep -v "No syntax errors" || echo "✅ Все PHP-файлы без ошибок"

echo ""
echo "✅ ГОТОВО! Windows-функции добавлены:"
echo ""
echo "  🖱 Snap-зоны — кнопки ◧ и ◨ в заголовке окна"
echo "  🔍 Поиск в Start Menu — поле сверху"
echo "  📌 Закреплённые приложения — кнопка 📍 у каждого"
echo "  🕐 Часы кликабельны — мини-календарь"
echo "  🖥 Show Desktop — кнопка в taskbar (сворачивает все окна)"
echo ""
echo "📋 Что делать:"
echo "  1. Перезапусти сервер: pkill -f 'php -S'; php -S 0.0.0.0:8081 -t public public/router.php"
echo "  2. Открой /desktop → Ctrl+Shift+R"
echo "  3. Кликни Start — увидишь: Поиск, Закреплённые, Все приложения"
echo "  4. Кликни часы — мини-календарь"
echo "  5. Открой окно → кнопки ◧ и ◨ (Snap-зоны)"
echo "  6. Кнопка Show Desktop — свернуть всё"
echo ""