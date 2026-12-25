<?php
declare(strict_types=1);

final class Path
{
    public static function isSafeName(string $name): bool
    {
        if ($name === '' || $name === '.' || $name === '..') return false;
        if (strlen($name) > 255) return false;
        if (strpbrk($name, "/\\\0") !== false) return false;
        if (preg_match('/[\x00-\x1F\x7F]/', $name)) return false;
        return true;
    }

    public static function sanitizeName(string $name): string
    {
        $name = trim($name);
        $name = preg_replace('/[\/\\\\\x00-\x1F\x7F]+/u', '_', $name) ?? '';
        $name = trim($name, '. ');
        if ($name === '') $name = 'unnamed';
        return mb_substr($name, 0, 200);
    }

    public static function normalizeRelative(string $path): ?string
    {
        $path = str_replace('\\', '/', trim($path));
        $parts = [];
        foreach (explode('/', $path) as $seg) {
            if ($seg === '' || $seg === '.') continue;
            if ($seg === '..') {
                if (empty($parts)) return null;
                array_pop($parts);
                continue;
            }
            if (!self::isSafeName($seg)) return null;
            $parts[] = $seg;
        }
        return implode('/', $parts);
    }

    public static function extension(string $name): string
    {
        $pos = strrpos($name, '.');
        if ($pos === false || $pos === 0) return '';
        return strtolower(substr($name, $pos + 1));
    }

    public static function isInside(string $baseDir, string $target): bool
    {
        $realBase   = realpath($baseDir);
        $realTarget = realpath($target);
        if ($realBase === false || $realTarget === false) return false;
        $realBase = rtrim($realBase, DIRECTORY_SEPARATOR) . DIRECTORY_SEPARATOR;
        return str_starts_with($realTarget . DIRECTORY_SEPARATOR, $realBase);
    }
}
