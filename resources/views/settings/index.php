<div style="padding: 20px; max-width: 860px; margin: 0 auto;">
    <h2 style="margin: 0 0 20px;">Системные настройки</h2>
    <div style="display:grid;grid-template-columns:repeat(auto-fill,minmax(220px,1fr));gap:12px;">
        <?php foreach ([
            ['/settings/appearance', '🎨', 'Appearance', 'Темы, обои, цвета'],
            ['/settings/personalization', '👤', 'Personalization', 'Имя, био, аватар'],
            ['/settings/system', '💻', 'System Info', 'Версия, хранилище'],
            ['/settings/notifications', '🔔', 'Notifications', 'Настройки уведомлений'],
            ['/settings/security', '🔐', 'Security', 'Пароль, сессии, история'],
        ] as [$url, $icon, $title, $desc]): ?>
            <a href="<?= $url ?>" style="padding:20px;background:rgba(21,30,45,0.85);border:1px solid rgba(108,140,255,0.15);border-radius:12px;text-decoration:none;color:var(--text-0);display:block;transition:all .15s;" onmouseover="this.style.borderColor='#6C8CFF'" onmouseout="this.style.borderColor='rgba(108,140,255,0.15)'">
                <div style="font-size:32px;margin-bottom:8px;"><?= $icon ?></div>
                <div style="font-weight:700;margin-bottom:4px;"><?= $title ?></div>
                <div style="font-size:12px;color:var(--text-1);"><?= $desc ?></div>
            </a>
        <?php endforeach; ?>
    </div>
</div>
