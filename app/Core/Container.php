<?php
declare(strict_types=1);
namespace App\Core;

use Closure;
use RuntimeException;

final class Container
{
    private array $bindings = [];
    private array $instances = [];

    public function bind(string $key, Closure $factory): void
    {
        $this->bindings[$key] = $factory;
    }

    public function singleton(string $key, Closure $factory): void
    {
        $this->bindings[$key] = function () use ($factory, $key) {
            if (!isset($this->instances[$key])) {
                $this->instances[$key] = $factory($this);
            }
            return $this->instances[$key];
        };
    }

    public function get(string $key): mixed
    {
        if (isset($this->instances[$key])) {
            return $this->instances[$key];
        }
        if (!isset($this->bindings[$key])) {
            throw new RuntimeException("Container: no binding for {$key}");
        }
        return $this->bindings[$key]($this);
    }
}
