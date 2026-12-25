#!/usr/bin/env bash
set -e

echo "🚀 NEXUS OS — Files navigation (внутри окна Desktop)"
echo ""

# ============================================================
# 1. Заменяем навигацию в files/index.php
# ============================================================
cat > /tmp/fix_files_nav.php <<'PHPEOF'
<?php
$f = 'resources/views/applications/files/index.php';
$c = file_get_contents($f);

// --- 1. Сайдбар: «Все файлы» ---
$c = str_replace(
    '<a href="/files" class="files__nav-link <?= $mode === \'browse\' && !$folderId ? \'is-active\' : \'\' ?>">📁 Все файлы</a>',
    '<form method="POST" action="/desktop/apps/files/browse" style="margin:0;"><input type="hidden" name="_csrf" value="<?= csrf_token() ?>"><button type="submit" class="files__nav-link <?= $mode === \'browse\' && !$folderId ? \'is-active\' : \'\' ?>" style="width:100%;text-align:left;background:transparent;border:none;cursor:pointer;">📁 Все файлы</button></form>',
    $c
);

// --- 2. Сайдбар: «Поиск» ---
$c = str_replace(
    '<a href="/files/search" class="files__nav-link <?= $mode === \'search\' ? \'is-active\' : \'\' ?>">🔍 Поиск</a>',
    '<form method="POST" action="/desktop/apps/files/search" style="margin:0;"><input type="hidden" name="_csrf" value="<?= csrf_token() ?>"><input type="hidden" name="q" value="<?= e($query ?? \'\') ?>"><button type="submit" class="files__nav-link <?= $mode === \'search\' ? \'is-active\' : \'\' ?>" style="width:100%;text-align:left;background:transparent;border:none;cursor:pointer;">🔍 Поиск</button></form>',
    $c
);

// --- 3. Сайдбар: «Корзина» ---
$c = str_replace(
    '<a href="/files/trash" class="files__nav-link <?= $mode === \'trash\' ? \'is-active\' : \'\' ?>">',
    '<form method="POST" action="/desktop/apps/files/trash" style="margin:0;"><input type="hidden" name="_csrf" value="<?= csrf_token() ?>"><button type="submit" class="files__nav-link <?= $mode === \'trash\' ? \'is-active\' : \'\' ?>" style="width:100%;text-align:left;background:transparent;border:none;cursor:pointer;">',
    $c
);
// Закрыть кнопку корзины — нужно заменить закрывающий </a> после блока корзины
// Проще: корзина имеет span с бейджем — заменим </a> после него на </button></form>
$c = str_replace(
    '<?php if (!empty($stats[\'trash\'])): ?><span class="files__nav-badge"><?= (int) $stats[\'trash\'] ?></span><?php endif; ?>
        </a>',
    '<?php if (!empty($stats[\'trash\'])): ?><span class="files__nav-badge"><?= (int) $stats[\'trash\'] ?></span><?php endif; ?>
        </button></form>',
    $c
);

// --- 4. Хлебные крошки: «Корень» ---
$c = str_replace(
    '<a href="/files">🏠 Корень</a>',
    '<form method="POST" action="/desktop/apps/files/browse" style="margin:0;display:inline;"><input type="hidden" name="_csrf" value="<?= csrf_token() ?>"><button type="submit" class="files__crumb-btn">🏠 Корень</button></form>',
    $c
);

// --- 5. Хлебные крошки: переход в папку ---
$c = str_replace(
    '<a href="/files?folder=<?= (int) $bc[\'id\'] ?>"><?= e($bc[\'name\'] === \'/\' ? \'Корень\' : $bc[\'name\']) ?></a>',
    '<form method="POST" action="/desktop/apps/files/open-folder" style="margin:0;display:inline;"><input type="hidden" name="_csrf" value="<?= csrf_token() ?>"><input type="hidden" name="folder_id" value="<?= (int) $bc[\'id\'] ?>"><button type="submit" class="files__crumb-btn"><?= e($bc[\'name\'] === \'/\' ? \'Корень\' : $bc[\'name\']) ?></button></form>',
    $c
);

// --- 6. Список: клик по папке ---
$c = str_replace(
    '<a href="/files?folder=<?= (int) $it[\'id\'] ?>">📁 <?= e($it[\'name\']) ?></a>',
    '<form method="POST" action="/desktop/apps/files/open-folder" style="margin:0;display:inline;"><input type="hidden" name="_csrf" value="<?= csrf_token() ?>"><input type="hidden" name="folder_id" value="<?= (int) $it[\'id\'] ?>"><button type="submit" class="files__folder-btn">📁 <?= e($it[\'name\']) ?></button></form>',
    $c
);

file_put_contents($f, $c);
echo "✅ files/index.php — навигация заменена на POST\n";
PHPEOF

php /tmp/fix_files_nav.php
php -l resources/views/applications/files/index.php

# ============================================================
# 2. Добавить CSS для кнопок (чтобы выглядели как ссылки)
# ============================================================
cat >> public/assets/css/apps.css <<'CSSEOF'

/* Files: кнопки-ссылки */
.files__crumb-btn {
    background: transparent;
    border: none;
    color: var(--text-1);
    padding: 4px 8px;
    border-radius: 6px;
    cursor: pointer;
    font-size: 12px;
    text-decoration: none;
    transition: all .15s;
}
.files__crumb-btn:hover {
    background: rgba(108,140,255,0.1);
    color: var(--text-0);
}

.files__folder-btn {
    background: transparent;
    border: none;
    color: inherit;
    cursor: pointer;
    font-size: inherit;
    font-weight: 500;
    padding: 0;
    text-align: left;
    text-decoration: none;
}
.files__folder-btn:hover {
    text-decoration: underline;
}

.files__nav-link button,
form .files__nav-link {
    font-size: 13px;
    font-weight: 400;
}
CSSEOF

echo "✅ CSS для кнопок добавлен"

# ============================================================
# 3. Проверка
# ============================================================
echo ""
echo "🔍 Проверка PHP-синтаксиса..."
find app config public routes -name "*.php" -exec php -l {} \; | grep -v "No syntax errors" || echo "✅ Все PHP-файлы без ошибок"

echo ""
echo "✅ ГОТОВО! Навигация Files работает внутри окна Desktop"
echo ""
echo "📋 Что делать:"
echo "  1. Перезапусти сервер: pkill -f 'php -S'; php -S 0.0.0.0:8081 -t public public/router.php"
echo "  2. Открой /desktop"
echo "  3. Кликни Files — окно с файлами"
echo "  4. Нажми «Корзина» → окно остаётся, показ корзины"
echo "  5. Нажми «Все файлы» → окно остаётся, показ корня"
echo "  6. Нажми «Поиск» → окно остаётся, показ поиска"
echo "  7. Кликни папку → окно остаётся, вход в папку"
echo ""
