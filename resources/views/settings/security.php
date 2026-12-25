<div style="padding: 20px; max-width: 800px; margin: 0 auto;">
    <h2 style="margin: 0 0 20px;">Security</h2>

    <h3 style="margin: 20px 0 12px; font-size: 14px; color: var(--text-1); text-transform: uppercase;">Смена пароля</h3>
    <form method="POST" action="/settings/security/password" style="padding: 16px; background: rgba(21,30,45,0.85); border: 1px solid rgba(108,140,255,0.15); border-radius: 12px; margin-bottom: 20px;">
        <?= csrf_field() ?>
        <div class="field">
            <label>Текущий пароль</label>
            <input type="password" name="current_password" required>
        </div>
        <div class="field">
            <label>Новый пароль</label>
            <input type="password" name="password" required minlength="8">
        </div>
        <div class="field">
            <label>Повторите новый пароль</label>
            <input type="password" name="password_confirm" required minlength="8">
        </div>
        <button type="submit" class="btn btn--primary">Сменить пароль</button>
    </form>

    <h3 style="margin: 20px 0 12px; font-size: 14px; color: var(--text-1); text-transform: uppercase;">Активные сессии</h3>
    <div style="padding: 16px; background: rgba(21,30,45,0.85); border: 1px solid rgba(108,140,255,0.15); border-radius: 12px; margin-bottom: 20px;">
        <?php if (empty($sessions)): ?>
            <div style="color: var(--text-1); font-size: 13px;">Нет активных сессий</div>
        <?php else: ?>
            <?php foreach ($sessions as $s): ?>
                <div style="display:flex;justify-content:space-between;align-items:center;padding:10px 0;border-bottom:1px solid rgba(108,140,255,0.08);">
                    <div>
                        <div style="font-size:13px;font-weight:600;"><?= e($s['ip_address']) ?> <?= $s['session_id'] === ($currentSessionId ?? '') ? '<span style="color:#45D6A0;">(текущая)</span>' : '' ?></div>
                        <div style="font-size:11px;color:var(--text-1);"><?= e($s['user_agent']) ?></div>
                        <div style="font-size:11px;color:var(--text-1);">Последняя активность: <?= e($s['last_activity']) ?></div>
                    </div>
                    <form method="POST" action="/settings/security/sessions/<?= (int) $s['id'] ?>/revoke" style="margin:0;">
                        <?= csrf_field() ?>
                        <button type="submit" class="btn btn--ghost" style="padding:6px 12px;font-size:12px;color:#FF647C;">Отозвать</button>
                    </form>
                </div>
            <?php endforeach; ?>
        <?php endif; ?>
    </div>

    <h3 style="margin: 20px 0 12px; font-size: 14px; color: var(--text-1); text-transform: uppercase;">История входов</h3>
    <div style="padding: 16px; background: rgba(21,30,45,0.85); border: 1px solid rgba(108,140,255,0.15); border-radius: 12px;">
        <?php if (empty($logins)): ?>
            <div style="color: var(--text-1); font-size: 13px;">Нет записей</div>
        <?php else: ?>
            <?php foreach ($logins as $l): ?>
                <div style="display:flex;justify-content:space-between;padding:8px 0;border-bottom:1px solid rgba(108,140,255,0.08);font-size:12px;">
                    <span><?= e($l['created_at']) ?></span>
                    <span style="color: <?= (int) $l['success'] ? '#45D6A0' : '#FF647C' ?>;"><?= (int) $l['success'] ? '✓ Успешно' : '✕ Ошибка' ?></span>
                    <span style="color: var(--text-1);"><?= e($l['ip_address']) ?></span>
                </div>
            <?php endforeach; ?>
        <?php endif; ?>
    </div>

    <a href="/settings" class="btn btn--ghost" style="margin-top:16px;display:inline-block;">← Назад</a>
</div>
