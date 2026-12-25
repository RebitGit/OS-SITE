<!DOCTYPE html>
<html lang="ru">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title><?= e($title ?? 'Admin') ?> — NEXUS OS</title>
    <link rel="stylesheet" href="/assets/css/base.css">
    <link rel="stylesheet" href="/assets/css/themes/dark.css">
    <link rel="stylesheet" href="/assets/css/admin.css">
</head>
<body class="admin-body">
    <aside class="admin-sidebar">
        <div class="admin-brand">
            <span class="admin-brand__logo">🛡</span>
            <span class="admin-brand__name">NEXUS Admin</span>
        </div>
        <nav class="admin-nav">
            <a href="/admin" class="admin-nav__link <?= ($admin_active ?? '') === 'dashboard' ? 'is-active' : '' ?>">📊 Dashboard</a>
            <a href="/admin/users" class="admin-nav__link <?= ($admin_active ?? '') === 'users' ? 'is-active' : '' ?>">👥 Users</a>
            <a href="/admin/system" class="admin-nav__link <?= ($admin_active ?? '') === 'system' ? 'is-active' : '' ?>">💻 System</a>
            <a href="/admin/logs/logins" class="admin-nav__link <?= ($admin_active ?? '') === 'logs' ? 'is-active' : '' ?>">📋 Logs</a>
        </nav>
        <div class="admin-sidebar__footer">
            <a href="/desktop" class="admin-nav__link">← На рабочий стол</a>
            <form method="POST" action="/logout" style="margin:8px 0 0;">
                <?= csrf_field() ?>
                <button type="submit" class="admin-nav__link" style="background:transparent;border:none;width:100%;text-align:left;cursor:pointer;">🚪 Выйти</button>
            </form>
        </div>
    </aside>

    <main class="admin-main">
        <?php include BASE_PATH . '/resources/views/partials/flash.php'; ?>
        <?= $content ?>
    </main>
</body>
</html>
