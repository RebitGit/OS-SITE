<div style="padding:24px;max-width:600px;margin:0 auto;">
    <h2 style="margin:0 0 16px;"><?= $event ? 'Редактировать событие' : 'Новое событие' ?></h2>
    <form method="POST" action="<?= $event ? '/calendar/events/' . (int) $event['id'] : '/calendar/events' ?>">
        <?= csrf_field() ?>
        <div class="field">
            <label>Название</label>
            <input type="text" name="title" value="<?= e($event['title'] ?? '') ?>" required>
        </div>
        <div class="field">
            <label>Описание</label>
            <textarea name="description" rows="3"><?= e($event['description'] ?? '') ?></textarea>
        </div>
        <div class="field">
            <label>Категория</label>
            <select name="category" style="padding:10px;border-radius:8px;background:rgba(255,255,255,0.03);border:1px solid rgba(108,140,255,0.2);color:var(--text-0);">
                <?php foreach (['general','work','personal','important','meeting'] as $c): ?>
                    <option value="<?= $c ?>" <?= ($event['category'] ?? 'general') === $c ? 'selected' : '' ?>><?= ucfirst($c) ?></option>
                <?php endforeach; ?>
            </select>
        </div>
        <div class="field">
            <label>Начало</label>
            <input type="datetime-local" name="starts_at" value="<?= e($event ? date('Y-m-d\TH:i', strtotime($event['starts_at'])) : date('Y-m-d\TH:i')) ?>" required>
        </div>
        <div class="field">
            <label>Окончание (опционально)</label>
            <input type="datetime-local" name="ends_at" value="<?= e($event && $event['ends_at'] ? date('Y-m-d\TH:i', strtotime($event['ends_at'])) : '') ?>">
        </div>
        <label style="display:flex;gap:8px;align-items:center;margin:12px 0;">
            <input type="checkbox" name="all_day" value="1" <?= !empty($event['all_day']) ? 'checked' : '' ?>>
            Весь день
        </label>
        <div style="display:flex;gap:8px;">
            <button type="submit" class="btn btn--primary">Сохранить</button>
            <a href="/calendar" class="btn btn--ghost">Отмена</a>
        </div>
    </form>
</div>
