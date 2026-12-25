<?php
$images = $images ?? [];
$category = $category ?? 'all';
$sort = $sort ?? 'date_desc';
?>
<style>
.gal-app { padding: 20px; }
.gal-toolbar { display:flex; gap:8px; flex-wrap:wrap; align-items:center; margin-bottom:20px; padding:14px; background:rgba(15,22,35,0.7); border:1px solid rgba(108,140,255,0.15); border-radius:12px; }
.gal-toolbar form { display:inline-flex; gap:6px; align-items:center; margin:0; }
.gal-toolbar input[type="file"] { font-size:11px; color:var(--text-1); max-width:180px; }
.gal-toolbar input[type="text"] { padding:6px 10px; border-radius:8px; background:rgba(255,255,255,0.03); border:1px solid rgba(108,140,255,0.2); color:var(--text-0); font-size:12px; font-family:inherit; max-width:160px; }
.gal-toolbar select { padding:6px 10px; border-radius:8px; background:rgba(255,255,255,0.03); border:1px solid rgba(108,140,255,0.2); color:var(--text-0); font-size:12px; font-family:inherit; }
.gal-grid { display:grid; grid-template-columns: repeat(auto-fill, minmax(160px, 1fr)); gap:10px; }
.gal-item { position:relative; aspect-ratio: 1; overflow:hidden; border-radius:10px; background:rgba(15,22,35,0.7); border:1px solid rgba(108,140,255,0.15); transition: all .2s; }
.gal-item:hover { transform: scale(1.03); border-color: var(--accent); box-shadow: var(--neon-glow); }
.gal-item img { width:100%; height:100%; object-fit:cover; display:block; }
.gal-item__overlay { position:absolute; bottom:0; left:0; right:0; padding:8px; background:linear-gradient(transparent, rgba(0,0,0,0.85)); color:#fff; font-size:11px; opacity:0; transition: opacity .15s; }
.gal-item:hover .gal-item__overlay { opacity:1; }
.gal-item__del { position:absolute; top:4px; right:4px; background:rgba(255,100,124,0.85); border:none; color:#fff; border-radius:6px; padding:4px 8px; cursor:pointer; font-size:11px; opacity:0; transition: opacity .15s; }
.gal-item:hover .gal-item__del { opacity:1; }
.gal-empty { padding:60px; text-align:center; color:var(--text-1); }
</style>

<div class="gal-app">
    <div class="gal-toolbar">
        <form method="POST" action="/gallery/upload" enctype="multipart/form-data" style="flex:1;min-width:300px;">
            <?= csrf_field() ?>
            <input type="file" name="image" accept="image/*" required>
            <input type="text" name="title" placeholder="Название">
            <input type="text" name="category" placeholder="Категория" value="general" style="max-width:100px;">
            <button type="submit" class="btn-neon">⬆ Загрузить</button>
        </form>
        <form method="GET" action="/gallery">
            <select name="cat">
                <option value="all" <?= $category === 'all' ? 'selected' : '' ?>>Все</option>
                <option value="general" <?= $category === 'general' ? 'selected' : '' ?>>General</option>
                <option value="nature" <?= $category === 'nature' ? 'selected' : '' ?>>Nature</option>
                <option value="art" <?= $category === 'art' ? 'selected' : '' ?>>Art</option>
                <option value="tech" <?= $category === 'tech' ? 'selected' : '' ?>>Tech</option>
            </select>
            <select name="sort">
                <option value="date_desc" <?= $sort === 'date_desc' ? 'selected' : '' ?>>Новые</option>
                <option value="name_asc" <?= $sort === 'name_asc' ? 'selected' : '' ?>>Имя А-Я</option>
                <option value="size_desc" <?= $sort === 'size_desc' ? 'selected' : '' ?>>Большие</option>
            </select>
            <button type="submit" class="btn btn--ghost">Фильтр</button>
        </form>
    </div>

    <?php if (empty($images)): ?>
        <div class="gal-empty">
            <div style="font-size:56px;margin-bottom:16px;">🖼</div>
            <p>Пока нет изображений. Загрузите первое!</p>
        </div>
    <?php else: ?>
        <div class="gal-grid">
            <?php foreach ($images as $img): ?>
                <div class="gal-item">
                    <a href="/gallery/<?= (int) $img['id'] ?>">
                        <img src="/gallery/image/<?= (int) $img['id'] ?>" alt="<?= e($img['title'] ?: $img['original_name']) ?>" loading="lazy">
                    </a>
                    <div class="gal-item__overlay"><?= e($img['title'] ?: $img['original_name']) ?></div>
                    <form method="POST" action="/gallery/<?= (int) $img['id'] ?>/delete" style="margin:0;position:absolute;top:4px;right:4px;">
                        <?= csrf_field() ?>
                        <button type="submit" class="gal-item__del" title="Удалить">✕</button>
                    </form>
                </div>
            <?php endforeach; ?>
        </div>
    <?php endif; ?>
</div>
