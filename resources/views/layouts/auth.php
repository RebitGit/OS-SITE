<!DOCTYPE html>
<html lang="ru">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title><?= e($title ?? 'NEXUS OS') ?> — NEXUS OS</title>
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
        <header class="auth-brand">
            <div class="auth-brand__logo">
                <svg width="28" height="28" viewBox="0 0 28 28" fill="none" xmlns="http://www.w3.org/2000/svg">
                    <rect x="2" y="2" width="10" height="10" rx="2.5" fill="url(#g1)"/>
                    <rect x="16" y="2" width="10" height="10" rx="2.5" fill="url(#g1)" opacity="0.6"/>
                    <rect x="2" y="16" width="10" height="10" rx="2.5" fill="url(#g1)" opacity="0.6"/>
                    <rect x="16" y="16" width="10" height="10" rx="2.5" fill="url(#g1)"/>
                    <defs>
                        <linearGradient id="g1" x1="0" y1="0" x2="28" y2="28" gradientUnits="userSpaceOnUse">
                            <stop stop-color="#6C8CFF"/>
                            <stop offset="1" stop-color="#9B7CFF"/>
                        </linearGradient>
                    </defs>
                </svg>
                <span>NEXUS OS</span>
            </div>
            <p class="auth-brand__slogan">Your digital universe.</p>
        </header>

        <main class="auth-main">
            <?php include BASE_PATH . '/resources/views/partials/flash.php'; ?>
            <?= $content ?>
        </main>

        <footer class="auth-footer">
            <span>NEXUS OS v1.0.0</span>
            <span>·</span>
            <span>Browser-based Virtual Operating System</span>
        </footer>
    </div>
</body>
</html>
