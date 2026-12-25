<h1>📊 Dashboard</h1>
<div class="admin-stat-grid">
    <div class="admin-stat">
        <div class="admin-stat__label">Пользователей</div>
        <div class="admin-stat__value"><?= (int) $stats['users'] ?></div>
    </div>
    <div class="admin-stat">
        <div class="admin-stat__label">Файлов</div>
        <div class="admin-stat__value"><?= (int) $stats['files'] ?></div>
    </div>
    <div class="admin-stat">
        <div class="admin-stat__label">Папок</div>
        <div class="admin-stat__value"><?= (int) $stats['folders'] ?></div>
    </div>
    <div class="admin-stat">
        <div class="admin-stat__label">Занято</div>
        <div class="admin-stat__value" style="font-size:18px;"><?= number_format($stats['total_size'] / 1024, 1) ?> КБ</div>
    </div>
    <div class="admin-stat">
        <div class="admin-stat__label">Заметок</div>
        <div class="admin-stat__value"><?= (int) $stats['notes'] ?></div>
    </div>
    <div class="admin-stat">
        <div class="admin-stat__label">Событий</div>
        <div class="admin-stat__value"><?= (int) $stats['events'] ?></div>
    </div>
    <div class="admin-stat">
        <div class="admin-stat__label">Изображений</div>
        <div class="admin-stat__value"><?= (int) $stats['images'] ?></div>
    </div>
    <div class="admin-stat">
        <div class="admin-stat__label">Уведомлений</div>
        <div class="admin-stat__value"><?= (int) $stats['notifs'] ?></div>
    </div>
</div>

<h2 style="font-size:16px;">Последние действия</h2>
<table class="admin-table">
    <tr><th>Время</th><th>Пользователь</th><th>Действие</th><th>Детали</th></tr>
    <?php foreach ($activity as $a): ?>
        <tr>
            <td><?= e(date('d.m H:i', strtotime($a['created_at']))) ?></td>
            <td><?= e($a['username'] ?? '—') ?></td>
            <td><?= e($a['action']) ?></td>
            <td style="color:var(--text-1);"><?= e(mb_substr((string) $a['details'], 0, 60)) ?></td>
        </tr>
    <?php endforeach; ?>
</table>
