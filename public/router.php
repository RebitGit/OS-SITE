<?php
$uri = parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH);

if ($uri === '/doom.php' || $uri === '/doom') {
    require __DIR__ . '/doom.php';
    return true;
}

if ($uri === '/desktop/apps/open') {
    $k = $_POST['app_key'] ?? $_POST['key'] ?? $_POST['app'] ?? '';
    if ($k === 'doom') {
        header('Location: /doom.php');
        exit;
    }
}

if ($uri !== '/' && is_file(__DIR__ . $uri)) {
    return false;
}

require __DIR__ . '/index.php';
