<?php
// Простое контекстное меню (без JS — через details/summary)
?>
<details class="ctxmenu">
    <summary class="ctxmenu__trigger" title="Меню рабочего стола">⋯</summary>
    <div class="ctxmenu__list">
        <form method="POST" action="/desktop/apps/open" style="margin:0;">
            <?= csrf_field() ?>
            <input type="hidden" name="app_key" value="files">
            <button type="submit" class="ctxmenu__item">📁 Открыть файлы</button>
        </form>
        <form method="POST" action="/desktop/apps/open" style="margin:0;">
            <?= csrf_field() ?>
            <input type="hidden" name="app_key" value="terminal">
            <button type="submit" class="ctxmenu__item">💻 Открыть терминал</button>
        </form>
        <form method="POST" action="/desktop/apps/open" style="margin:0;">
            <?= csrf_field() ?>
            <input type="hidden" name="app_key" value="settings">
            <button type="submit" class="ctxmenu__item">⚙ Настройки</button>
        </form>
        <hr class="ctxmenu__sep">
        <form method="POST" action="/desktop/show-desktop" style="margin:0;">
            <?= csrf_field() ?>
            <button type="submit" class="ctxmenu__item">🖥 Показать рабочий стол</button>
        </form>
        <form method="POST" action="/desktop/show-calendar" style="margin:0;">
            <?= csrf_field() ?>
            <button type="submit" class="ctxmenu__item">📅 Календарь</button>
        </form>
    </div>
</details>
