<!DOCTYPE html>
<html lang="ru">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Locked — NEXUS OS</title>
    <link rel="stylesheet" href="/assets/css/base.css">
    <link rel="stylesheet" href="/assets/css/auth.css">
</head>
<body class="auth-body">
    <div class="auth-bg">
        <div class="auth-bg__glow auth-bg__glow--1"></div>
        <div class="auth-bg__glow auth-bg__glow--2"></div>
        <div class="auth-bg__grid"></div>
    </div>
    <div class="auth-shell">
        <div class="auth-card" style="text-align:center;">
            <div style="font-size:48px;font-weight:800;background:linear-gradient(135deg,#6C8CFF,#9B7CFF);-webkit-background-clip:text;background-clip:text;color:transparent;">🔒</div>
            <h1 class="auth-card__title">Экран заблокирован</h1>
            <p class="auth-card__subtitle"><?= e($user['display_name'] ?? $user['username'] ?? 'User') ?></p>

            <?php include BASE_PATH . '/resources/views/partials/flash.php'; ?>

            <form method="POST" action="/desktop/unlock" autocomplete="off">
                <?= csrf_field() ?>
                <div class="field">
                    <input type="password" name="password" placeholder="Введите пароль" required autofocus>
                </div>
                <button type="submit" class="btn btn--primary btn--block">Разблокировать</button>
            </form>
        </div>
    </div>
</body>
</html>
