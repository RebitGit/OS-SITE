<div style="padding: 20px; max-width: 700px; margin: 0 auto;">
    <h2 style="margin: 0 0 20px;">System Info</h2>
    <div style="padding: 20px; background: rgba(21,30,45,0.85); border: 1px solid rgba(108,140,255,0.15); border-radius: 12px;">
        <table style="width:100%;border-collapse:collapse;font-size:13px;">
            <tr><td style="padding:8px 0;color:var(--text-1);">NEXUS OS версия</td><td style="padding:8px 0;font-weight:600;">1.0.0</td></tr>
            <tr><td style="padding:8px 0;color:var(--text-1);">Пользователь</td><td style="padding:8px 0;"><?= e($user['username']) ?></td></tr>
            <tr><td style="padding:8px 0;color:var(--text-1);">Email</td><td style="padding:8px 0;"><?= e($user['email']) ?></td></tr>
            <tr><td style="padding:8px 0;color:var(--text-1);">Роль</td><td style="padding:8px 0;"><?= e($user['role']) ?></td></tr>
            <tr><td style="padding:8px 0;color:var(--text-1);">Дата регистрации</td><td style="padding:8px 0;"><?= e($user['created_at']) ?></td></tr>
            <tr><td style="padding:8px 0;color:var(--text-1);">Последний вход</td><td style="padding:8px 0;"><?= e($user['last_login_at'] ?? '—') ?></td></tr>
            <tr><td style="padding:8px 0;color:var(--text-1);">Файлов</td><td style="padding:8px 0;"><?= (int) $storage['files'] ?></td></tr>
            <tr><td style="padding:8px 0;color:var(--text-1);">Папок</td><td style="padding:8px 0;"><?= (int) $storage['folders'] ?></td></tr>
            <tr><td style="padding:8px 0;color:var(--text-1);">Занято</td><td style="padding:8px 0;"><?= number_format($storage['used_bytes'] / 1024, 1) ?> КБ / <?= number_format($storage['limit_bytes'] / 1048576) ?> МБ</td></tr>
        </table>
    </div>
    <a href="/settings" class="btn btn--ghost" style="margin-top:16px;display:inline-block;">← Назад</a>
</div>
