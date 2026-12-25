<?php
declare(strict_types=1);
return [
    'session' => [
        'name'      => getenv('SESSION_NAME') ?: 'NEXUS_SID',
        'lifetime'  => (int) (getenv('SESSION_LIFETIME') ?: 7200),
        'cookie_httponly' => true,
        'cookie_samesite' => 'Lax',
        'cookie_secure'   => (getenv('APP_URL') && str_starts_with((string)getenv('APP_URL'), 'https')) ? true : false,
    ],
    'csrf' => [
        'token_name' => getenv('CSRF_TOKEN_NAME') ?: '_csrf',
        'token_length' => 32,
    ],
    'login' => [
        'max_attempts'    => 5,
        'window_seconds'  => 900,
        'block_seconds'   => 1800,
    ],
    'password' => [
        'min_length' => 8,
        'algorithm'  => PASSWORD_DEFAULT,
    ],
    'upload' => [
        'max_size_mb'    => (int) (getenv('UPLOAD_MAX_MB') ?: 16),
        'allowed_ext'    => ['txt', 'md', 'pdf', 'png', 'jpg', 'jpeg', 'gif', 'webp', 'zip'],
        'allowed_image_mime' => ['image/png', 'image/jpeg', 'image/gif', 'image/webp'],
        'forbidden_ext'  => [
            'php', 'phtml', 'php3', 'php4', 'php5', 'php7', 'php8', 'phar',
            'cgi', 'pl', 'py', 'sh', 'bash', 'exe', 'js', 'mjs',
            'htaccess', 'htpasswd', 'ini',
        ],
    ],
    'storage' => [
        'limit_mb' => (int) (getenv('STORAGE_LIMIT_MB') ?: 256),
    ],
    'reset_token' => [
        'ttl_minutes' => 60,
    ],
];
