<?php
$tabs = $tabs ?? [];
$activeTab = $activeTab ?? null;
$availableFiles = $availableFiles ?? [];
?>
<style>
.editor-app { display: flex; flex-direction: column; height: 100%; }
.editor-tabs { display: flex; gap: 4px; padding: 8px 12px; background: rgba(15,22,35,0.7); border-bottom: 1px solid rgba(108,140,255,0.15); overflow-x: auto; align-items: center; }
.editor-tab { display: inline-flex; align-items: center; gap: 6px; padding: 6px 12px; border-radius: 8px; background: rgba(108,140,255,0.06); border: 1px solid transparent; color: var(--text-1); font-size: 12px; text-decoration: none; white-space: nowrap; }
.editor-tab.is-active { background: rgba(108,140,255,0.18); border-color: rgba(108,140,255,0.4); color: var(--text-0); }
.editor-tab__close { background: transparent; border: none; color: inherit; cursor: pointer; padding: 0 4px; font-size: 14px; font-family: inherit; }
.editor-tab__close:hover { color: var(--danger); }
.editor-toolbar { display: flex; gap: 8px; padding: 12px 16px; border-bottom: 1px solid rgba(108,140,255,0.1); align-items: center; flex-wrap: wrap; }
.editor-toolbar form { margin: 0; display: inline-flex; gap: 6px; align-items: center; }
.editor-toolbar input[type="text"] { padding: 6px 10px; border-radius: 8px; background: rgba(255,255,255,0.03); border: 1px solid rgba(108,140,255,0.2); color: var(--text-0); font-size: 12px; font-family: inherit; }
.editor-area { flex: 1; padding: 16px; display: flex; flex-direction: column; gap: 8px; min-height: 0; }
.editor-textarea { flex: 1; padding: 16px; background: rgba(15,22,35,0.85); border: 1px solid rgba(108,140,255,0.2); border-radius: 12px; color: var(--text-0); font-family: var(--font-mono); font-size: 13px; line-height: 1.6; resize: none; outline: none; min-height: 200px; width: 100%; box-sizing: border-box; }
.editor-textarea:focus { border-color: var(--accent); }
.editor-stats { display: flex; gap: 20px; padding: 8px 16px; background: rgba(15,22,35,0.7); border-top: 1px solid rgba(108,140,255,0.1); font-size: 11px; color: var(--text-1); }
.editor-open-list { display: flex; flex-direction: column; gap: 4px; padding: 12px 16px; background: rgba(15,22,35,0.7); border-bottom: 1px solid rgba(108,140,255,0.15); max-height: 200px; overflow-y: auto; }
.editor-open-list__item { display: flex; justify-content: space-between; padding: 6px 10px; border-radius: 6px; font-size: 12px; }
.editor-open-list__item:hover { background: rgba(108,140,255,0.1); }
.editor-open-list__item button { background: transparent; border: none; color: var(--accent); cursor: pointer; font-size: 12px; font-family: inherit; text-decoration: underline; }
</style>

