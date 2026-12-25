<?php
$settings = $settings ?? [];
$state = $state ?? [];
$openApps = $openApps ?? [];
$notifCount = $notifCount ?? 0;
$apps = $apps ?? [];
$serverTime = $serverTime ?? date("H:i");
$serverDate = $serverDate ?? date("d.m.Y");
$user = $user ?? null;
?>
<!DOCTYPE html>
<html lang="ru" data-theme="<?= e($settings['theme'] ?? 'dark') ?>">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <meta http-equiv="refresh" content="60">
    <title><?= e($title ?? 'NEXUS OS') ?> — NEXUS OS</title>
    <link rel="stylesheet" href="/assets/css/base.css?v=3">
    <link rel="stylesheet" href="/assets/css/nexus.css?v=1">
    <link rel="stylesheet" href="/assets/css/themes/<?= e($settings["theme"] ?? "dark") ?>.css?v=3">
    <link rel="stylesheet" href="/assets/css/desktop.css?v=3">
    <link rel="stylesheet" href="/assets/css/apps.css?v=3">
    <style>
        :root {
            --accent: <?= e($settings['accent_color'] ?? '#6C8CFF') ?>;
            --accent-2: <?= e($settings['secondary_accent'] ?? '#9B7CFF') ?>;
        }
    </style>
</head>
<body class="os-body">
    <?php include BASE_PATH . '/resources/views/partials/splash.php'; ?>
    <div class="os-wallpaper" data-wallpaper="<?= e($settings['wallpaper'] ?? 'aurora') ?>"></div>

    <?php include BASE_PATH . '/resources/views/partials/flash.php'; ?>
    <?= $content ?>

    <?php include BASE_PATH . '/resources/views/partials/context-menu.php'; ?>

    <!-- Taskbar -->
    <?php include BASE_PATH . '/resources/views/partials/taskbar.php'; ?>

    <!-- Start menu overlay -->
    <?php if (!empty($state['startmenu_open'])): ?>
        <?php include BASE_PATH . '/resources/views/partials/startmenu.php'; ?>
    <?php endif; ?>

    <?php include BASE_PATH . '/resources/views/partials/mini-calendar.php'; ?>

    <!-- Notification center overlay -->
    <?php if (!empty($state['notifcenter_open'])): ?>
        <?php include BASE_PATH . '/resources/views/partials/notification-center.php'; ?>
    <?php endif; ?>
</body>
</html>
