<div class="auth-card auth-card--wide">
    <h1 class="auth-card__title">Профиль</h1>
    <p class="auth-card__subtitle">@<?= e($user['username'] ?? '') ?> · <?= e($user['email'] ?? '') ?></p>

    <form method="POST" action="/profile" class="profile-form">
        <?= csrf_field() ?>
        <div class="field">
            <label for="display_name">Отображаемое имя</label>
            <input type="text" id="display_name" name="display_name" value="<?= e($user['display_name'] ?? '') ?>" maxlength="64">
        </div>
        <div class="field">
            <label for="bio">О себе</label>
            <textarea id="bio" name="bio" rows="3" maxlength="500" placeholder="Немного о себе..."><?= e($user['bio'] ?? '') ?></textarea>
        </div>
        <button type="submit" class="btn btn--primary">Сохранить профиль</button>
    </form>

    <hr style="border-color: rgba(108,140,255,0.15); margin: 28px 0;">

    <h2 class="auth-card__title" style="font-size:16px; margin-bottom: 12px;">Сменить пароль</h2>
    <form method="POST" action="/profile/password" class="profile-form">
        <?= csrf_field() ?>
        <div class="field">
            <label for="current_password">Текущий пароль</label>
            <input type="password" id="current_password" name="current_password" required>
        </div>
        <div class="field">
            <label for="password">Новый пароль</label>
            <input type="password" id="password" name="password" required minlength="8">
        </div>
        <div class="field">
            <label for="password_confirm">Повторите новый пароль</label>
            <input type="password" id="password_confirm" name="password_confirm" required minlength="8">
        </div>
        <button type="submit" class="btn btn--ghost">Изменить пароль</button>
    </form>

    <div class="auth-card__links" style="margin-top: 24px;">
        <form method="POST" action="/logout" style="display:inline;">
            <?= csrf_field() ?>
            <button type="submit" class="btn btn--ghost" style="padding: 6px 14px; font-size: 13px;">Выйти из аккаунта</button>
        </form>
    </div>
</div>
