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
<aside class="notif-center">
    <header class="notif-center__header">
        <h2>Уведомления</h2>
        <form method="POST" action="/notifications/read-all" class="notif-center__readall">
            <?= csrf_field() ?>
            <button type="submit" class="btn btn--ghost" style="padding:6px 12px;font-size:12px;">Прочитать все</button>
        </form>
    </header>

    <div class="notif-center__list">
        <?php if (empty($notifications)): ?>
            <div class="notif-center__empty">Пока нет уведомлений</div>
        <?php else: ?>
            <?php foreach ($notifications as $n): ?>
                <div class="notif-item <?= (int) $n['is_read'] ? 'notif-item--read' : '' ?>">
                    <div class="notif-item__level notif-item__level--<?= e($n['level']) ?>"></div>
                    <div class="notif-item__body">
                        <div class="notif-item__title"><?= e($n['title']) ?></div>
                        <?php if (!empty($n['body'])): ?>
                            <div class="notif-item__text"><?= e($n['body']) ?></div>
                        <?php endif; ?>
                        <div class="notif-item__time"><?= e($n['created_at']) ?></div>
                    </div>
                </div>
            <?php endforeach; ?>
        <?php endif; ?>
    </div>
</aside>
