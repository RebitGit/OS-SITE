<div style="padding: 20px; max-width: 700px; margin: 0 auto;">
    <h2 style="margin: 0 0 20px;">Notifications</h2>
    <form method="POST" action="/settings/notifications">
        <?= csrf_field() ?>
        <label style="display:flex;gap:8px;align-items:center;margin-bottom:12px;">
            <input type="checkbox" name="notif_toast_enabled" value="1" <?= !empty($settings['notif_toast_enabled']) ? 'checked' : '' ?>>
            Показывать toast-уведомления
        </label>
        <label style="display:flex;gap:8px;align-items:center;margin-bottom:12px;">
            <input type="checkbox" name="notif_sound_enabled" value="1" <?= !empty($settings['notif_sound_enabled']) ? 'checked' : '' ?>>
            Звуковые уведомления
        </label>
        <label style="display:flex;gap:8px;align-items:center;margin-bottom:12px;">
            <input type="checkbox" name="show_clock_seconds" value="1" <?= !empty($settings['show_clock_seconds']) ? 'checked' : '' ?>>
            Показывать секунды в часах
        </label>
        <div class="field">
            <label>Лимит истории уведомлений</label>
            <input type="number" name="notif_history_limit" min="10" max="200" value="<?= (int) ($settings['notif_history_limit'] ?? 50) ?>">
        </div>
        <div class="field">
            <label>Автоблокировка (минут, 0 = выкл)</label>
            <input type="number" name="auto_lock_minutes" min="0" max="240" value="<?= (int) ($settings['auto_lock_minutes'] ?? 0) ?>">
        </div>
        <button type="submit" class="btn btn--primary">Сохранить</button>
        <a href="/settings" class="btn btn--ghost">← Назад</a>
    </form>
</div>
