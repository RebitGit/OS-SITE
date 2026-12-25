<div style="padding: 40px; max-width: 640px; margin: 0 auto; text-align: center;">
    <div style="font-size: 72px; margin-bottom: 16px;">🌌</div>
    <h1 style="margin: 0 0 8px; font-size: 32px; background: linear-gradient(135deg, #6C8CFF, #9B7CFF); -webkit-background-clip: text; background-clip: text; color: transparent;">NEXUS OS</h1>
    <p style="color: var(--text-1); margin: 0 0 32px; font-size: 14px;">Your digital universe.</p>

    <div style="padding: 20px; background: rgba(21,30,45,0.85); border: 1px solid rgba(108,140,255,0.15); border-radius: 12px; margin-bottom: 20px;">
        <table style="width:100%;font-size:13px;text-align:left;">
            <tr><td style="padding:6px 0;color:var(--text-1);">Версия</td><td style="padding:6px 0;">1.0.0</td></tr>
            <tr><td style="padding:6px 0;color:var(--text-1);">PHP</td><td style="padding:6px 0;"><?= e(PHP_VERSION) ?></td></tr>
            <tr><td style="padding:6px 0;color:var(--text-1);">Стек</td><td style="padding:6px 0;">PHP 8.2 + MySQL + HTML5 + CSS3</td></tr>
            <tr><td style="padding:6px 0;color:var(--text-1);">JavaScript</td><td style="padding:6px 0;color:#45D6A0;">❌ Не используется</td></tr>
            <tr><td style="padding:6px 0;color:var(--text-1);">Пользователь</td><td style="padding:6px 0;"><?= e($user['username'] ?? '') ?></td></tr>
        </table>
    </div>

    <p style="font-size: 12px; color: var(--text-1); line-height: 1.6;">
        NEXUS OS — браузерная имитация операционной системы, построенная на PHP, HTML и CSS без JavaScript.<br>
        Полноценный рабочий стол, приложения, файловая система, терминал, настройки и админ-панель.
    </p>
</div>
