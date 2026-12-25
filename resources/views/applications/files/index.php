<?php
$userId = (int) \App\Core\Session::get('user_id');
$mode = $mode ?? 'browse';
$query = $query ?? '';
$type = $type ?? 'all';
$sort = $sort ?? 'name_asc';
$stats = $stats ?? ['folders' => 0, 'files' => 0, 'size' => 0, 'trash' => 0];
$breadcrumbs = $breadcrumbs ?? [];
$folderId = $folderId ?? null;
$current = $current ?? null;
$items = $items ?? [];
?>
<style>
.files { display: grid; grid-template-columns: 200px 1fr; height: 100%; min-height: 0; font-size: 13px; }
.files__sidebar { background: rgba(15,22,35,0.65); border-right: 1px solid rgba(108,140,255,0.15); padding: 12px 8px; overflow-y: auto; display: flex; flex-direction: column; gap: 2px; }
.files__nav-title { font-size: 10px; text-transform: uppercase; color: var(--text-1); letter-spacing: 0.08em; margin: 10px 6px 6px; }
.files__nav-link { display: flex; align-items: center; gap: 8px; padding: 8px 10px; border-radius: 8px; color: var(--text-1); text-decoration: none; font-size: 12px; transition: all .15s; border: none; background: transparent; width: 100%; text-align: left; cursor: pointer; font-family: inherit; }
.files__nav-link:hover { background: rgba(108,140,255,0.1); color: var(--text-0); }
.files__nav-link.is-active { background: rgba(108,140,255,0.18); color: var(--text-0); }
.files__nav-badge { margin-left: auto; font-size: 10px; background: rgba(108,140,255,0.2); padding: 1px 7px; border-radius: 10px; }
.files__stats { padding: 8px 10px; font-size: 11px; color: var(--text-1); line-height: 1.7; }
.files__main { display: flex; flex-direction: column; min-width: 0; min-height: 0; overflow: hidden; }
.files__toolbar { display: flex; align-items: center; gap: 8px; padding: 10px 14px; border-bottom: 1px solid rgba(108,140,255,0.15); background: rgba(15,22,35,0.5); flex-wrap: wrap; flex-shrink: 0; }
.files__breadcrumbs { display: flex; align-items: center; gap: 2px; font-size: 12px; flex-wrap: wrap; }
.files__crumb-btn { background: transparent; border: none; color: var(--text-1); padding: 4px 8px; border-radius: 6px; cursor: pointer; font-size: 12px; font-family: inherit; transition: all .15s; }
.files__crumb-btn:hover { background: rgba(108,140,255,0.1); color: var(--text-0); }
.files__crumb-btn--current { color: var(--text-0); font-weight: 600; cursor: default; }
.files__crumb-btn--current:hover { background: transparent; }
.files__crumb-sep { color: var(--text-1); opacity: 0.5; padding: 0 2px; }
.files__search { margin-left: auto; display: flex; gap: 4px; }
.files__search input { padding: 6px 10px; border-radius: 8px; background: rgba(255,255,255,0.03); border: 1px solid rgba(108,140,255,0.2); color: var(--text-0); font-size: 12px; width: 160px; font-family: inherit; }
.files__search input:focus { outline: none; border-color: var(--accent); }
.files__actions { display: flex; gap: 6px; padding: 10px 14px; border-bottom: 1px solid rgba(108,140,255,0.1); align-items: center; flex-wrap: wrap; flex-shrink: 0; }
.files__actions form { display: inline-flex; gap: 6px; align-items: center; margin: 0; }
.files__actions input[type="text"] { padding: 6px 10px; border-radius: 8px; background: rgba(255,255,255,0.03); border: 1px solid rgba(108,140,255,0.2); color: var(--text-0); font-size: 12px; width: 120px; font-family: inherit; }
.files__actions input[type="file"] { font-size: 11px; color: var(--text-1); max-width: 160px; }
.files__btn { display: inline-flex; align-items: center; gap: 4px; padding: 6px 10px; border-radius: 8px; background: rgba(108,140,255,0.1); border: 1px solid rgba(108,140,255,0.25); color: var(--text-0); cursor: pointer; font-size: 12px; font-weight: 500; transition: all .15s; text-decoration: none; font-family: inherit; white-space: nowrap; }
.files__btn:hover { background: rgba(108,140,255,0.2); border-color: var(--accent); }
.files__btn--primary { background: linear-gradient(135deg, var(--accent), var(--accent-2)); border: none; color: #fff; }
.files__btn--danger { background: rgba(255,100,124,0.1); border-color: rgba(255,100,124,0.3); color: var(--danger); }
.files__list { flex: 1; overflow-y: auto; padding: 8px 14px 12px; }
.files__empty { padding: 40px 20px; text-align: center; color: var(--text-1); font-size: 13px; }
.files__empty-icon { font-size: 48px; opacity: 0.4; margin-bottom: 10px; }
.file-item { display: grid; grid-template-columns: 28px 1fr 70px 110px 140px; align-items: center; gap: 10px; padding: 8px 10px; border-radius: 8px; transition: background .15s; font-size: 12px; }
.file-item:hover { background: rgba(108,140,255,0.08); }
.file-item__icon { width: 24px; height: 24px; display: flex; align-items: center; justify-content: center; }
.file-item__icon svg { width: 18px; height: 18px; }
.file-item__icon--folder { color: #FFB86B; }
.file-item__icon--file { color: var(--accent); }
.file-item__name { color: var(--text-0); font-weight: 500; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
.files__folder-btn { background: transparent; border: none; color: var(--text-0); cursor: pointer; font-size: inherit; font-weight: 500; padding: 0; text-align: left; font-family: inherit; }
.files__folder-btn:hover { text-decoration: underline; }
.file-item__name a { color: inherit; text-decoration: none; }
.file-item__name a:hover { text-decoration: underline; }
.file-item__size { color: var(--text-1); font-size: 11px; text-align: right; }
.file-item__date { color: var(--text-1); font-size: 11px; }
.file-item__actions { display: flex; gap: 2px; justify-content: flex-end; }
.file-item__actions form { margin: 0; display: inline; }
.file-item__action { width: 26px; height: 26px; padding: 0; border-radius: 6px; border: none; background: transparent; color: var(--text-1); cursor: pointer; display: inline-grid; place-items: center; transition: all .15s; text-decoration: none; font-size: 13px; font-family: inherit; }
.file-item__action:hover { background: rgba(108,140,255,0.15); color: var(--text-0); }
.file-item__action--danger:hover { background: rgba(255,100,124,0.2); color: var(--danger); }
.files__hint { padding: 8px 14px; background: rgba(108,140,255,0.06); border-top: 1px solid rgba(108,140,255,0.1); font-size: 11px; color: var(--text-1); flex-shrink: 0; }
</style>

<div class="files">
    <aside class="files__sidebar">
        <div class="files__nav-title">Навигация</div>
        <form method="POST" action="/desktop/apps/files/browse" style="margin:0;">
            <?= csrf_field() ?>
            <button type="submit" class="files__nav-link <?= $mode === 'browse' && !$folderId ? 'is-active' : '' ?>">📁 Все файлы</button>
        </form>
        <form method="POST" action="/desktop/apps/files/search" style="margin:0;">
            <?= csrf_field() ?>
            <input type="hidden" name="q" value="<?= e($query) ?>">
            <button type="submit" class="files__nav-link <?= $mode === 'search' ? 'is-active' : '' ?>">🔍 Поиск</button>
        </form>
        <form method="POST" action="/desktop/apps/files/trash" style="margin:0;">
            <?= csrf_field() ?>
            <button type="submit" class="files__nav-link <?= $mode === 'trash' ? 'is-active' : '' ?>">
                🗑 Корзина
                <?php if (!empty($stats['trash'])): ?><span class="files__nav-badge"><?= (int) $stats['trash'] ?></span><?php endif; ?>
            </button>
        </form>
        <div class="files__nav-title">Хранилище</div>
        <div class="files__stats">
            📁 Папок: <?= (int) $stats['folders'] ?><br>
            📄 Файлов: <?= (int) $stats['files'] ?><br>
            💾 Занято: <?= number_format($stats['size'] / 1024, 1) ?> КБ
        </div>
    </aside>

    <section class="files__main">
        <div class="files__toolbar">
            <div class="files__breadcrumbs">
                <?php if ($mode === 'browse'): ?>
                    <form method="POST" action="/desktop/apps/files/browse" style="margin:0;display:inline;">
                        <?= csrf_field() ?>
                        <button type="submit" class="files__crumb-btn">🏠 Корень</button>
                    </form>
                    <?php foreach ($breadcrumbs as $bc): ?>
                        <?php if ((int) $bc['id'] === (int) ($folderId ?? 0)): ?>
                            <span class="files__crumb-btn files__crumb-btn--current"><?= e($bc['name'] === '/' ? 'Корень' : $bc['name']) ?></span>
                        <?php else: ?>
                            <span class="files__crumb-sep">›</span>
                            <form method="POST" action="/desktop/apps/files/open-folder" style="margin:0;display:inline;">
                                <?= csrf_field() ?>
                                <input type="hidden" name="folder_id" value="<?= (int) $bc['id'] ?>">
                                <button type="submit" class="files__crumb-btn"><?= e($bc['name'] === '/' ? 'Корень' : $bc['name']) ?></button>
                            </form>
                        <?php endif; ?>
                    <?php endforeach; ?>
                <?php elseif ($mode === 'search'): ?>
                    <span class="files__crumb-btn files__crumb-btn--current">🔍 Поиск: "<?= e($query) ?>"</span>
                <?php elseif ($mode === 'trash'): ?>
                    <span class="files__crumb-btn files__crumb-btn--current">🗑 Корзина</span>
                <?php endif; ?>
            </div>
            <form method="POST" action="/desktop/apps/files/search" class="files__search">
                <?= csrf_field() ?>
                <input type="text" name="q" value="<?= e($query) ?>" placeholder="Поиск файлов...">
                <button type="submit" class="files__btn">Найти</button>
            </form>
        </div>

        <?php if ($mode === 'browse'): ?>
        <div class="files__actions">
            <form method="POST" action="/files/folder">
                <?= csrf_field() ?>
                <input type="hidden" name="parent_id" value="<?= $folderId ?>">
                <input type="text" name="name" placeholder="Имя папки" required>
                <button type="submit" class="files__btn">＋ Папка</button>
            </form>
            <form method="POST" action="/files/textfile">
                <?= csrf_field() ?>
                <input type="hidden" name="parent_id" value="<?= $folderId ?>">
                <input type="text" name="name" placeholder="notes.txt" required>
                <button type="submit" class="files__btn">＋ Файл</button>
            </form>
            <form method="POST" action="/files/upload" enctype="multipart/form-data">
                <?= csrf_field() ?>
                <input type="hidden" name="parent_id" value="<?= $folderId ?>">
                <input type="file" name="file" required>
                <button type="submit" class="files__btn files__btn--primary">⬆ Загрузить</button>
            </form>
        </div>
        <?php elseif ($mode === 'trash' && !empty($items)): ?>
        <div class="files__actions">
            <form method="POST" action="/files/empty-trash">
                <?= csrf_field() ?>
                <button type="submit" class="files__btn files__btn--danger">🗑 Очистить корзину</button>
            </form>
        </div>
        <?php endif; ?>

        <div class="files__list">
            <?php if (empty($items)): ?>
                <div class="files__empty">
                    <div class="files__empty-icon">📂</div>
                    <div><?= $mode === 'trash' ? 'Корзина пуста' : ($mode === 'search' ? 'Ничего не найдено' : 'Папка пуста') ?></div>
                </div>
            <?php else: ?>
                <?php foreach ($items as $it): ?>
                    <?php
                    $isFolder = $it['kind'] === 'folder';
                    $isTrashed = (int) $it['is_trashed'] === 1;
                    $sizeFmt = $isFolder ? '—' : ($it['size_bytes'] < 1024 ? $it['size_bytes'] . ' Б' : ($it['size_bytes'] < 1048576 ? number_format($it['size_bytes'] / 1024, 1) . ' КБ' : number_format($it['size_bytes'] / 1048576, 2) . ' МБ'));
                    ?>
                    <div class="file-item">
                        <div class="file-item__icon file-item__icon--<?= $isFolder ? 'folder' : 'file' ?>">
                            <?php if ($isFolder): ?>
                                <svg viewBox="0 0 24 24" fill="currentColor"><path d="M3 7a2 2 0 0 1 2-2h4l2 2h8a2 2 0 0 1 2 2v9a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V7z"/></svg>
                            <?php else: ?>
                                <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/></svg>
                            <?php endif; ?>
                        </div>
                        <div class="file-item__name">
                            <?php if ($isFolder && !$isTrashed): ?>
                                <form method="POST" action="/desktop/apps/files/open-folder" style="margin:0;display:inline;">
                                    <?= csrf_field() ?>
                                    <input type="hidden" name="folder_id" value="<?= (int) $it['id'] ?>">
                                    <button type="submit" class="files__folder-btn">📁 <?= e($it['name']) ?></button>
                                </form>
                            <?php elseif (!$isFolder && !$isTrashed): ?>
                                <a href="/files/view/<?= (int) $it['id'] ?>"><?= e($it['name']) ?></a>
                            <?php else: ?>
                                <?= e($it['name']) ?>
                            <?php endif; ?>
                        </div>
                        <div class="file-item__size"><?= $sizeFmt ?></div>
                        <div class="file-item__date"><?= e(date('d.m.Y H:i', strtotime($it['created_at']))) ?></div>
                        <div class="file-item__actions">
                            <?php if ($isTrashed): ?>
                                <form method="POST" action="/files/restore">
                                    <?= csrf_field() ?>
                                    <input type="hidden" name="id" value="<?= (int) $it['id'] ?>">
                                    <button type="submit" class="file-item__action" title="Восстановить">↩</button>
                                </form>
                                <form method="POST" action="/files/purge">
                                    <?= csrf_field() ?>
                                    <input type="hidden" name="id" value="<?= (int) $it['id'] ?>">
                                    <button type="submit" class="file-item__action file-item__action--danger" title="Удалить окончательно">✕</button>
                                </form>
                            <?php else: ?>
                                <?php if (!$isFolder): ?>
                                    <a href="/files/download/<?= (int) $it['id'] ?>" class="file-item__action" title="Скачать">⬇</a>
                                <?php endif; ?>
                                <a href="/files/properties/<?= (int) $it['id'] ?>" class="file-item__action" title="Свойства">ℹ</a>
                                <form method="POST" action="/files/copy">
                                    <?= csrf_field() ?>
                                    <input type="hidden" name="id" value="<?= (int) $it['id'] ?>">
                                    <button type="submit" class="file-item__action" title="Копировать">⧉</button>
                                </form>
                                
                                <form method="POST" action="/files/delete">
                                    <?= csrf_field() ?>
                                    <input type="hidden" name="id" value="<?= (int) $it['id'] ?>">
                                    <button type="submit" class="file-item__action file-item__action--danger" title="В корзину">🗑</button>
                                </form>
                            <?php endif; ?>
                        </div>
                    </div>
                <?php endforeach; ?>
            <?php endif; ?>
        </div>

        <div class="files__hint">
            💡 Кликни по названию папки, чтобы открыть её. Иконки справа — скачать, свойства, копировать, удалить.
        </div>
    </section>
</div>
