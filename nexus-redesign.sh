#!/usr/bin/env bash
set -e

echo "🎨 NEXUS OS — Премиальный редизайн (glassmorphism + неон + виджеты)"
echo ""

# ============================================================
# 1. public/assets/css/nexus.css — единый стиль-фреймворк
# ============================================================
mkdir -p public/assets/css

cat > public/assets/css/nexus.css <<'CSSEOF'
/* ============================================================
   NEXUS OS — Design System (glassmorphism + neon)
   ============================================================ */
:root {
    /* Палитра */
    --bg-0: #05070D;
    --bg-1: #0A0F1A;
    --bg-2: #101622;
    --bg-3: #151E2D;
    --glass-bg: rgba(21, 30, 45, 0.65);
    --glass-bg-hover: rgba(30, 40, 60, 0.8);
    --glass-border: rgba(108, 140, 255, 0.25);
    --glass-border-strong: rgba(108, 140, 255, 0.5);
    --glass-blur: 24px;

    --accent: #6C8CFF;
    --accent-2: #9B7CFF;
    --neon: #6C8CFF;
    --neon-2: #9B7CFF;
    --cyan: #45D6A0;
    --pink: #FF647C;

    --text-0: #F1F4FC;
    --text-1: #8995AA;
    --text-2: #5A6478;

    --shadow-sm: 0 2px 8px rgba(0,0,0,0.25);
    --shadow-md: 0 8px 24px rgba(0,0,0,0.4);
    --shadow-lg: 0 20px 60px rgba(0,0,0,0.6);
    --neon-glow: 0 0 24px rgba(108, 140, 255, 0.4);
    --neon-glow-strong: 0 0 40px rgba(108, 140, 255, 0.6);

    --radius-sm: 8px;
    --radius-md: 12px;
    --radius-lg: 16px;
    --radius-xl: 20px;
    --radius-2xl: 24px;

    --font: 'Inter', system-ui, -apple-system, 'Segoe UI', Roboto, sans-serif;
    --font-mono: 'JetBrains Mono', 'Fira Code', Consolas, monospace;
}

/* ============================================================
   Glass card (базовый компонент)
   ============================================================ */
.glass {
    background: var(--glass-bg);
    backdrop-filter: blur(var(--glass-blur));
    -webkit-backdrop-filter: blur(var(--glass-blur));
    border: 1px solid var(--glass-border);
    border-radius: var(--radius-lg);
    box-shadow: var(--shadow-md), inset 0 1px 0 rgba(255,255,255,0.05);
}

.glass--strong {
    border-color: var(--glass-border-strong);
    box-shadow: var(--shadow-lg), var(--neon-glow), inset 0 1px 0 rgba(255,255,255,0.08);
}

.glass--hover {
    transition: all 0.2s ease;
}
.glass--hover:hover {
    background: var(--glass-bg-hover);
    border-color: var(--glass-border-strong);
    box-shadow: var(--shadow-lg), var(--neon-glow), inset 0 1px 0 rgba(255,255,255,0.08);
    transform: translateY(-2px);
}

/* ============================================================
   Neon buttons
   ============================================================ */
.btn-neon {
    display: inline-flex;
    align-items: center;
    justify-content: center;
    gap: 8px;
    padding: 10px 20px;
    background: linear-gradient(135deg, var(--accent), var(--accent-2));
    border: none;
    border-radius: var(--radius-md);
    color: #fff;
    font-size: 13px;
    font-weight: 600;
    cursor: pointer;
    transition: all 0.2s ease;
    box-shadow: 0 6px 20px rgba(108, 140, 255, 0.4);
}
.btn-neon:hover {
    transform: translateY(-2px);
    box-shadow: 0 10px 28px rgba(108, 140, 255, 0.6), var(--neon-glow);
}
.btn-neon:active { transform: translateY(0); }

/* ============================================================
   Glow text
   ============================================================ */
.glow-text {
    background: linear-gradient(135deg, var(--accent), var(--accent-2), var(--cyan));
    -webkit-background-clip: text;
    background-clip: text;
    color: transparent;
    text-shadow: 0 0 24px rgba(108, 140, 255, 0.4);
}

/* ============================================================
   Desktop + Wallpaper (premium)
   ============================================================ */
