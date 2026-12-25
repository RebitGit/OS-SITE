<div style="padding: 24px; height: 100%; display: flex; flex-direction: column;">
    <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:16px;">
        <div>
            <h2 style="margin:0 0 4px;"><?= e($file['name']) ?></h2>
            <div style="font-size:12px;color:var(--text-1);">
                <?= e($file['mime_type'] ?? '') ?> · <?= number_format((int) $file['size_bytes']) ?> байт · <?= e($file['created_at']) ?>
            </div>
        </div>
        <div style="display:flex;gap:8px;">
            <a href="/files/download/<?= (int) $file['id'] ?>" class="files__btn files__btn--primary">⬇ Скачать</a>
            <a href="/files" class="files__btn">← К списку</a>
        </div>
    </div>

    <?php if ($isText): ?>
        <pre style="flex:1;overflow:auto;padding:16px;background:rgba(15,22,35,0.7);border:1px solid rgba(108,140,255,0.15);border-radius:12px;font-family:var(--font-mono);font-size:13px;line-height:1.6;color:var(--text-0);white-space:pre-wrap;word-break:break-word;margin:0;"><?= e($content) ?></pre>
    <?php else: ?>
        <div style="flex:1;display:grid;place-items:center;background:rgba(15,22,35,0.7);border:1px solid rgba(108,140,255,0.15);border-radius:12px;color:var(--text-1);">
            <div style="text-align:center;">
                <div style="font-size:48px;margin-bottom:12px;">📄</div>
                <div>Бинарный файл. Скачайте для просмотра.</div>
            </div>
        </div>
    <?php endif; ?>
</div>
