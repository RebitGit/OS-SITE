<div class="auth-card">
    <h1 class="auth-card__title">Восстановление пароля</h1>
    <p class="auth-card__subtitle">Укажите email — мы сформируем ссылку для сброса</p>

    <?php if (!empty($sent)): ?>
        <div class="flash flash--success">
            <span class="flash__dot"></span>
            <span class="flash__text">Если такой email зарегистрирован — ссылка отправлена.</span>
        </div>
        <?php if (!empty($debugLink)): ?>
            <div class="auth-debug">
                <p><strong>Debug-ссылка (APP_DEBUG=true):</strong></p>
                <a href="<?= e($debugLink) ?>"><?= e($debugLink) ?></a>
            </div>
        <?php endif; ?>
        <div class="auth-card__links" style="margin-top:16px;">
            <a href="/login">← Вернуться ко входу</a>
        </div>
    <?php else: ?>
        <form method="POST" action="/forgot-password" autocomplete="off">
            <?= csrf_field() ?>
            <div class="field">
                <label for="email">Email</label>
                <input type="email" id="email" name="email" placeholder="you@nexus.local" required autofocus>
            </div>
            <button type="submit" class="btn btn--primary btn--block">Отправить ссылку</button>
        </form>
        <div class="auth-card__links">
            <a href="/login">← Вернуться ко входу</a>
        </div>
    <?php endif; ?>
</div>
