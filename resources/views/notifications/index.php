<div style="padding: 20px; max-width: 800px; margin: 0 auto;">
    <h2 style="margin: 0 0 16px;">Уведомления</h2>
    <?php if (empty($notifications)): ?>
        <div style="padding: 60px; text-align: center; color: var(--text-1);">
            <div style="font-size: 56px; margin-bottom: 16px;">🔔</div>
            <p>Уведомлений пока нет</p>
        </div>
    <?php else: ?>
        <div style="display: flex; flex-direction: column; gap: 8px;">
            <?php foreach ($notifications as $n): ?>
                <div style="padding: 14px 16px; background: rgba(15,22,35,0.7); border: 1px solid rgba(108,140,255,0.15); border-radius: 10px; border-left: 3px solid <?= $n['level'] === 'success' ? '#45D6A0' : ($n['level'] === 'error' ? '#FF647C' : ($n['level'] === 'warning' ? '#FFB86B' : '#6C8CFF')) ?>; <?= (int) $n['is_read'] ? 'opacity:0.6;' : '' ?>">
                    <div style="display: flex; justify-content: space-between; align-items: start; gap: 12px;">
                        <div style="flex: 1;">
                            <div style="font-weight: 600; margin-bottom: 4px;"><?= e($n['title']) ?></div>
                            <?php if ($n['body']): ?><div style="font-size: 13px; color: var(--text-1); margin-bottom: 6px;"><?= e($n['body']) ?></div><?php endif; ?>
                            <div style="font-size: 11px; color: var(--text-1);"><?= e($n['created_at']) ?> · <?= e($n['type']) ?></div>
                        </div>
                        <div style="display: flex; gap: 6px;">
                            <?php if (!(int) $n['is_read']): ?>
                                <form method="POST" action="/notifications/<?= (int) $n['id'] ?>/read" style="margin:0;">
                                    <?= csrf_field() ?>
                                    <button type="submit" class="btn btn--ghost" style="padding: 4px 10px; font-size: 11px;">Прочитано</button>
                                </form>
                            <?php endif; ?>
                            <form method="POST" action="/notifications/<?= (int) $n['id'] ?>/delete" style="margin:0;">
                                <?= csrf_field() ?>
                                <button type="submit" class="btn btn--ghost" style="padding: 4px 10px; font-size: 11px; color: #FF647C;">✕</button>
                            </form>
                        </div>
                    </div>
                </div>
            <?php endforeach; ?>
        </div>
    <?php endif; ?>
</div>