<div class="editor-app">
    <div class="editor-tabs">
        <?php foreach ($tabs as $t): ?>
            <a href="/editor?tab=<?= (int) $t['id'] ?>" class="editor-tab <?= $activeTab && (int) $activeTab['id'] === (int) $t['id'] ? 'is-active' : '' ?>">
                📄 <?= e($t['title']) ?>
                <a href="/desktop" class="editor-tab__close" title="Назад" style="text-decoration:none;margin-right:4px;">←</a>
                <form method="POST" action="/editor/close-tab" style="margin:0;display:inline;">
                    <?= csrf_field() ?>
                    <input type="hidden" name="id" value="<?= (int) $t['id'] ?>">
                    <button type="submit" class="editor-tab__close" title="Закрыть вкладку">×</button>
                </form>
            </a>
        <?php endforeach; ?>
        <form method="POST" action="/editor/open" style="margin:0;">
            <?= csrf_field() ?>
            <input type="hidden" name="file_id" value="0">
            <button type="submit" class="editor-tab" style="cursor:pointer;background:rgba(108,140,255,0.15);">＋ Новый</button>
        </form>
    </div>

    <!-- Список доступных файлов для открытия -->
    <details style="padding: 0;">
        <summary style="padding: 10px 16px; cursor: pointer; font-size: 12px; color: var(--text-1); background: rgba(15,22,35,0.7); border-bottom: 1px solid rgba(108,140,255,0.15);">
            📂 Открыть файл из ФС (<?= count($availableFiles) ?> доступно)
        </summary>
        <?php if (empty($availableFiles)): ?>
            <div style="padding: 16px; color: var(--text-1); font-size: 12px;">Нет текстовых файлов. Создайте в Files.</div>
        <?php else: ?>
            <div class="editor-open-list">
                <?php foreach ($availableFiles as $f): ?>
                    <form method="POST" action="/editor/open" class="editor-open-list__item" style="margin:0;">
                        <?= csrf_field() ?>
                        <input type="hidden" name="file_id" value="<?= (int) $f['id'] ?>">
                        <span>📄 <?= e($f['name']) ?> <span style="color: var(--text-1);">(<?= number_format((int) $f['size_bytes']) ?> Б)</span></span>
                        <button type="submit">Открыть →</button>
                    </form>
                <?php endforeach; ?>
            </div>
        <?php endif; ?>
    </details>

    <?php if ($activeTab): ?>
        <div class="editor-toolbar">
            <!-- Сохранить -->
            <form method="POST" action="/editor/save">
                <?= csrf_field() ?>
                <input type="hidden" name="id" value="<?= (int) $activeTab['id'] ?>">
                <input type="hidden" name="content" id="editor-content-mirror" value="">
                <button type="submit" class="btn btn--primary" onclick="document.getElementById('editor-content-mirror').value = document.getElementById('editor-textarea').value;">💾 Сохранить</button>
            </form>

                        <?php if (!empty($activeTab)): ?>
                <form method="POST" action="/editor/fullscreen" style="margin:0;">
                    <?= csrf_field() ?>
                    <input type="hidden" name="id" value="<?= (int) $activeTab['id'] ?>">
                    <button type="submit" class="btn btn--ghost" title="Развернуть на весь экран">⛶</button>
                </form>
            <?php endif; ?>
            <!-- Переименовать -->
            <form method="POST" action="/editor/rename">
                <?= csrf_field() ?>
                <input type="hidden" name="id" value="<?= (int) $activeTab['id'] ?>">
                <input type="text" name="title" value="<?= e($activeTab['title']) ?>" placeholder="Новое имя" required style="width: 180px;">
                <button type="submit" class="btn btn--ghost">✏ Переименовать</button>
            </form>

            <!-- Сохранить как -->
            <form method="POST" action="/editor/save-as">
                <?= csrf_field() ?>
                <input type="hidden" name="id" value="<?= (int) $activeTab['id'] ?>">
                <input type="hidden" name="content" id="editor-content-mirror-saveas" value="">
                <input type="text" name="title" value="<?= e($activeTab['title']) ?>" placeholder="Новое имя файла" required style="width: 180px;">
                <button type="submit" class="btn btn--ghost" onclick="document.getElementById('editor-content-mirror-saveas').value = document.getElementById('editor-textarea').value;">💾 Сохранить как</button>
            </form>

            <span style="color: var(--text-1); font-size: 12px; margin-left: auto;">
                Файл: <strong><?= e($activeTab['title']) ?></strong>
                <?php if ($activeTab['file_id']): ?>· связан с ФС<?php else: ?>· черновик<?php endif; ?>
            </span>
        </div>

        <div class="editor-area">
            <form method="POST" action="/editor/save" style="margin:0;display:flex;flex-direction:column;flex:1;min-height:0;">
                <?= csrf_field() ?>
                <input type="hidden" name="id" value="<?= (int) $activeTab['id'] ?>">
                <textarea id="editor-textarea" name="content" class="editor-textarea" placeholder="Начните писать..."><?= e($activeTab['content']) ?></textarea>
                <button type="submit" class="btn btn--primary" style="margin-top:12px;align-self:flex-start;">💾 Сохранить изменения</button>
            </form>
        </div>

        <div class="editor-stats">
            <span>Символов: <?= mb_strlen($activeTab['content']) ?></span>
            <span>Слов: <?= count(preg_split('/\s+/', trim($activeTab['content']))) ?></span>
            <span>Строк: <?= substr_count($activeTab['content'], "\n") + 1 ?></span>
        </div>
    <?php else: ?>
        <div style="padding: 48px; text-align: center; color: var(--text-1);">
            <div style="font-size: 56px; margin-bottom: 16px;">📝</div>
            <h3 style="margin: 0 0 8px;">Нет открытых документов</h3>
            <p>Нажмите «+ Новый» сверху или откройте файл из ФС.</p>
        </div>
    <?php endif; ?>
</div>
