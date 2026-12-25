<form method="POST" action="/login" class="auth-card" autocomplete="off">
    <?= csrf_field() ?>
    <h1 class="auth-card__title">Вход в систему</h1>
    <p class="auth-card__subtitle">Используйте учётную запись NEXUS OS</p>

    <?php if (!empty($errors)): ?>
        <div class="auth-errors">
            <?php foreach ($errors as $err): ?>
                <div class="auth-error"><?= e($err) ?></div>
            <?php endforeach; ?>
        </div>
    <?php endif; ?>

    <div class="field">
        <label for="email">Email</label>
        <input type="email" id="email" name="email" value="<?= e($email ?? '') ?>" placeholder="you@nexus.local" required autofocus>
    </div>

    <div class="field">
        <label for="password">Пароль</label>
        <input type="password" id="password" name="password" placeholder="••••••••" required>
    </div>

    <button type="submit" class="btn btn--primary btn--block">Войти</button>

    <div class="auth-card__links">
        <a href="/forgot-password">Забыли пароль?</a>
        <span>·</span>
        <a href="/register">Создать аккаунт</a>
    </div>
</form>
