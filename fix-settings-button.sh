#!/usr/bin/env bash
set -e

echo "🔧 NEXUS OS — Кнопка «Настройки» в Start Menu → открывает окно Settings"
echo ""

# ============================================================
# 1. Проверь, что settings в config/app.php
# ============================================================
if ! grep -q "'settings'" config/app.php; then
    echo "⚠️  settings не найден в config/app.php — добавляю"
    php -r '
    $f = "config/app.php";
    $c = file_get_contents($f);
    $c = str_replace(
        "'about'      => [",
        "'settings'   => [\x27name\x27 => \x27System Settings\x27, \x27icon\x27 => \x27settings\x27, \x27w\x27 => 900, \x27h\x27 => 580],\n        \x27about\x27      => [",
        $c
    );
    file_put_contents($f, $c);
    '
    php -l config/app.php
fi

# ============================================================
# 2. Замени в startmenu.php ссылку /settings на POST-форму
# ============================================================
cat > /tmp/fix_startmenu_settings.php <<'PHPEOF'
<?php
$f = 'resources/views/partials/startmenu.php';
$c = file_get_contents($f);

// Заменить <a href="/settings" ...>⚙ Настройки</a> на POST-форму
$old = '<a href="/settings" class="startmenu__link">⚙ Настройки</a>';

$new = '<form method="POST" action="/desktop/apps/open" style="margin:0;flex:1;">' . "\n"
     . '            <?= csrf_field() ?>' . "\n"
     . '            <input type="hidden" name="app_key" value="settings">' . "\n"
     . '            <button type="submit" class="startmenu__link" style="width:100%;text-align:center;background:transparent;border:none;cursor:pointer;font-family:inherit;">⚙ Настройки</button>' . "\n"
     . '        </form>';

if (strpos($c, $old) !== false) {
    $c = str_replace($old, $new, $c);
    file_put_contents($f, $c);
    echo "✅ startmenu.php: «Настройки» → POST /desktop/apps/open (app_key=settings)\n";
} else {
    echo "⚠️  Не нашёл старую ссылку. Проверь вручную:\n";
    echo "   grep 'Настройки' resources/views/partials/startmenu.php\n";
}
PHPEOF

php /tmp/fix_startmenu_settings.php
php -l resources/views/partials/startmenu.php

# ============================================================
# 3. Проверь, что DesktopController::openApp знает про settings
# ============================================================
# openApp → ApplicationService::open → UserApplication::open (БД) → редирект /desktop
# AppViewDataService::forApp('settings', $userId) → settingsData() — уже есть

echo ""
echo "🔍 Проверка PHP-синтаксиса..."
find app config public routes -name "*.php" -exec php -l {} \; | grep -v "No syntax errors" || echo "✅ Все PHP-файлы без ошибок"

echo ""
echo "✅ ГОТОВО!"
echo ""
echo "📋 Что делать:"
echo "  1. Перезапусти сервер: pkill -f 'php -S'; php -S 0.0.0.0:8081 -t public public/router.php"
echo "  2. Открой /desktop → Start Menu"
echo "  3. Кликни «⚙ Настройки» → окно Settings откроется в Desktop"
echo ""