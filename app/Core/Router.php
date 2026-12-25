<?php
declare(strict_types=1);
namespace App\Core;

use App\Exceptions\HttpException;
use App\Exceptions\NotFoundException;

final class Router
{
    private array $routes = [];

    public function get(string $pattern, string $action, array $middleware = []): void
    {
        $this->add('GET', $pattern, $action, $middleware);
    }

    public function post(string $pattern, string $action, array $middleware = []): void
    {
        $this->add('POST', $pattern, $action, $middleware);
    }

    private function add(string $method, string $pattern, string $action, array $middleware): void
    {
        if ($pattern === '/') {
            $regex = '#^/$#';
        } else {
            $regex = preg_replace('#\{([a-zA-Z_][a-zA-Z0-9_]*)\}#', '(?P<$1>[^/]+)', $pattern);
            $regex = '#^' . rtrim($regex, '/') . '/?$#';
        }
        $this->routes[$method][] = [
            'pattern'    => $pattern,
            'regex'      => $regex,
            'action'     => $action,
            'middleware' => $middleware,
        ];
    }

    public function dispatch(Request $request): void
    {
        $method = $request->method;
        $path   = $request->path;

        $matches = [];
        foreach ($this->routes[$method] ?? [] as $route) {
            if (preg_match($route['regex'], $path, $m)) {
                $params = [];
                foreach ($m as $k => $v) {
                    if (!is_int($k)) {
                        $params[$k] = $v;
                    }
                }
                $matches[] = ['route' => $route, 'params' => $params];
            }
        }

        if (empty($matches)) {
            throw new NotFoundException("Route not found: {$method} {$path}");
        }

        usort($matches, function ($a, $b) {
            $sa = substr_count($a['route']['pattern'], '{');
            $sb = substr_count($b['route']['pattern'], '{');
            return $sa <=> $sb;
        });

        $match = $matches[0];
        $route = $match['route'];

        foreach ($route['middleware'] as $mw) {
            $class = 'App\\Middleware\\' . ucfirst($mw) . 'Middleware';
            if (!class_exists($class)) {
                throw new HttpException(500, "Middleware not found: {$mw}");
            }
            $instance = new $class();
            $instance->handle($request);
        }

        [$controllerName, $methodName] = explode('@', $route['action']);
        $controllerClass = 'App\\Controllers\\' . $controllerName;
        if (!class_exists($controllerClass)) {
            throw new HttpException(500, "Controller not found: {$controllerClass}");
        }
        $controller = new $controllerClass();
        if (!method_exists($controller, $methodName)) {
            throw new HttpException(500, "Method not found: {$controllerClass}@{$methodName}");
        }
        $controller->$methodName($request, ...array_values($match['params']));
    }
}
