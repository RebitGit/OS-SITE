<div style="padding: 20px; max-width: 700px; margin: 0 auto;">
    <h2 style="margin: 0 0 20px;">Appearance</h2>
    <form method="POST" action="/settings/appearance">
        <?= csrf_field() ?>
        <div class="field">
            <label>Тема</label>
            <select name="theme" style="padding:10px;border-radius:8px;background:rgba(255,255,255,0.03);border:1px solid rgba(108,140,255,0.2);color:var(--text-0);">
                <?php foreach (['dark'=>'Dark','midnight'=>'Midnight','aurora'=>'Aurora','light'=>'Light'] as $k=>$v): ?>
                    <option value="<?= $k ?>" <?= ($settings['theme'] ?? 'dark') === $k ? 'selected' : '' ?>><?= $v ?></option>
                <?php endforeach; ?>
            </select>
        </div>
        <div class="field">
            <label>Акцентный цвет (HEX)</label>
            <input type="text" name="accent_color" value="<?= e($settings['accent_color'] ?? '#6C8CFF') ?>" pattern="^#[0-9A-Fa-f]{6}$" placeholder="#6C8CFF">
        </div>
        <div class="field">
            <label>Дополнительный акцент (HEX)</label>
            <input type="text" name="secondary_accent" value="<?= e($settings['secondary_accent'] ?? '#9B7CFF') ?>" pattern="^#[0-9A-Fa-f]{6}$">
        </div>
        <div class="field">
            <label>Обои</label>
            <select name="wallpaper" style="padding:10px;border-radius:8px;background:rgba(255,255,255,0.03);border:1px solid rgba(108,140,255,0.2);color:var(--text-0);">
                <?php foreach (['aurora'=>'Aurora','nebula'=>'Nebula','mesh'=>'Mesh','solid'=>'Solid'] as $k=>$v): ?>
                    <option value="<?= $k ?>" <?= ($settings['wallpaper'] ?? 'aurora') === $k ? 'selected' : '' ?>><?= $v ?></option>
                <?php endforeach; ?>
            </select>
        </div>
        <div class="field">
            <label>Прозрачность интерфейса: <?= (int) ($settings['ui_opacity'] ?? 92) ?>%</label>
            <input type="range" name="ui_opacity" min="60" max="100" value="<?= (int) ($settings['ui_opacity'] ?? 92) ?>" style="width:100%;">
        </div>
        <div class="field">
            <label>Размер элементов</label>
            <select name="ui_scale" style="padding:10px;border-radius:8px;background:rgba(255,255,255,0.03);border:1px solid rgba(108,140,255,0.2);color:var(--text-0);">
                <?php foreach (['compact'=>'Компактный','normal'=>'Обычный','comfortable'=>'Комфортный'] as $k=>$v): ?>
                    <option value="<?= $k ?>" <?= ($settings['ui_scale'] ?? 'normal') === $k ? 'selected' : '' ?>><?= $v ?></option>
                <?php endforeach; ?>
            </select>
        </div>
        <div class="field">
            <label>Панель задач</label>
            <select name="taskbar_position" style="padding:10px;border-radius:8px;background:rgba(255,255,255,0.03);border:1px solid rgba(108,140,255,0.2);color:var(--text-0);">
                <option value="bottom" <?= ($settings['taskbar_position'] ?? 'bottom') === 'bottom' ? 'selected' : '' ?>>Снизу</option>
                <option value="top" <?= ($settings['taskbar_position'] ?? '') === 'top' ? 'selected' : '' ?>>Сверху</option>
            </select>
        </div>
        <button type="submit" class="btn btn--primary">Сохранить</button>
        <a href="/settings" class="btn btn--ghost">← Назад</a>
    </form>
</div>
