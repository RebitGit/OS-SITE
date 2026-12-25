<form method="POST" action="/desktop/lock" class="power-menu__item" style="margin:0;">
    <?= csrf_field() ?>
    <button type="submit" class="power-menu__btn">🔒 Заблокировать</button>
</form>
<form method="POST" action="/logout" class="power-menu__item" style="margin:0;">
    <?= csrf_field() ?>
    <button type="submit" class="power-menu__btn">🚪 Выйти</button>
</form>
<a href="/desktop/shutdown" class="power-menu__item power-menu__btn" style="color: #FF647C;">⏻ Выключить</a>
