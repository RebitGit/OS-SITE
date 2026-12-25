<form method="POST" action="/reset-password" class="auth-card" autocomplete="off">
    <?= csrf_field() ?>
    <input type="hidden" name="token" value="<?= e($token ?? '') ?>">

    <h1 class="auth-card__title">Новый пароль</h1>
    <p class="auth-card__subtitle">Введите новый пароль для вашей учётной записи</p>

    <?php if (!empty($errors)): ?>
        <div class="auth-errors">
            <?php foreach ($errors as $err): ?>
                <div class="auth-error"><?= e($err) ?></div>
            <?php endforeach; ?>
        </div>
    <?php endif; ?>

    <div class="field">
        <label for="password">Новый пароль</label>
        <input type="password" id="password" name="password" placeholder="Минимум 8 символов" required minlength="8" autofocus>
    </div>

    <div class="field">
        <label for="password_confirm">Повторите пароль</label>
        <input type="password" id="password_confirm" name="password_confirm" placeholder="••••••••" required minlength="8">
    </div>

    <button type="submit" class="btn btn--primary btn--block">Сбросить пароль</button>

    <div class="auth-card__links">
        <a href="/login">← Вернуться ко входу</a>
    </div>
</form>