.os-wallpaper {
    position: fixed;
    inset: 0;
    z-index: 0;
    background:
        radial-gradient(ellipse 60% 50% at 20% 30%, rgba(108,140,255,0.5) 0%, transparent 70%),
        radial-gradient(ellipse 50% 60% at 80% 70%, rgba(155,124,255,0.45) 0%, transparent 70%),
        radial-gradient(ellipse 40% 40% at 50% 50%, rgba(69,214,160,0.15) 0%, transparent 70%),
        linear-gradient(135deg, #0A0F1A 0%, #05070D 60%, #101622 100%);
    animation: wallpaper-drift 30s ease-in-out infinite;
}
@keyframes wallpaper-drift {
    0%, 100% { filter: hue-rotate(0deg) brightness(1); }
    50% { filter: hue-rotate(20deg) brightness(1.1); }
}

/* ============================================================
   Widgets (на рабочем столе)
   ============================================================ */
.widgets {
    position: absolute;
    top: 24px;
    right: 24px;
    display: grid;
    grid-template-columns: repeat(2, 240px);
    gap: 12px;
    z-index: 2;
}
.widget {
    padding: 16px;
    background: var(--glass-bg);
    backdrop-filter: blur(var(--glass-blur));
    -webkit-backdrop-filter: blur(var(--glass-blur));
    border: 1px solid var(--glass-border);
    border-radius: var(--radius-lg);
    box-shadow: var(--shadow-md), inset 0 1px 0 rgba(255,255,255,0.05);
    transition: all 0.2s;
}
.widget:hover {
    border-color: var(--glass-border-strong);
    box-shadow: var(--shadow-lg), var(--neon-glow);
    transform: translateY(-2px);
}
.widget__header {
    display: flex;
    justify-content: space-between;
    align-items: center;
    margin-bottom: 12px;
    font-size: 11px;
    text-transform: uppercase;
    letter-spacing: 0.08em;
    color: var(--text-1);
    font-weight: 600;
}
.widget__title { display: flex; align-items: center; gap: 6px; }
.widget__body { }
.widget__big {
    font-size: 32px;
    font-weight: 800;
    font-family: var(--font-mono);
    letter-spacing: -0.02em;
    background: linear-gradient(135deg, var(--text-0), var(--accent));
    -webkit-background-clip: text;
    background-clip: text;
    color: transparent;
}
.widget__sub { font-size: 12px; color: var(--text-1); margin-top: 4px; }
.widget__progress {
    height: 6px;
    background: rgba(108,140,255,0.15);
    border-radius: 3px;
    overflow: hidden;
    margin-top: 8px;
}
.widget__progress-fill {
    height: 100%;
    background: linear-gradient(90deg, var(--accent), var(--accent-2));
    border-radius: 3px;
    transition: width 0.3s;
}
.widget--calendar .widget__day { font-size: 36px; font-weight: 800; }
.widget--clock .widget__big { font-size: 42px; }

/* ============================================================
   Desktop icons (premium)
   ============================================================ */
.desktop__icons {
    display: grid;
    grid-template-columns: repeat(auto-fill, 88px);
    grid-auto-rows: 96px;
    gap: 4px;
    max-height: calc(100vh - 100px);
    align-content: start;
}
.desktop-icon__btn {
    padding: 10px 6px;
    border-radius: var(--radius-md);
    transition: all 0.2s ease;
}
.desktop-icon__btn:hover {
    background: rgba(108,140,255,0.15);
    backdrop-filter: blur(12px);
    border: 1px solid rgba(108,140,255,0.35);
    box-shadow: var(--neon-glow);
    transform: translateY(-2px);
}
.desktop-icon__glyph {
    width: 44px;
    height: 44px;
    border-radius: 12px;
    background: linear-gradient(135deg, rgba(108,140,255,0.25), rgba(155,124,255,0.25));
    border: 1px solid rgba(108,140,255,0.4);
}
.desktop-icon__btn:hover .desktop-icon__glyph {
    background: linear-gradient(135deg, var(--accent), var(--accent-2));
    box-shadow: 0 6px 20px rgba(108,140,255,0.5), var(--neon-glow);
}

/* ============================================================
   Taskbar (premium)
   ============================================================ */
.taskbar {
    background: rgba(10, 15, 26, 0.75);
    backdrop-filter: blur(28px);
    -webkit-backdrop-filter: blur(28px);
    border-top: 1px solid rgba(108,140,255,0.25);
    box-shadow: 0 -8px 32px rgba(0,0,0,0.5), inset 0 1px 0 rgba(255,255,255,0.05);
}
.taskbar__start {
    background: linear-gradient(135deg, rgba(108,140,255,0.15), rgba(155,124,255,0.15));
    border-color: rgba(108,140,255,0.4);
}
.taskbar__start:hover {
    box-shadow: var(--neon-glow);
}
.taskbar__app {
    background: rgba(108,140,255,0.06);
    border: 1px solid transparent;
}
.taskbar__app:hover {
    background: rgba(108,140,255,0.15);
    border-color: rgba(108,140,255,0.35);
}
.taskbar__app.is-active {
    background: rgba(108,140,255,0.22);
    border-color: rgba(108,140,255,0.5);
    box-shadow: var(--neon-glow);
}

/* ============================================================
   Windows (premium)
   ============================================================ */
.window {
    background: rgba(21, 30, 45, 0.85);
    backdrop-filter: blur(var(--glass-blur));
    -webkit-backdrop-filter: blur(var(--glass-blur));
    border: 1px solid rgba(108,140,255,0.25);
    border-radius: var(--radius-lg);
    box-shadow: var(--shadow-lg), inset 0 1px 0 rgba(255,255,255,0.06);
}
.window--active {
    border-color: rgba(108,140,255,0.55);
    box-shadow: var(--shadow-lg), var(--neon-glow), 0 0 0 1px rgba(108,140,255,0.2), inset 0 1px 0 rgba(255,255,255,0.08);
}
.window__titlebar {
    background: rgba(10, 15, 26, 0.7);
    border-bottom: 1px solid rgba(108,140,255,0.2);
}

/* ============================================================
   Start Menu (premium)
   ============================================================ */
.startmenu {
    background: rgba(10, 15, 26, 0.92);
    backdrop-filter: blur(32px);
    -webkit-backdrop-filter: blur(32px);
    border: 1px solid rgba(108,140,255,0.3);
    border-radius: var(--radius-2xl);
    box-shadow: var(--shadow-lg), var(--neon-glow);
}
.startmenu__app {
    background: rgba(108,140,255,0.06);
    border: 1px solid transparent;
}
.startmenu__app:hover {
    background: rgba(108,140,255,0.18);
    border-color: rgba(108,140,255,0.4);
    box-shadow: var(--neon-glow);
    transform: translateY(-2px);
}

/* ============================================================
   Notifications
   ============================================================ */
.notif-center {
    background: rgba(10, 15, 26, 0.92);
    backdrop-filter: blur(32px);
    border: 1px solid rgba(108,140,255,0.3);
    border-radius: var(--radius-2xl);
    box-shadow: var(--shadow-lg), var(--neon-glow);
}

/* ============================================================
   Scrollbar (premium)
   ============================================================ */
::-webkit-scrollbar { width: 8px; height: 8px; }
::-webkit-scrollbar-track { background: rgba(108,140,255,0.05); border-radius: 4px; }
::-webkit-scrollbar-thumb { background: rgba(108,140,255,0.25); border-radius: 4px; }
::-webkit-scrollbar-thumb:hover { background: rgba(108,140,255,0.4); }

/* ============================================================
   Utility
   ============================================================ */
.text-glow { text-shadow: 0 0 20px rgba(108,140,255,0.6); }
.border-glow { box-shadow: var(--neon-glow); }
.hide-scrollbar::-webkit-scrollbar { display: none; }
CSSEOF

echo "  ✅ nexus.css создан"

# ============================================================
# 2. Подключить nexus.css в layout
# ============================================================
if ! grep -q "nexus.css" resources/views/layouts/app.php; then
    sed -i 's|<link rel="stylesheet" href="/assets/css/base.css?v=3">|<link rel="stylesheet" href="/assets/css/base.css?v=3">\n    <link rel="stylesheet" href="/assets/css/nexus.css?v=1">|' resources/views/layouts/app.php
    echo "  ✅ nexus.css подключён в layout"
fi

grep "nexus.css" resources/views/layouts/app.php

# ============================================================
# 3. Виджеты на рабочем столе — partials/widgets.php
# ============================================================
cat > resources/views/partials/widgets.php <<'PHPEOF'
<?php
$userId = (int) \App\Core\Session::get('user_id');
$now = time();
$hour = (int) date('H', $now);
$dayNames = ['Вс', 'Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб'];
$monthNames = ['Янв', 'Фев', 'Мар', 'Апр', 'Май', 'Июн', 'Июл', 'Авг', 'Сен', 'Окт', 'Ноя', 'Дек'];
$dayName = $dayNames[(int) date('w', $now)];
$monthName = $monthNames[(int) date('n', $now) - 1];

$storage = \App\Services\StorageService::forUser($userId);
$stats = \App\Models\UserFile::stats($userId);
$notesCount = \App\Models\UserNote::count($userId);
$eventsCount = \App\Models\UserEvent::count($userId);
$unread = \App\Models\UserNotification::unreadCount($userId);
?>
<div class="widgets">
    <!-- CLOCK -->
    <div class="widget widget--clock">
        <div class="widget__header">
            <span class="widget__title">🕐 Часы</span>
        </div>
        <div class="widget__body">
            <div class="widget__big"><?= date('H:i') ?></div>
            <div class="widget__sub"><?= $dayName ?>, <?= date('d') ?> <?= $monthName ?> <?= date('Y') ?></div>
        </div>
    </div>

    <!-- CALENDAR -->
    <div class="widget widget--calendar">
        <div class="widget__header">
            <span class="widget__title">📅 Календарь</span>
        </div>
        <div class="widget__body">
            <div class="widget__day"><?= date('d') ?></div>
            <div class="widget__sub"><?= $monthName ?> <?= date('Y') ?> · событий: <?= (int) $eventsCount ?></div>
        </div>
    </div>

    <!-- SYSTEM MONITOR -->
    <div class="widget widget--sysmon">
        <div class="widget__header">
            <span class="widget__title">📊 Система</span>
        </div>
        <div class="widget__body">
            <div style="font-size: 13px; line-height: 1.8;">
                <div style="display:flex;justify-content:space-between;"><span style="color:var(--text-1);">Файлов</span><strong><?= (int) $stats['files'] ?></strong></div>
                <div style="display:flex;justify-content:space-between;"><span style="color:var(--text-1);">Папок</span><strong><?= (int) $stats['folders'] ?></strong></div>
                <div style="display:flex;justify-content:space-between;"><span style="color:var(--text-1);">Заметок</span><strong><?= (int) $notesCount ?></strong></div>
                <div style="display:flex;justify-content:space-between;"><span style="color:var(--text-1);">Уведомл.</span><strong><?= (int) $unread ?></strong></div>
            </div>
        </div>
    </div>

    <!-- STORAGE -->
    <div class="widget widget--storage">
        <div class="widget__header">
            <span class="widget__title">💾 Хранилище</span>
        </div>
        <div class="widget__body">
            <div class="widget__big" style="font-size: 22px;"><?= number_format($storage['used_bytes'] / 1024, 1) ?> КБ</div>
            <div class="widget__sub">из <?= number_format($storage['limit_bytes'] / 1048576) ?> МБ</div>
            <div class="widget__progress"><div class="widget__progress-fill" style="width: <?= min(100, (float) $storage['percent_used']) ?>%"></div></div>
        </div>
    </div>
</div>
PHPEOF

# Подключить виджеты в desktop/index.php
if ! grep -q "partials/widgets.php" resources/views/desktop/index.php; then
    php -r '
    $f = "resources/views/desktop/index.php";
    $c = file_get_contents($f);
    $c = str_replace(
        "<div class=\"desktop__icons\">",
        "<?php include BASE_PATH . \x27/resources/views/partials/widgets.php\x27; ?>\n    <div class=\"desktop__icons\">",
        $c
    );
    file_put_contents($f, $c);
    echo "  ✅ widgets подключены в desktop\n";
    '
fi

php -l resources/views/desktop/index.php

# ============================================================
# 4. Контекстное меню (CSS + HTML)
# ============================================================
cat > resources/views/partials/context-menu.php <<'PHPEOF'
<?php
// Простое контекстное меню (без JS — через details/summary)
?>
<details class="ctxmenu">
    <summary class="ctxmenu__trigger" title="Меню рабочего стола">⋯</summary>
    <div class="ctxmenu__list">
        <form method="POST" action="/desktop/apps/open" style="margin:0;">
            <?= csrf_field() ?>
            <input type="hidden" name="app_key" value="files">
            <button type="submit" class="ctxmenu__item">📁 Открыть файлы</button>
        </form>
        <form method="POST" action="/desktop/apps/open" style="margin:0;">
            <?= csrf_field() ?>
            <input type="hidden" name="app_key" value="terminal">
            <button type="submit" class="ctxmenu__item">💻 Открыть терминал</button>
        </form>
        <form method="POST" action="/desktop/apps/open" style="margin:0;">
            <?= csrf_field() ?>
            <input type="hidden" name="app_key" value="settings">
            <button type="submit" class="ctxmenu__item">⚙ Настройки</button>
        </form>
        <hr class="ctxmenu__sep">
        <form method="POST" action="/desktop/show-desktop" style="margin:0;">
            <?= csrf_field() ?>
            <button type="submit" class="ctxmenu__item">🖥 Показать рабочий стол</button>
        </form>
        <form method="POST" action="/desktop/show-calendar" style="margin:0;">
            <?= csrf_field() ?>
            <button type="submit" class="ctxmenu__item">📅 Календарь</button>
        </form>
    </div>
</details>
PHPEOF

# Добавить в layout
if ! grep -q "context-menu.php" resources/views/layouts/app.php; then
    php -r '
    $f = "resources/views/layouts/app.php";
    $c = file_get_contents($f);
    $c = str_replace(
        "<!-- Taskbar -->",
        "<?php include BASE_PATH . \x27/resources/views/partials/context-menu.php\x27; ?>\n\n    <!-- Taskbar -->",
        $c
    );
    file_put_contents($f, $c);
    echo "  ✅ context-menu подключён\n";
    '
fi

cat >> public/assets/css/nexus.css <<'CSSEOF'

/* ============================================================
   Context menu (details/summary, без JS)
   ============================================================ */
.ctxmenu {
    position: fixed;
    bottom: 70px;
    left: 12px;
    z-index: 997;
}
.ctxmenu__trigger {
    list-style: none;
    width: 38px;
    height: 38px;
    border-radius: 10px;
    background: var(--glass-bg);
    backdrop-filter: blur(var(--glass-blur));
    border: 1px solid var(--glass-border);
    color: var(--text-0);
    cursor: pointer;
    display: grid;
    place-items: center;
    font-size: 18px;
    font-weight: 700;
    transition: all 0.2s;
}
.ctxmenu__trigger::-webkit-details-marker { display: none; }
.ctxmenu__trigger:hover {
    background: var(--glass-bg-hover);
    border-color: var(--glass-border-strong);
    box-shadow: var(--neon-glow);
}
.ctxmenu__list {
    position: absolute;
    bottom: 48px;
    left: 0;
    min-width: 220px;
    padding: 8px;
    background: rgba(10, 15, 26, 0.95);
    backdrop-filter: blur(28px);
    border: 1px solid var(--glass-border-strong);
    border-radius: var(--radius-md);
    box-shadow: var(--shadow-lg), var(--neon-glow);
    animation: ctxmenu-in 0.2s ease;
}
@keyframes ctxmenu-in {
    from { opacity: 0; transform: translateY(8px); }
    to { opacity: 1; transform: translateY(0); }
}
.ctxmenu__item {
    display: flex;
    align-items: center;
    gap: 8px;
    width: 100%;
    padding: 8px 12px;
    background: transparent;
    border: none;
    border-radius: 6px;
    color: var(--text-0);
    cursor: pointer;
    font-size: 13px;
    text-align: left;
    font-family: inherit;
    transition: background 0.15s;
}
.ctxmenu__item:hover { background: rgba(108, 140, 255, 0.15); }
.ctxmenu__sep {
    border: none;
    border-top: 1px solid rgba(108, 140, 255, 0.15);
    margin: 6px 0;
}
CSSEOF

echo "  ✅ context-menu стили"

# ============================================================
# 5. Проверка
# ============================================================
echo ""
echo "🔍 Проверка PHP-синтаксиса..."
find app config public routes -name "*.php" -exec php -l {} \; | grep -v "No syntax errors" || echo "✅ Все PHP-файлы без ошибок"

echo ""
echo "✅ РЕДИЗАЙН ЗАВЕРШЁН!"
echo ""
echo "📋 Что делать:"
echo "  1. Перезапусти сервер: pkill -f 'php -S'; php -S 0.0.0.0:8081 -t public public/router.php"
echo "  2. Открой /desktop → Ctrl+Shift+R"
echo "  3. Наслаждайся премиальным дизайном:"
echo "     • Виджеты справа сверху (часы, календарь, система, хранилище)"
echo "     • Glassmorphism окна с неоном"
echo "     • Контекстное меню (кнопка ⋯ слева снизу)"
echo "     • Плавные анимации"
echo ""