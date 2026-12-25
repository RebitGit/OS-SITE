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
