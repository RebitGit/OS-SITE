<?php
declare(strict_types=1);
namespace App\Core;

use App\Exceptions\HttpException;
use App\Exceptions\NotFoundException;
use Throwable;

final class App
{
    private array $config;
    private Router $router;
    private Request $request;

    public function __construct(private readonly string $basePath)
    {
        $this->config = require $basePath . '/config/app.php';
        date_default_timezone_set($this->config['timezone'] ?? 'Europe/Moscow');

        $security = require $basePath . '/config/security.php';
        Session::start($security['session']);

        Database::configure(require $basePath . '/config/database.php');

        $this->request = new Request();
        $this->router  = new Router();

        $routes = require $basePath . '/routes/web.php';
        $routes($this->router);
    }

    public function run(): void
    {
        try {
            $this->router->dispatch($this->request);
        } catch (NotFoundException $e) {
            $this->renderError(404, $e->getMessage());
        } catch (HttpException $e) {
            $this->renderError($e->getStatusCode(), $e->getMessage());
        } catch (Throwable $e) {
            error_log('[NEXUS ERROR] ' . $e->getMessage() . "\n" . $e->getTraceAsString());
            if ($this->config['debug']) {
                throw $e;
            }
            $this->renderError(500, 'Internal Server Error');
        }
    }

    private function renderError(int $code, string $message): void
    {
        http_response_code($code);
        $template = BASE_PATH . '/resources/views/errors/' . $code . '.php';
        if (is_file($template)) {
            $message = $message;
            include $template;
        } else {
            echo "<h1>{$code}</h1><p>" . htmlspecialchars($message, ENT_QUOTES, 'UTF-8') . "</p>";
        }
    }
}
