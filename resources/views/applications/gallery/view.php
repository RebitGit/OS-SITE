<div style="padding:20px;">
    <div style="display:flex;justify-content:space-between;margin-bottom:16px;">
        <h2 style="margin:0;"><?= e($image['title'] ?: $image['original_name']) ?></h2>
        <div style="display:flex;gap:8px;">
            <form method="POST" action="/gallery/<?= (int) $image['id'] ?>/delete" style="margin:0;">
                <?= csrf_field() ?>
                <button type="submit" class="btn btn--ghost" style="color:#FF647C;" onclick="return confirm('Удалить?');">🗑 Удалить</button>
            </form>
            <a href="/gallery" class="btn btn--ghost">← Галерея</a>
        </div>
    </div>
    <div style="display:grid;grid-template-columns:1fr 280px;gap:16px;">
        <div style="background:rgba(0,0,0,0.4);border-radius:12px;overflow:hidden;display:grid;place-items:center;min-height:400px;">
            <img src="/gallery/image/<?= (int) $image['id'] ?>" style="max-width:100%;max-height:70vh;display:block;" alt="<?= e($image['title']) ?>">
        </div>
        <div style="padding:16px;background:rgba(15,22,35,0.7);border:1px solid rgba(108,140,255,0.15);border-radius:12px;">
            <div style="font-size:12px;color:var(--text-1);margin-bottom:8px;">Свойства</div>
            <div style="font-size:13px;line-height:1.8;">
                <div><strong>Файл:</strong> <?= e($image['original_name']) ?></div>
                <div><strong>Тип:</strong> <?= e($image['mime_type']) ?></div>
                <div><strong>Размер:</strong> <?= number_format((int) $image['size_bytes']) ?> Б</div>
                <?php if ($image['width'] && $image['height']): ?>
                    <div><strong>Размеры:</strong> <?= (int) $image['width'] ?>×<?= (int) $image['height'] ?></div>
                <?php endif; ?>
                <div><strong>Категория:</strong> <?= e($image['category']) ?></div>
                <div><strong>Загружено:</strong> <?= e($image['created_at']) ?></div>
            </div>
        </div>
    </div>
</div>
