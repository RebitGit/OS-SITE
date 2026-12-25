<?php
declare(strict_types=1);

use App\Core\Router;

return static function (Router $r): void {
    // Root & Health
    $r->get('/', 'HomeController@index');
    $r->get('/health', 'HomeController@health');

    // Auth
    $r->get('/login',            'AuthController@showLogin',    ['guest']);
    $r->post('/login',           'AuthController@login',       ['guest', 'csrf']);
    $r->get('/register',         'AuthController@showRegister',['guest']);
    $r->post('/register',        'AuthController@register',    ['guest', 'csrf']);
    $r->get('/forgot-password',  'AuthController@showForgot',  ['guest']);
    $r->post('/forgot-password', 'AuthController@sendReset',   ['guest', 'csrf']);
    $r->get('/reset-password/{token}', 'AuthController@showReset',    ['guest']);
    $r->post('/reset-password',        'AuthController@resetPassword',['guest', 'csrf']);
    $r->post('/logout',          'AuthController@logout',      ['auth', 'csrf']);

    // Profile
    $r->get('/profile',           'ProfileController@show',           ['auth']);
    $r->post('/profile',          'ProfileController@update',         ['auth', 'csrf']);
    $r->post('/profile/password', 'ProfileController@changePassword', ['auth', 'csrf']);

    // Desktop
    $r->get('/desktop',                       'DesktopController@index',           ['auth']);
    $r->post('/desktop/start-menu/toggle',    'DesktopController@toggleStartMenu', ['auth', 'csrf']);
    $r->post('/desktop/notifications/toggle', 'DesktopController@toggleNotifCenter', ['auth', 'csrf']);
    $r->post('/desktop/apps/open',            'DesktopController@openApp',         ['auth', 'csrf']);
    $r->post('/desktop/apps/close',           'DesktopController@closeApp',        ['auth', 'csrf']);
    $r->post('/desktop/apps/activate',        'DesktopController@activateApp',     ['auth', 'csrf']);
    $r->post('/desktop/apps/minimize',        'DesktopController@minimizeApp',     ['auth', 'csrf']);
    $r->post('/desktop/apps/maximize',        'DesktopController@maximizeApp',     ['auth', 'csrf']);
    $r->post('/desktop/apps/restore',         'DesktopController@restoreApp',      ['auth', 'csrf']);

    // Windows-like features
    $r->post('/desktop/toggle-pin',           'DesktopController@togglePin',       ['auth', 'csrf']);
    $r->post('/desktop/search',               'DesktopController@search',          ['auth', 'csrf']);
    $r->post('/desktop/apps/snap',            'DesktopController@snapApp',         ['auth', 'csrf']);
    $r->post('/desktop/apps/move',            'DesktopController@moveApp',         ['auth', 'csrf']);
    $r->post('/desktop/apps/start-move',     'DesktopController@startMove',       ['auth', 'csrf']);
    $r->post('/desktop/apps/cancel-move',    'DesktopController@cancelMove',      ['auth', 'csrf']);
    $r->post('/desktop/apps/place',         'DesktopController@placeApp',        ['auth', 'csrf']);
    $r->post('/desktop/show-calendar',         'DesktopController@showCalendar',    ['auth', 'csrf']);
    $r->post('/desktop/show-desktop',          'DesktopController@showDesktop',     ['auth', 'csrf']);
    $r->get('/desktop/lock',                  'DesktopController@lockScreen',      ['auth']);
    $r->post('/desktop/unlock',               'DesktopController@unlock',          ['auth', 'csrf']);
    $r->get('/desktop/shutdown',              'DesktopController@shutdown',        ['auth']);

    // Files modes (внутри Desktop)
    $r->post('/desktop/apps/files/trash',       'DesktopController@filesTrash',      ['auth', 'csrf']);
    $r->post('/desktop/apps/files/browse',      'DesktopController@filesBrowse',     ['auth', 'csrf']);
    $r->post('/desktop/apps/files/search',      'DesktopController@filesSearch',     ['auth', 'csrf']);
    $r->post('/desktop/apps/files/open-folder', 'DesktopController@filesOpenFolder', ['auth', 'csrf']);

    // Settings (внутри Desktop)
    $r->post('/desktop/apps/settings/section',         'SettingsController@openSection',         ['auth', 'csrf']);
    $r->post('/desktop/apps/settings/appearance',      'SettingsController@saveAppearance',      ['auth', 'csrf']);
    $r->post('/desktop/apps/settings/personalization', 'SettingsController@savePersonalization', ['auth', 'csrf']);
    $r->post('/desktop/apps/settings/notifications',   'SettingsController@saveNotifications',   ['auth', 'csrf']);
    $r->post('/desktop/apps/settings/password',        'SettingsController@changePassword',      ['auth', 'csrf']);
    $r->post('/desktop/apps/settings/sessions/{id}/revoke', 'SettingsController@revokeSession',  ['auth', 'csrf']);

    // Files (страницы)
    $r->get('/files',                     'FilesController@index',         ['auth']);
    $r->get('/files/search',              'FilesController@search',        ['auth']);
    $r->get('/files/trash',               'FilesController@trash',         ['auth']);
    $r->get('/files/view/{id}',           'FilesController@view',          ['auth']);
    $r->get('/files/download/{id}',       'FilesController@download',      ['auth']);
    $r->get('/files/properties/{id}',     'FilesController@properties',    ['auth']);
    $r->post('/files/folder',             'FilesController@createFolder',  ['auth', 'csrf']);
    $r->post('/files/textfile',           'FilesController@createTextFile',['auth', 'csrf']);
    $r->post('/files/upload',             'FilesController@upload',        ['auth', 'csrf']);
    $r->post('/files/rename',             'FilesController@rename',        ['auth', 'csrf']);
    $r->post('/files/copy',               'FilesController@copy',          ['auth', 'csrf']);
    $r->post('/files/move',               'FilesController@move',          ['auth', 'csrf']);
    $r->post('/files/delete',             'FilesController@delete',        ['auth', 'csrf']);
    $r->post('/files/restore',            'FilesController@restore',       ['auth', 'csrf']);
    $r->post('/files/purge',              'FilesController@purge',         ['auth', 'csrf']);
    $r->post('/files/empty-trash',        'FilesController@emptyTrash',    ['auth', 'csrf']);

    // Terminal
    $r->get('/terminal',                  'TerminalController@index',      ['auth']);
    $r->post('/terminal/execute',         'TerminalController@execute',    ['auth', 'csrf']);
    $r->post('/terminal/clear',           'TerminalController@clear',      ['auth', 'csrf']);

    // Editor
    $r->get('/editor',                    'EditorController@index',        ['auth']);
    $r->post('/editor/open',              'EditorController@open',         ['auth', 'csrf']);
    $r->post('/editor/save',              'EditorController@save',         ['auth', 'csrf']);
    $r->post('/editor/close-tab',         'EditorController@closeTab',     ['auth', 'csrf']);
    $r->post('/editor/fullscreen',        'EditorController@fullscreen',   ['auth', 'csrf']);
    $r->post('/editor/rename',            'EditorController@rename',       ['auth', 'csrf']);
    $r->post('/editor/save-as',           'EditorController@saveAs',       ['auth', 'csrf']);

    // Notes
    $r->get('/notes',                     'NotesController@index',         ['auth']);
    $r->get('/notes/new',                 'NotesController@createForm',    ['auth']);
    $r->post('/notes',                    'NotesController@store',         ['auth', 'csrf']);
    $r->get('/notes/{id}/edit',           'NotesController@edit',          ['auth']);
    $r->post('/notes/{id}',               'NotesController@update',        ['auth', 'csrf']);
    $r->post('/notes/{id}/delete',        'NotesController@delete',        ['auth', 'csrf']);
    $r->post('/notes/{id}/pin',           'NotesController@togglePin',     ['auth', 'csrf']);
    $r->post('/desktop/apps/notes/new',      'NotesController@openCreate',     ['auth', 'csrf']);
    $r->post('/desktop/apps/notes/edit',     'NotesController@openEdit',       ['auth', 'csrf']);
    $r->post('/desktop/apps/notes/list',     'NotesController@openList',       ['auth', 'csrf']);

    // Calculator
    $r->get('/calculator',                'CalculatorController@index',    ['auth']);
    $r->post('/calculator/evaluate',      'CalculatorController@evaluate', ['auth', 'csrf']);

    // Calendar
    $r->get('/calendar',                          'CalendarController@month',      ['auth']);
    $r->get('/calendar/list',                     'CalendarController@list',       ['auth']);
    $r->get('/calendar/events/new',               'CalendarController@createForm', ['auth']);
    $r->post('/calendar/events',                  'CalendarController@store',      ['auth', 'csrf']);
    $r->get('/calendar/events/{id}/edit',         'CalendarController@edit',       ['auth']);
    $r->post('/calendar/events/{id}',             'CalendarController@update',     ['auth', 'csrf']);
    $r->post('/calendar/events/{id}/delete',      'CalendarController@delete',     ['auth', 'csrf']);

    // Gallery
    $r->get('/gallery',                   'GalleryController@index',       ['auth']);
    $r->get('/gallery/{id}',              'GalleryController@view',        ['auth']);
    $r->get('/gallery/image/{id}',        'GalleryController@serve',       ['auth']);
    $r->post('/gallery/upload',           'GalleryController@upload',      ['auth', 'csrf']);
    $r->post('/gallery/{id}/delete',      'GalleryController@delete',      ['auth', 'csrf']);

    // Settings
    $r->get('/settings',                              'SettingsController@index',            ['auth']);
    $r->get('/settings/appearance',                   'SettingsController@appearance',       ['auth']);
    $r->post('/settings/appearance',                  'SettingsController@saveAppearance',   ['auth', 'csrf']);
    $r->get('/settings/personalization',              'SettingsController@personalization',  ['auth']);
    $r->post('/settings/personalization',             'SettingsController@savePersonalization', ['auth', 'csrf']);
    $r->get('/settings/system',                       'SettingsController@system',           ['auth']);
    $r->get('/settings/notifications',                'SettingsController@notifications',    ['auth']);
    $r->post('/settings/notifications',               'SettingsController@saveNotifications',['auth', 'csrf']);
    $r->get('/settings/security',                     'SettingsController@security',         ['auth']);
    $r->post('/settings/security/password',           'SettingsController@changePassword',   ['auth', 'csrf']);
    $r->post('/settings/security/sessions/{id}/revoke','SettingsController@revokeSession',   ['auth', 'csrf']);

    // Monitor / About / Notifications
    $r->get('/monitor',                   'MonitorController@index',       ['auth']);
    $r->get('/about',                     'AboutController@index',         ['auth']);
    $r->get('/notifications',             'NotificationsController@index', ['auth']);
    $r->post('/notifications/read-all',   'NotificationsController@markAllRead', ['auth', 'csrf']);
    $r->post('/notifications/{id}/read',  'NotificationsController@markRead',    ['auth', 'csrf']);
    $r->post('/notifications/{id}/delete','NotificationsController@delete',      ['auth', 'csrf']);

    // Admin
    $r->get('/admin',                     'Admin\\DashboardController@index',      ['auth', 'admin']);
    $r->get('/admin/users',               'Admin\\UsersController@index',          ['auth', 'admin']);
    $r->get('/admin/users/{id}',          'Admin\\UsersController@show',           ['auth', 'admin']);
    $r->post('/admin/users/{id}/block',   'Admin\\UsersController@block',          ['auth', 'admin', 'csrf']);
    $r->post('/admin/users/{id}/unblock', 'Admin\\UsersController@unblock',        ['auth', 'admin', 'csrf']);
    $r->post('/admin/users/{id}/role',    'Admin\\UsersController@changeRole',     ['auth', 'admin', 'csrf']);
    $r->get('/admin/system',              'Admin\\SystemController@index',         ['auth', 'admin']);
    $r->get('/admin/logs/logins',         'Admin\\LogsController@logins',          ['auth', 'admin']);
    $r->get('/admin/logs/activity',       'Admin\\LogsController@activity',        ['auth', 'admin']);
    $r->get('/admin/logs/admin',          'Admin\\LogsController@adminOps',        ['auth', 'admin']);
};
