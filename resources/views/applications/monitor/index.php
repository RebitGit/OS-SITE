<style>
.mon-app { padding: 20px; }
.mon-grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(220px, 1fr)); gap: 12px; margin-bottom: 20px; }
.mon-card { padding: 18px; background: rgba(21,30,45,0.85); border: 1px solid rgba(108,140,255,0.15); border-radius: 12px; }
.mon-card__label { font-size: 11px; text-transform: uppercase; letter-spacing: 0.06em; color: var(--text-1); margin-bottom: 6px; }
.mon-card__value { font-size: 24px; font-weight: 700; color: var(--text-0); }
.mon-card__sub { font-size: 11px; color: var(--text-1); margin-top: 4px; }
.mon-bar { height: 6px; background: rgba(108,140,255,0.15); border-radius: 3px; overflow: hidden; margin-top: 10px; }
.mon-bar__fill { height: 100%; background: linear-gradient(90deg, var(--accent), var(--accent-2)); border-radius: 3px; }
.mon-section { margin-top: 24px; }
.mon-section__title { font-size: 13px; text-transform: uppercase; letter-spacing: 0.06em; color: var(--text-1); margin-bottom: 12px; }
.mon-table { width: 100%; border-collapse: collapse; font-size: 12px; }
.mon-table th, .mon-table td { padding: 8px 10px; text-align: left; border-bottom: 1px solid rgba(108,140,255,0.1); }
.mon-table th { color: var(--text-1); font-weight: 500; text-transform: uppercase; font-size: 10px; letter-spacing: 0.06em; }
.mon-demo-badge { display: inline-block; padding: 2px 8px; border-radius: 4px; background: rgba(255,184,107,0.15); color: #FFB86B; font-size: 10px; font-weight: 600; }
</style>

<div class="mon-app">
    <h2 style="margin:0 0 20px;">System Monitor</h2>

    <div class="mon-grid">
        <div class="mon-card">
            <div class="mon-card__label">Файлов</div>
            <div class="mon-card__value"><?= (int) $storage['files'] ?></div>
            <div class="mon-card__sub">Папок: <?= (int) $storage['folders'] ?></div>
        </div>
        <div class="mon-card">
            <div class="mon-card__label">Корзина</div>
            <div class="mon-card__value"><?= (int) $storage['trash'] ?></div>
            <div class="mon-card__sub">Файлов удалено</div>
        </div>
        <div class="mon-card">
            <div class="mon-card__label">Занято хранилища</div>
            <div class="mon-card__value"><?= number_format($storage['used_bytes'] / 1024, 1) ?> КБ</div>
            <div class="mon-card__sub">из <?= number_format($storage['limit_bytes'] / 1048576) ?> МБ</div>
            <div class="mon-bar"><div class="mon-bar__fill" style="width: <?= min(100, (float) $storage['percent_used']) ?>%"></div></div>
        </div>
        <div class="mon-card">
            <div class="mon-card__label">Заметок</div>
            <div class="mon-card__value"><?= (int) $myNotes ?></div>
            <div class="mon-card__sub">Ваших заметок</div>
        </div>
        <div class="mon-card">
            <div class="mon-card__label">Событий календаря</div>
            <div class="mon-card__value"><?= (int) $myEvents ?></div>
            <div class="mon-card__sub">Всего событий</div>
        </div>
        <div class="mon-card">
            <div class="mon-card__label">Изображений в галерее</div>
            <div class="mon-card__value"><?= (int) $myImages ?></div>
            <div class="mon-card__sub">Загружено вами</div>
        </div>
        <div class="mon-card">
            <div class="mon-card__label">Пользователей системы</div>
            <div class="mon-card__value"><?= (int) $global['users'] ?></div>
            <div class="mon-card__sub">Всего зарегистрировано</div>
        </div>
        <div class="mon-card">
            <div class="mon-card__label">Непрочитанных уведомлений</div>
            <div class="mon-card__value"><?= (int) $unread ?></div>
            <div class="mon-card__sub">У вас</div>
        </div>
    </div>

    <div class="mon-section">
        <div class="mon-section__title">Серверная информация <span class="mon-demo-badge">DEMO</span></div>
        <div class="mon-grid">
            <div class="mon-card">
                <div class="mon-card__label">PHP</div>
                <div class="mon-card__value" style="font-size:16px;"><?= e(PHP_VERSION) ?></div>
            </div>
            <div class="mon-card">
                <div class="mon-card__label">Server API</div>
                <div class="mon-card__value" style="font-size:16px;"><?= e(PHP_SAPI) ?></div>
            </div>
            <div class="mon-card">
                <div class="mon-card__label">Время работы</div>
                <div class="mon-card__value" style="font-size:16px;"><?= e(date('H:i', time())) ?></div>
                <div class="mon-card__sub">Серверное время UTC</div>
            </div>
            <div class="mon-card">
                <div class="mon-card__label">Memory Peak</div>
                <div class="mon-card__value" style="font-size:16px;"><?= number_format(memory_get_peak_usage() / 1048576, 2) ?> MB</div>
                <div class="mon-card__sub">PHP-процесс</div>
            </div>
        </div>
    </div>

    <div class="mon-section">
        <div class="mon-section__title">Последние действия (audit log)</div>
        <?php if (empty($activity)): ?>
            <div style="color:var(--text-1);font-size:13px;">Нет записей</div>
        <?php else: ?>
            <table class="mon-table">
                <tr><th>Время</th><th>Пользователь</th><th>Действие</th><th>Детали</th></tr>
                <?php foreach (($activity ?? []) as $a): ?>
                    <tr>
                        <td><?= e(date('d.m H:i', strtotime($a['created_at']))) ?></td>
                        <td><?= e($a['username'] ?? '—') ?></td>
                        <td><?= e($a['action']) ?></td>
                        <td style="color:var(--text-1);"><?= e(mb_substr((string) $a['details'], 0, 60)) ?></td>
                    </tr>
                <?php endforeach; ?>
            </table>
        <?php endif; ?>
    </div>
</div>
