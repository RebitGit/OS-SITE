<form method="POST" action="/register" class="auth-card" autocomplete="off">
    <?= csrf_field() ?>
    <h1 class="auth-card__title">Создать аккаунт</h1>
    <p class="auth-card__subtitle">Новый пользователь NEXUS OS</p>

    <?php if (!empty($errors)): ?>
        <div class="auth-errors">
            <?php foreach ($errors as $err): ?>
                <div class="auth-error"><?= e($err) ?></div>
            <?php endforeach; ?>
        </div>
    <?php endif; ?>

    <div class="field">
        <label for="username">Имя пользователя</label>
        <input type="text" id="username" name="username" value="<?= e($data['username'] ?? '') ?>" placeholder="nexus_user" required minlength="3" maxlength="32" autofocus>
    </div>

    <div class="field">
        <label for="email">Email</label>
        <input type="email" id="email" name="email" value="<?= e($data['email'] ?? '') ?>" placeholder="you@nexus.local" required>
    </div>

    <div class="field">
        <label for="password">Пароль</label>
        <input type="password" id="password" name="password" placeholder="Минимум 8 символов" required minlength="8">
    </div>

    <div class="field">
        <label for="password_confirm">Повторите пароль</label>
        <input type="password" id="password_confirm" name="password_confirm" placeholder="••••••••" required minlength="8">
    </div>

    <button type="submit" class="btn btn--primary btn--block">Создать аккаунт</button>

    <div class="auth-card__links">
        <span>Уже есть аккаунт?</span>
        <a href="/login">Войти</a>
    </div>
</form>
