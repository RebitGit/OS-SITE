<div style="padding: 32px; max-width: 600px; margin: 0 auto;">
    <h2 style="margin:0 0 8px;">Свойства: <?= e($file['name']) ?></h2>
    <p style="color:var(--text-1);margin:0 0 24px;">ID: #<?= (int) $file['id'] ?></p>

    <div style="display:grid;grid-template-columns:140px 1fr;gap:12px 16px;padding:20px;background:rgba(15,22,35,0.6);border:1px solid rgba(108,140,255,0.15);border-radius:12px;">
        <div style="color:var(--text-1);">Тип</div>
        <div><?= $file['kind'] === 'folder' ? '📁 Папка' : '📄 Файл' ?></div>

        <div style="color:var(--text-1);">Имя</div>
        <div><?= e($file['name']) ?></div>

        <?php if ($file['extension']): ?>
        <div style="color:var(--text-1);">Расширение</div>
        <div>.<?= e($file['extension']) ?></div>
        <?php endif; ?>

        <?php if ($file['mime_type']): ?>
        <div style="color:var(--text-1);">MIME</div>
        <div><?= e($file['mime_type']) ?></div>
        <?php endif; ?>

        <div style="color:var(--text-1);">Размер</div>
        <div><?= number_format((int) $file['size_bytes']) ?> байт</div>

        <div style="color:var(--text-1);">Создан</div>
        <div><?= e($file['created_at']) ?></div>

        <div style="color:var(--text-1);">Изменён</div>
        <div><?= e($file['updated_at']) ?></div>

        <div style="color:var(--text-1);">ID папки</div>
        <div><?= $file['parent_id'] !== null ? (int) $file['parent_id'] : '—' ?></div>

        <?php if ($file['storage_name']): ?>
        <div style="color:var(--text-1);">Storage name</div>
        <div style="font-family:var(--font-mono);font-size:11px;color:var(--text-1);"><?= e($file['storage_name']) ?></div>
        <?php endif; ?>
    </div>

    <div style="margin-top:20px;display:flex;gap:8px;">
        <?php if ($file['kind'] === 'file'): ?>
            <a href="/files/download/<?= (int) $file['id'] ?>" class="files__btn files__btn--primary">⬇ Скачать</a>
            <a href="/files/view/<?= (int) $file['id'] ?>" class="files__btn">👁 Просмотр</a>
        <?php endif; ?>
        <a href="/files" class="files__btn">← К списку файлов</a>
    </div>
</div>
