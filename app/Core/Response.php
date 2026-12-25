<?php
declare(strict_types=1);
namespace App\Core;

final class Response
{
    public static function redirect(string $to, int $status = 302): never
    {
        $to = str_replace(["\r", "\n"], '', $to);
        header('Location: ' . $to, true, $status);
        exit;
    }

    public static function json(array $data, int $status = 200): never
    {
        http_response_code($status);
        header('Content-Type: application/json; charset=utf-8');
        echo json_encode($data, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
        exit;
    }

    public static function text(string $body, int $status = 200): never
    {
        http_response_code($status);
        header('Content-Type: text/plain; charset=utf-8');
        echo $body;
        exit;
    }

    public static function status(int $code): void
    {
        http_response_code($code);
    }
}
