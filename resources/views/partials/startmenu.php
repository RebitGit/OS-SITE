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
        <form method="POST" action="/desktop/apps/open" style="margin:0;flex:1;">
            <?= csrf_field() ?>
            <input type="hidden" name="app_key" value="settings">
            <button type="submit" class="startmenu__link" style="width:100%;text-align:center;background:transparent;border:none;cursor:pointer;font-family:inherit;">⚙ Настройки</button>
        </form>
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
