<?php
$section = $section ?? 'appearance';
$settings = $settings ?? [];
$storage = $storage ?? ['files' => 0, 'folders' => 0, 'trash' => 0, 'used_bytes' => 0, 'free_bytes' => 0, 'limit_bytes' => 0, 'percent_used' => 0];
$user = $user ?? null;
$sessions = $sessions ?? [];
$logins = $logins ?? [];
$currentSid = $currentSid ?? '';
?>
<style>
.settings { display: grid; grid-template-columns: 200px 1fr; height: 100%; min-height: 0; font-size: 13px; }
.settings__sidebar { background: rgba(15,22,35,0.65); border-right: 1px solid rgba(108,140,255,0.15); padding: 12px 8px; overflow-y: auto; }
.settings__nav-title { font-size: 10px; text-transform: uppercase; color: var(--text-1); letter-spacing: 0.08em; margin: 10px 6px 6px; }
.settings__nav-link { display: flex; align-items: center; gap: 8px; padding: 8px 10px; border-radius: 8px; color: var(--text-1); text-decoration: none; font-size: 12px; border: none; background: transparent; width: 100%; text-align: left; cursor: pointer; font-family: inherit; transition: all .15s; margin-bottom: 2px; }
.settings__nav-link:hover { background: rgba(108,140,255,0.1); color: var(--text-0); }
.settings__nav-link.is-active { background: rgba(108,140,255,0.18); color: var(--text-0); }
.settings__main { overflow-y: auto; padding: 24px; min-width: 0; }
.settings__section { max-width: 700px; margin: 0 auto; }
.settings__section h2 { margin: 0 0 20px; font-size: 20px; }
.settings__group { margin-bottom: 24px; padding: 16px; background: rgba(21,30,45,0.85); border: 1px solid rgba(108,140,255,0.15); border-radius: 12px; }
.settings__group h3 { margin: 0 0 14px; font-size: 13px; text-transform: uppercase; letter-spacing: 0.06em; color: var(--text-1); font-weight: 600; }
.settings__row { display: flex; align-items: center; gap: 12px; margin-bottom: 12px; }
.settings__row label { flex: 0 0 160px; font-size: 12px; color: var(--text-1); }
.settings__row input[type="text"],
.settings__row input[type="password"],
.settings__row input[type="number"],
.settings__row input[type="email"],
.settings__row select,
.settings__row textarea {
    flex: 1; padding: 8px 12px;
    background: rgba(255,255,255,0.03);
    border: 1px solid rgba(108,140,255,0.2);
    border-radius: 8px; color: var(--text-0);
    font-size: 13px; font-family: inherit;
}
.settings__row input[type="checkbox"] { width: 18px; height: 18px; }
.settings__row textarea { resize: vertical; min-height: 80px; }
.settings__row input:focus, .settings__row select:focus, .settings__row textarea:focus { outline: none; border-color: var(--accent); box-shadow: 0 0 0 3px rgba(108,140,255,0.15); }
.settings__actions { display: flex; gap: 8px; margin-top: 16px; }
.settings__stat { display: flex; justify-content: space-between; padding: 8px 0; border-bottom: 1px solid rgba(108,140,255,0.08); font-size: 13px; }
.settings__stat:last-child { border-bottom: none; }
.settings__stat-label { color: var(--text-1); }
.settings__stat-value { font-weight: 600; }
.settings__badge { display: inline-block; padding: 2px 8px; border-radius: 4px; font-size: 11px; font-weight: 600; }
.settings__badge--success { background: rgba(69,214,160,0.15); color: #45D6A0; }
.settings__badge--danger { background: rgba(255,100,124,0.15); color: #FF647C; }
.settings__session { padding: 10px 0; border-bottom: 1px solid rgba(108,140,255,0.08); display: flex; justify-content: space-between; align-items: center; gap: 12px; }
.settings__session-info { flex: 1; font-size: 12px; }
.settings__session-ip { font-weight: 600; font-size: 13px; }
.settings__session-meta { color: var(--text-1); font-size: 11px; margin-top: 2px; }
.settings__login-row { display: flex; justify-content: space-between; padding: 6px 0; font-size: 12px; border-bottom: 1px solid rgba(108,140,255,0.05); }
.settings__progress { height: 8px; background: rgba(108,140,255,0.15); border-radius: 4px; overflow: hidden; margin-top: 8px; }
.settings__progress-fill { height: 100%; background: linear-gradient(90deg, var(--accent), var(--accent-2)); border-radius: 4px; }
</style>

<div class="settings">
    <aside class="settings__sidebar">
        <div class="settings__nav-title">Настройки</div>
        <?php
        $sections = [
            'appearance'      => ['🎨', 'Appearance'],
            'personalization' => ['👤', 'Personalization'],
            'system'          => ['💻', 'System'],
            'notifications'   => ['��', 'Notifications'],
            'security'        => ['🔐', 'Security'],
            'about'           => ['ℹ️', 'About'],
        ];
        foreach ($sections as $key => [$icon, $label]):
        ?>
            <form method="POST" action="/desktop/apps/settings/section" style="margin:0;">
                <?= csrf_field() ?>
                <input type="hidden" name="section" value="<?= $key ?>">
                <button type="submit" class="settings__nav-link <?= $section === $key ? 'is-active' : '' ?>">
                    <span><?= $icon ?></span><span><?= $label ?></span>
                </button>
            </form>
        <?php endforeach; ?>
    </aside>

    <section class="settings__main">
        <?php if ($section === 'appearance'): ?>
            <div class="settings__section">
                <h2>🎨 Appearance</h2>
                <form method="POST" action="/desktop/apps/settings/appearance">
                    <?= csrf_field() ?>
                    <div class="settings__group">
                        <h3>Тема оформления</h3>
                        <div class="settings__row">
                            <label>Тема</label>
                            <select name="theme">
                                <?php foreach (['dark'=>'Dark','midnight'=>'Midnight','aurora'=>'Aurora','light'=>'Light'] as $k=>$v): ?>
                                    <option value="<?= $k ?>" <?= ($settings['theme'] ?? 'dark') === $k ? 'selected' : '' ?>><?= $v ?></option>
                                <?php endforeach; ?>
                            </select>
                        </div>
                        <div class="settings__row">
                            <label>Обои</label>
                            <select name="wallpaper">
                                <?php foreach (['aurora'=>'Aurora','nebula'=>'Nebula','mesh'=>'Mesh','solid'=>'Solid'] as $k=>$v): ?>
                                    <option value="<?= $k ?>" <?= ($settings['wallpaper'] ?? 'aurora') === $k ? 'selected' : '' ?>><?= $v ?></option>
                                <?php endforeach; ?>
                            </select>
                        </div>
                    </div>
                    <div class="settings__group">
                        <h3>Цвета</h3>
                        <div class="settings__row">
                            <label>Акцент (HEX)</label>
                            <input type="text" name="accent_color" value="<?= e($settings['accent_color'] ?? '#6C8CFF') ?>" pattern="^#[0-9A-Fa-f]{6}$">
                        </div>
                        <div class="settings__row">
                            <label>Дополнительный акцент</label>
                            <input type="text" name="secondary_accent" value="<?= e($settings['secondary_accent'] ?? '#9B7CFF') ?>" pattern="^#[0-9A-Fa-f]{6}$">
                        </div>
                    </div>
                    <div class="settings__group">
                        <h3>Интерфейс</h3>
                        <div class="settings__row">
                            <label>Прозрачность (%)</label>
                            <input type="number" name="ui_opacity" min="60" max="100" value="<?= (int) ($settings['ui_opacity'] ?? 92) ?>">
                        </div>
                        <div class="settings__row">
                            <label>Масштаб</label>
                            <select name="ui_scale">
                                <option value="compact" <?= ($settings['ui_scale'] ?? 'normal') === 'compact' ? 'selected' : '' ?>>Компактный</option>
                                <option value="normal" <?= ($settings['ui_scale'] ?? 'normal') === 'normal' ? 'selected' : '' ?>>Обычный</option>
                                <option value="comfortable" <?= ($settings['ui_scale'] ?? 'normal') === 'comfortable' ? 'selected' : '' ?>>Комфортный</option>
                            </select>
                        </div>
                                                <div class="settings__row">
                            <label>Часовой пояс</label>
                            <select name="timezone">
                                <option value="Europe/Moscow" <?= ($settings['timezone'] ?? 'Europe/Moscow') === 'Europe/Moscow' ? 'selected' : '' ?>>Москва (UTC+3)</option>
                                <option value="Europe/Kaliningrad" <?= ($settings['timezone'] ?? '') === 'Europe/Kaliningrad' ? 'selected' : '' ?>>Калининград (UTC+2)</option>
                                <option value="Europe/Samara" <?= ($settings['timezone'] ?? '') === 'Europe/Samara' ? 'selected' : '' ?>>Самара (UTC+4)</option>
                                <option value="Asia/Yekaterinburg" <?= ($settings['timezone'] ?? '') === 'Asia/Yekaterinburg' ? 'selected' : '' ?>>Екатеринбург (UTC+5)</option>
                                <option value="Asia/Omsk" <?= ($settings['timezone'] ?? '') === 'Asia/Omsk' ? 'selected' : '' ?>>Омск (UTC+6)</option>
                                <option value="Asia/Krasnoyarsk" <?= ($settings['timezone'] ?? '') === 'Asia/Krasnoyarsk' ? 'selected' : '' ?>>Красноярск (UTC+7)</option>
                                <option value="Asia/Irkutsk" <?= ($settings['timezone'] ?? '') === 'Asia/Irkutsk' ? 'selected' : '' ?>>Иркутск (UTC+8)</option>
                                <option value="Asia/Yakutsk" <?= ($settings['timezone'] ?? '') === 'Asia/Yakutsk' ? 'selected' : '' ?>>Якутск (UTC+9)</option>
                                <option value="Asia/Vladivostok" <?= ($settings['timezone'] ?? '') === 'Asia/Vladivostok' ? 'selected' : '' ?>>Владивосток (UTC+10)</option>
                                <option value="Asia/Magadan" <?= ($settings['timezone'] ?? '') === 'Asia/Magadan' ? 'selected' : '' ?>>Магадан (UTC+11)</option>
                                <option value="Asia/Kamchatka" <?= ($settings['timezone'] ?? '') === 'Asia/Kamchatka' ? 'selected' : '' ?>>Камчатка (UTC+12)</option>
                                <option value="UTC" <?= ($settings['timezone'] ?? '') === 'UTC' ? 'selected' : '' ?>>UTC</option>
                            </select>
                        </div>
                        <div class="settings__row">
                            <label>Панель задач</label>
                            <select name="taskbar_position">
                                <option value="bottom" <?= ($settings['taskbar_position'] ?? 'bottom') === 'bottom' ? 'selected' : '' ?>>Снизу</option>
                                <option value="top" <?= ($settings['taskbar_position'] ?? '') === 'top' ? 'selected' : '' ?>>Сверху</option>
                            </select>
                        </div>
                    </div>
                    <div class="settings__actions">
                        <button type="submit" class="btn btn--primary">💾 Сохранить</button>
                    </div>
                </form>
            </div>

        <?php elseif ($section === 'personalization'): ?>
            <div class="settings__section">
                <h2>👤 Personalization</h2>
                <form method="POST" action="/desktop/apps/settings/personalization">
                    <?= csrf_field() ?>
                    <div class="settings__group">
                        <h3>Профиль</h3>
                        <div class="settings__row">
                            <label>Отображаемое имя</label>
                            <input type="text" name="display_name" value="<?= e($user['display_name'] ?? '') ?>" maxlength="64">
                        </div>
                        <div class="settings__row">
                            <label>О себе</label>
                            <textarea name="bio" maxlength="500"><?= e($user['bio'] ?? '') ?></textarea>
                        </div>
                        <div class="settings__row">
                            <label>Аватар (эмодзи)</label>
                            <input type="text" name="avatar_path" value="<?= e($user['avatar_path'] ?? '') ?>" maxlength="8" placeholder="😎">
                        </div>
                    </div>
                    <div class="settings__actions">
                        <button type="submit" class="btn btn--primary">💾 Сохранить</button>
                    </div>
                </form>
            </div>

        <?php elseif ($section === 'system'): ?>
            <div class="settings__section">
                <h2>💻 System</h2>
                <div class="settings__group">
                    <h3>О системе</h3>
                    <div class="settings__stat"><span class="settings__stat-label">NEXUS OS</span><span class="settings__stat-value">v1.0.0</span></div>
                    <div class="settings__stat"><span class="settings__stat-label">PHP</span><span class="settings__stat-value"><?= e(PHP_VERSION) ?></span></div>
                    <div class="settings__stat"><span class="settings__stat-label">Server API</span><span class="settings__stat-value"><?= e(PHP_SAPI) ?></span></div>
                    <div class="settings__stat"><span class="settings__stat-label">JavaScript</span><span class="settings__stat-value">❌ Не используется</span></div>
                </div>
                <div class="settings__group">
                    <h3>Пользователь</h3>
                    <div class="settings__stat"><span class="settings__stat-label">Username</span><span class="settings__stat-value"><?= e($user['username'] ?? '') ?></span></div>
                    <div class="settings__stat"><span class="settings__stat-label">Email</span><span class="settings__stat-value"><?= e($user['email'] ?? '') ?></span></div>
                    <div class="settings__stat"><span class="settings__stat-label">Роль</span><span class="settings__stat-value"><?= e($user['role'] ?? 'user') ?></span></div>
                    <div class="settings__stat"><span class="settings__stat-label">Дата регистрации</span><span class="settings__stat-value"><?= e($user['created_at'] ?? '') ?></span></div>
                    <div class="settings__stat"><span class="settings__stat-label">Последний вход</span><span class="settings__stat-value"><?= e($user['last_login_at'] ?? '—') ?></span></div>
                </div>
                <div class="settings__group">
                    <h3>Хранилище</h3>
                    <div class="settings__stat"><span class="settings__stat-label">Файлов</span><span class="settings__stat-value"><?= (int) $storage['files'] ?></span></div>
                    <div class="settings__stat"><span class="settings__stat-label">Папок</span><span class="settings__stat-value"><?= (int) $storage['folders'] ?></span></div>
                    <div class="settings__stat"><span class="settings__stat-label">В корзине</span><span class="settings__stat-value"><?= (int) $storage['trash'] ?></span></div>
                    <div class="settings__stat"><span class="settings__stat-label">Занято</span><span class="settings__stat-value"><?= number_format($storage['used_bytes'] / 1024, 1) ?> КБ из <?= number_format($storage['limit_bytes'] / 1048576) ?> МБ</span></div>
                    <div class="settings__progress"><div class="settings__progress-fill" style="width: <?= min(100, (float) $storage['percent_used']) ?>%"></div></div>
                </div>
            </div>

        <?php elseif ($section === 'notifications'): ?>
            <div class="settings__section">
                <h2>🔔 Notifications</h2>
                <form method="POST" action="/desktop/apps/settings/notifications">
                    <?= csrf_field() ?>
                    <div class="settings__group">
                        <h3>Поведение</h3>
                        <div class="settings__row"><label><input type="checkbox" name="notif_toast_enabled" value="1" <?= !empty($settings['notif_toast_enabled']) ? 'checked' : '' ?>> Toast-уведомления</label></div>
                        <div class="settings__row"><label><input type="checkbox" name="notif_sound_enabled" value="1" <?= !empty($settings['notif_sound_enabled']) ? 'checked' : '' ?>> Звуковые уведомления</label></div>
                        <div class="settings__row"><label><input type="checkbox" name="show_clock_seconds" value="1" <?= !empty($settings['show_clock_seconds']) ? 'checked' : '' ?>> Показывать секунды в часах</label></div>
                    </div>
                    <div class="settings__group">
                        <h3>Лимиты</h3>
                        <div class="settings__row"><label>Лимит истории</label><input type="number" name="notif_history_limit" min="10" max="200" value="<?= (int) ($settings['notif_history_limit'] ?? 50) ?>"></div>
                        <div class="settings__row"><label>Автоблокировка (мин)</label><input type="number" name="auto_lock_minutes" min="0" max="240" value="<?= (int) ($settings['auto_lock_minutes'] ?? 0) ?>"></div>
                    </div>
                    <div class="settings__actions">
                        <button type="submit" class="btn btn--primary">💾 Сохранить</button>
                    </div>
                </form>
            </div>

        <?php elseif ($section === 'security'): ?>
            <div class="settings__section">
                <h2>🔐 Security</h2>
                <div class="settings__group">
                    <h3>Смена пароля</h3>
                    <form method="POST" action="/desktop/apps/settings/password">
                        <?= csrf_field() ?>
                        <div class="settings__row"><label>Текущий пароль</label><input type="password" name="current_password" required></div>
                        <div class="settings__row"><label>Новый пароль</label><input type="password" name="password" required minlength="8"></div>
                        <div class="settings__row"><label>Повторите новый</label><input type="password" name="password_confirm" required minlength="8"></div>
                        <div class="settings__actions">
                            <button type="submit" class="btn btn--primary">Изменить пароль</button>
                        </div>
                    </form>
                </div>
                <div class="settings__group">
                    <h3>Активные сессии (<?= count($sessions) ?>)</h3>
                    <?php if (empty($sessions)): ?>
                        <div style="color: var(--text-1); font-size: 13px;">Нет активных сессий</div>
                    <?php else: ?>
                        <?php foreach ($sessions as $s): ?>
                            <div class="settings__session">
                                <div class="settings__session-info">
                                    <div class="settings__session-ip">
                                        <?= e($s['ip_address']) ?>
                                        <?php if ($s['session_id'] === $currentSid): ?>
                                            <span class="settings__badge settings__badge--success">текущая</span>
                                        <?php endif; ?>
                                    </div>
                                    <div class="settings__session-meta"><?= e(mb_substr($s['user_agent'], 0, 60)) ?></div>
                                    <div class="settings__session-meta">Активность: <?= e($s['last_activity']) ?></div>
                                </div>
                                <form method="POST" action="/desktop/apps/settings/sessions/<?= (int) $s['id'] ?>/revoke" style="margin:0;">
                                    <?= csrf_field() ?>
                                    <button type="submit" class="btn btn--ghost" style="padding:6px 12px;font-size:11px;color:#FF647C;">Отозвать</button>
                                </form>
                            </div>
                        <?php endforeach; ?>
                    <?php endif; ?>
                </div>
                <div class="settings__group">
                    <h3>История входов</h3>
                    <?php if (empty($logins)): ?>
                        <div style="color: var(--text-1); font-size: 13px;">Нет записей</div>
                    <?php else: ?>
                        <?php foreach ($logins as $l): ?>
                            <div class="settings__login-row">
                                <span><?= e($l['created_at']) ?></span>
                                <span class="settings__badge settings__badge--<?= (int) $l['success'] ? 'success' : 'danger' ?>"><?= (int) $l['success'] ? 'OK' : 'FAIL' ?></span>
                                <span style="color: var(--text-1);"><?= e($l['ip_address']) ?></span>
                            </div>
                        <?php endforeach; ?>
                    <?php endif; ?>
                </div>
            </div>

        <?php elseif ($section === 'about'): ?>
            <div class="settings__section" style="text-align: center;">
                <div style="font-size: 72px; margin-bottom: 16px;">🌌</div>
                <h2 style="font-size: 28px; background: linear-gradient(135deg, #6C8CFF, #9B7CFF); -webkit-background-clip: text; background-clip: text; color: transparent; display: inline-block;">NEXUS OS</h2>
                <p style="color: var(--text-1); margin: 0 0 24px;">Your digital universe.</p>
                <div class="settings__group" style="text-align: left;">
                    <div class="settings__stat"><span class="settings__stat-label">Версия</span><span class="settings__stat-value">1.0.0</span></div>
                    <div class="settings__stat"><span class="settings__stat-label">Стек</span><span class="settings__stat-value">PHP 8.2 + MySQL + HTML5 + CSS3</span></div>
                    <div class="settings__stat"><span class="settings__stat-label">JavaScript</span><span class="settings__stat-value">❌ Не используется</span></div>
                    <div class="settings__stat"><span class="settings__stat-label">Приложений</span><span class="settings__stat-value">10</span></div>
                </div>
                <p style="font-size: 12px; color: var(--text-1); line-height: 1.6; margin-top: 20px;">
                    NEXUS OS — браузерная имитация операционной системы,<br>
                    построенная на PHP, HTML и CSS без JavaScript.
                </p>
            </div>
        <?php endif; ?>
    </section>
</div>
