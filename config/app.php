<?php
declare(strict_types=1);
return [
    'name'      => getenv('APP_NAME') ?: 'NEXUS OS',
    'version'   => getenv('APP_VERSION') ?: '1.0.0',
    'env'       => getenv('APP_ENV') ?: 'production',
    'debug'     => (getenv('APP_DEBUG') ?: 'false') === 'true',
    'url'       => rtrim(getenv('APP_URL') ?: 'http://localhost', '/'),
    'timezone'  => 'Europe/Moscow',
    'locale'    => 'en',
    'apps' => [
        'files'      => ['name' => 'Files',           'icon' => 'folder',    'w' => 980, 'h' => 680],
        'terminal'   => ['name' => 'Terminal',        'icon' => 'terminal',  'w' => 900, 'h' => 560],
        'editor'     => ['name' => 'Editor',          'icon' => 'edit',      'w' => 980, 'h' => 660],
        'calculator' => ['name' => 'Calculator',      'icon' => 'calc',      'w' => 760, 'h' => 760],
        'notes'      => ['name' => 'Notes',           'icon' => 'note',      'w' => 820, 'h' => 620],
        'calendar'   => ['name' => 'Calendar',        'icon' => 'calendar',  'w' => 980, 'h' => 700],
        'gallery'    => ['name' => 'Gallery',         'icon' => 'image',     'w' => 980, 'h' => 700],
        'settings'   => ['name' => 'System Settings', 'icon' => 'settings',  'w' => 980, 'h' => 700],
        'monitor'    => ['name' => 'System Monitor',  'icon' => 'monitor',   'w' => 920, 'h' => 640],
        'about'      => ['name' => 'About NEXUS',     'icon' => 'info',      'w' => 660, 'h' => 540],
        'doom'       => ['name' => 'DOOM',             'icon' => 'doom',      'w' => 980, 'h' => 700],
        'browser'    => ['name' => 'Browser',           'icon' => 'browser',   'w' => 1000, 'h' => 700],


    ],
];
