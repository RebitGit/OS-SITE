<?php
declare(strict_types=1);

use App\Core\Session;

final class Flash
{
    private const KEY = '_flash';

    public static function success(string $message): void   { self::add('success', $message); }
    public static function error(string $message): void     { self::add('error',   $message); }
    public static function info(string $message): void      { self::add('info',    $message); }
    public static function warning(string $message): void   { self::add('warning', $message); }

    private static function add(string $type, string $message): void
    {
        $all = Session::get(self::KEY, []);
        $all[] = ['type' => $type, 'message' => $message];
        Session::set(self::KEY, $all);
    }

    public static function pull(): array
    {
        $all = Session::get(self::KEY, []);
        Session::forget(self::KEY);
        return is_array($all) ? $all : [];
    }
}
