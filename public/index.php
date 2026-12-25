<?php
/**
 * NEXUS OS — Front Controller
 */

declare(strict_types=1);

define('NEXUS_START', microtime(true));
define('BASE_PATH', dirname(__DIR__));
define('PUBLIC_PATH', __DIR__);

// Автозагрузка
if (is_file(BASE_PATH . '/vendor/autoload.php')) {
    require BASE_PATH . '/vendor/autoload.php';
} else {
    spl_autoload_register(static function (string $class): void {
        $prefix = 'App\\';
        if (!str_starts_with($class, $prefix)) return;
        $relative = substr($class, strlen($prefix));
        $file = BASE_PATH . '/app/' . str_replace('\\', '/', $relative) . '.php';
        if (is_file($file)) require $file;
    });

    foreach (['Html', 'Csrf', 'Flash', 'Path', 'Validator', 'Str', 'Icons', 'Redirect'] as $helper) {
        $f = BASE_PATH . '/app/Helpers/' . $helper . '.php';
        if (is_file($f)) require $f;
    }
}

// .env
$envFile = BASE_PATH . '/.env';
if (is_file($envFile)) {
    foreach (file($envFile, FILE_IGNORE_NEW_LINES | FILE_SKIP_EMPTY_LINES) as $line) {
        $line = trim($line);
        if ($line === '' || str_starts_with($line, '#')) continue;
        if (!str_contains($line, '=')) continue;
        [$k, $v] = explode('=', $line, 2);
        $k = trim($k);
        $v = trim($v, " \t\"'");
        if (getenv($k) === false) {
            putenv("$k=$v");
            $_ENV[$k] = $v;
        }
    }
}

// Ошибки
error_reporting(E_ALL);
ini_set('display_errors', getenv('APP_DEBUG') === 'true' ? '1' : '0');
ini_set('log_errors', '1');
ini_set('error_log', BASE_PATH . '/storage/logs/error.log');

// Запуск
try {
    $app = new App\Core\App(BASE_PATH);
    $app->run();
} catch (Throwable $e) {
    error_log('[NEXUS FATAL] ' . $e->getMessage() . "\n" . $e->getTraceAsString());
    http_response_code(500);
    if (getenv('APP_DEBUG') === 'true') {
        echo '<pre style="padding:24px;font-family:monospace;background:#101622;color:#F1F4FC;">';
        echo '<h1 style="color:#FF647C;">500 — Fatal Error</h1>';
        echo htmlspecialchars($e->getMessage(), ENT_QUOTES, 'UTF-8') . "\n\n";
        echo htmlspecialchars($e->getTraceAsString(), ENT_QUOTES, 'UTF-8');
        echo '</pre>';
    } else {
        include BASE_PATH . '/resources/views/errors/500.php';
    }
}
