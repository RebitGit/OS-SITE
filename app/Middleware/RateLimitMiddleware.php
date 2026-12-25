<?php
declare(strict_types=1);
namespace App\Middleware;

use App\Core\Request;

final class RateLimitMiddleware
{
    public function handle(Request $request): void
    {
        // Будет расширено в Этапе 2
    }
}
