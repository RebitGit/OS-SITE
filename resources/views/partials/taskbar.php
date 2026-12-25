<?php
$settings = $settings ?? [];
$state = $state ?? [];
$openApps = $openApps ?? [];
$notifCount = $notifCount ?? 0;
$apps = $apps ?? [];
$serverTime = $serverTime ?? date('H:i');
$serverDate = $serverDate ?? date('d.m.Y');
$user = $user ?? null;
?>
<footer class="taskbar">
    <form method="POST" action="/desktop/start-menu/toggle" class="taskbar__start-form">
        <?= csrf_field() ?>
        <button type="submit" class="taskbar__start <?= !empty($state['startmenu_open']) ? 'is-active' : '' ?>" title="Меню">
            <span class="taskbar__start-logo">
                <svg width="20" height="20" viewBox="0 0 28 28" fill="none">
                    <rect x="2" y="2" width="10" height="10" rx="2.5" fill="url(#tb-g)"/>
                    <rect x="16" y="2" width="10" height="10" rx="2.5" fill="url(#tb-g)" opacity="0.6"/>
                    <rect x="2" y="16" width="10" height="10" rx="2.5" fill="url(#tb-g)" opacity="0.6"/>
                    <rect x="16" y="16" width="10" height="10" rx="2.5" fill="url(#tb-g)"/>
                    <defs>
                        <linearGradient id="tb-g" x1="0" y1="0" x2="28" y2="28">
                            <stop stop-color="#6C8CFF"/>
                            <stop offset="1" stop-color="#9B7CFF"/>
                        </linearGradient>
                    </defs>
                </svg>
            </span>
        </button>
    </form>

    <div class="taskbar__apps">
        <?php foreach ($openApps as $app): ?>
            <?php $isActive = (int) $app['is_active'] === 1; ?>
            <form method="POST" action="/desktop/apps/activate" class="taskbar__app-form">
                <?= csrf_field() ?>
                <input type="hidden" name="id" value="<?= (int) $app['id'] ?>">
                <button type="submit" class="taskbar__app <?= $isActive ? 'is-active' : '' ?> <?= (int) $app['is_minimized'] ? 'is-minimized' : '' ?>">
                    <span class="taskbar__app-icon"><?= app_icon($apps[$app['app_key']]['icon'] ?? 'app') ?></span>
                    <span class="taskbar__app-title"><?= e($app['title']) ?></span>
                </button>
            </form>
        <?php endforeach; ?>
    </div>

    <div class="taskbar__right">
        <form method="POST" action="/desktop/notifications/toggle" class="taskbar__icon-form">
            <?= csrf_field() ?>
            <button type="submit" class="taskbar__icon-btn" title="Уведомления">
                <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                    <path d="M18 8a6 6 0 0 0-12 0c0 7-3 9-3 9h18s-3-2-3-9"/>
                    <path d="M13.73 21a2 2 0 0 1-3.46 0"/>
                </svg>
                <?php if (!empty($notifCount)): ?>
                    <span class="taskbar__badge"><?= (int) $notifCount ?></span>
                <?php endif; ?>
            </button>
        </form>

        <form method="POST" action="/desktop/show-calendar" style="margin:0;"><input type="hidden" name="_csrf" value="<?= csrf_token() ?>"><button type="submit" class="taskbar__clock" style="background:transparent;border:none;cursor:pointer;color:inherit;">
            <div class="taskbar__time"><?= e($serverTime ?? date('H:i')) ?></div><div class="taskbar__date"><?= e($serverDate ?? date('d.m.Y')) ?></div></button></form>

        <a href="/profile" class="taskbar__user" style="text-decoration:none;color:inherit;">
            <span class="taskbar__user-avatar">
                <?= strtoupper(mb_substr(\App\Core\Session::get('user_display', 'U'), 0, 1)) ?>
            </span>
            <span class="taskbar__user-name"><?= e(\App\Core\Session::get('user_display', 'User')) ?></span>
        </a>

        <form method="POST" action="/desktop/show-desktop" class="taskbar__icon-form">
            <?= csrf_field() ?>
            <button type="submit" class="taskbar__icon-btn" title="Show Desktop"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><rect x="3" y="3" width="18" height="18" rx="2"/></svg></button>
        </form>
        <form method="POST" action="/logout" class="taskbar__icon-form">
            <?= csrf_field() ?>
            <button type="submit" class="taskbar__icon-btn" title="Выйти">
                <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                    <path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4"/>
                    <polyline points="16 17 21 12 16 7"/>
                    <line x1="21" y1="12" x2="9" y2="12"/>
                </svg>
            </button>
        </form>
    </div>
</footer>
