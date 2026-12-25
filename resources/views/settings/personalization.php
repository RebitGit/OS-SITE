<div style="padding: 20px; max-width: 700px; margin: 0 auto;">
    <h2 style="margin: 0 0 20px;">Personalization</h2>
    <form method="POST" action="/settings/personalization">
        <?= csrf_field() ?>
        <div class="field">
            <label>Отображаемое имя</label>
            <input type="text" name="display_name" value="<?= e($user['display_name'] ?? '') ?>" maxlength="64">
        </div>
        <div class="field">
            <label>О себе</label>
            <textarea name="bio" rows="4" maxlength="500"><?= e($user['bio'] ?? '') ?></textarea>
        </div>
        <button type="submit" class="btn btn--primary">Сохранить</button>
        <a href="/settings" class="btn btn--ghost">← Назад</a>
    </form>
</div>
