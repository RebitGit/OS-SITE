<?php
$notes = $notes ?? [];
$mode = $mode ?? 'list';
$note = $note ?? null;
$category = $category ?? 'all';
$search = $search ?? '';
?>
<style>
.notes-app { padding: 20px; }
.notes-toolbar { display: flex; gap: 8px; margin-bottom: 20px; flex-wrap: wrap; align-items: center; }
.notes-toolbar input, .notes-toolbar select { padding: 8px 12px; border-radius: 8px; background: rgba(255,255,255,0.03); border: 1px solid rgba(108,140,255,0.2); color: var(--text-0); font-size: 13px; font-family: inherit; }
.notes-grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(240px, 1fr)); gap: 12px; }
.note-card { padding: 16px; background: rgba(21,30,45,0.9); border: 1px solid rgba(108,140,255,0.15); border-radius: 12px; border-left: 3px solid #6C8CFF; display: flex; flex-direction: column; gap: 8px; transition: all .15s; }
.note-card:hover { border-color: var(--accent); box-shadow: var(--neon-glow); transform: translateY(-2px); }
.note-card__title { font-size: 15px; font-weight: 700; margin: 0; }
.note-card__body { font-size: 13px; color: var(--text-1); line-height: 1.5; max-height: 100px; overflow: hidden; white-space: pre-wrap; }
.note-card__meta { font-size: 11px; color: var(--text-1); }
.note-card__actions { display: flex; gap: 6px; margin-top: auto; padding-top: 8px; }
.note-card__actions a, .note-card__actions button { padding: 4px 10px; font-size: 12px; border-radius: 6px; background: rgba(108,140,255,0.1); border: 1px solid rgba(108,140,255,0.25); color: var(--text-0); cursor: pointer; text-decoration: none; font-family: inherit; }
.note-card__actions button:hover, .note-card__actions a:hover { background: rgba(108,140,255,0.2); }
.note-card__pin { color: #FFB86B; font-size: 14px; }

.notes-form { padding: 20px; max-width: 700px; margin: 0 auto; }
.notes-form__field { margin-bottom: 16px; }
.notes-form__field label { display: block; font-size: 11px; text-transform: uppercase; letter-spacing: 0.06em; color: var(--text-1); margin-bottom: 6px; font-weight: 600; }
.notes-form__field input[type="text"],
.notes-form__field textarea,
.notes-form__field select {
    width: 100%; padding: 10px 14px;
    background: rgba(255,255,255,0.03);
    border: 1px solid rgba(108,140,255,0.2);
    border-radius: 10px; color: var(--text-0);
    font-size: 13px; font-family: inherit; box-sizing: border-box;
}
.notes-form__field textarea { resize: vertical; min-height: 140px; }
.notes-form__actions { display: flex; gap: 8px; margin-top: 20px; }
</style>

<?php if ($mode === 'create' || $mode === 'edit'): ?>
<div class="notes-form">
    <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:20px;">
        <h2 style="margin:0;"><?= $mode === 'edit' ? 'Редактировать заметку' : 'Новая заметка' ?></h2>
        <form method="POST" action="/desktop/apps/notes/list" style="margin:0;">
            <?= csrf_field() ?>
            <button type="submit" class="btn btn--ghost">← К списку</button>
        </form>
    </div>
    <form method="POST" action="<?= $mode === 'edit' && $note ? '/notes/' . (int) $note['id'] : '/notes' ?>">
        <?= csrf_field() ?>
        <div class="notes-form__field">
            <label>Заголовок</label>
            <input type="text" name="title" value="<?= e($note['title'] ?? '') ?>" placeholder="Название заметки" maxlength="150">
        </div>
        <div class="notes-form__field">
            <label>Текст</label>
            <textarea name="body" placeholder="Текст заметки..."><?= e($note['body'] ?? '') ?></textarea>
        </div>
        <div class="notes-form__field">
            <label>Категория</label>
            <select name="category">
                <?php foreach (['general' => 'General', 'work' => 'Work', 'personal' => 'Personal', 'ideas' => 'Ideas'] as $k => $v): ?>
                    <option value="<?= $k ?>" <?= ($note['category'] ?? 'general') === $k ? 'selected' : '' ?>><?= $v ?></option>
                <?php endforeach; ?>
            </select>
        </div>
        <div class="notes-form__field">
            <label>Цвет</label>
            <select name="color">
                <?php foreach (['#6C8CFF' => 'Синий', '#9B7CFF' => 'Фиолетовый', '#45D6A0' => 'Зелёный', '#FFB86B' => 'Оранжевый', '#FF647C' => 'Красный'] as $hex => $label): ?>
                    <option value="<?= $hex ?>" <?= ($note['color'] ?? '#6C8CFF') === $hex ? 'selected' : '' ?>><?= $label ?></option>
                <?php endforeach; ?>
            </select>
        </div>
        <label style="display:flex;gap:8px;align-items:center;margin:12px 0;font-size:13px;">
            <input type="checkbox" name="is_pinned" value="1" <?= !empty($note['is_pinned']) ? 'checked' : '' ?>>
            Закрепить
        </label>
        <div class="notes-form__actions">
            <button type="submit" class="btn-neon">💾 Сохранить</button>
        </div>
    </form>
</div>
<?php else: ?>
<div class="notes-app">
    <div class="notes-toolbar">
        <form method="POST" action="/desktop/apps/notes/new" style="margin:0;">
            <?= csrf_field() ?>
            <button type="submit" class="btn-neon">+ Новая заметка</button>
        </form>
        <form method="GET" action="/notes" style="display:flex;gap:6px;margin:0;">
            <input type="text" name="q" value="<?= e($search) ?>" placeholder="Поиск...">
            <select name="category">
                <option value="all" <?= $category === 'all' ? 'selected' : '' ?>>Все</option>
                <option value="general" <?= $category === 'general' ? 'selected' : '' ?>>General</option>
                <option value="work" <?= $category === 'work' ? 'selected' : '' ?>>Work</option>
                <option value="personal" <?= $category === 'personal' ? 'selected' : '' ?>>Personal</option>
                <option value="ideas" <?= $category === 'ideas' ? 'selected' : '' ?>>Ideas</option>
            </select>
            <button type="submit" class="btn btn--ghost">Фильтр</button>
        </form>
    </div>

    <?php if (empty($notes)): ?>
        <div style="padding: 60px; text-align: center; color: var(--text-1);">
            <div style="font-size: 56px; margin-bottom: 16px;">📝</div>
            <p>Пока нет заметок. Создайте первую!</p>
        </div>
    <?php else: ?>
        <div class="notes-grid">
            <?php foreach ($notes as $n): ?>
                <div class="note-card" style="border-left-color: <?= e($n['color']) ?>;">
                    <h3 class="note-card__title">
                        <?php if ((int) $n['is_pinned']): ?><span class="note-card__pin">📌</span><?php endif; ?>
                        <?= e($n['title'] ?: 'Без названия') ?>
                    </h3>
                    <div class="note-card__body"><?= e(mb_substr($n['body'], 0, 200)) ?></div>
                    <div class="note-card__meta"><?= e($n['category']) ?> · <?= e(date('d.m.Y H:i', strtotime($n['updated_at']))) ?></div>
                    <div class="note-card__actions">
                        <form method="POST" action="/desktop/apps/notes/edit" style="margin:0;">
                            <?= csrf_field() ?>
                            <input type="hidden" name="id" value="<?= (int) $n['id'] ?>">
                            <button type="submit">✏ Редакт.</button>
                        </form>
                        <form method="POST" action="/notes/<?= (int) $n['id'] ?>/pin" style="margin:0;">
                            <?= csrf_field() ?>
                            <button type="submit">📌</button>
                        </form>
                        <form method="POST" action="/notes/<?= (int) $n['id'] ?>/delete" style="margin:0;">
                            <?= csrf_field() ?>
                            <button type="submit" style="color:#FF647C;">🗑</button>
                        </form>
                    </div>
                </div>
            <?php endforeach; ?>
        </div>
    <?php endif; ?>
</div>
<?php endif; ?>
