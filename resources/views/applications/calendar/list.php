<div style="padding: 20px;">
    <div style="display:flex;gap:12px;align-items:center;margin-bottom:16px;">
        <h2 style="margin:0;">Все события</h2>
        <a href="/calendar" class="btn btn--ghost">← Календарь</a>
        <a href="/calendar/events/new" class="btn btn--primary">+ Событие</a>
    </div>
    <?php if (empty($events)): ?>
        <div style="padding:60px;text-align:center;color:var(--text-1);">
            <div style="font-size:48px;margin-bottom:12px;">📅</div>
            <p>Нет событий. Создайте первое!</p>
        </div>
    <?php else: ?>
        <div style="display:flex;flex-direction:column;gap:8px;">
            <?php foreach ($events as $ev): ?>
                <div style="padding:14px 16px;background:rgba(15,22,35,0.7);border:1px solid rgba(108,140,255,0.15);border-radius:10px;display:flex;gap:12px;align-items:center;">
                    <div style="min-width:120px;font-family:var(--font-mono);font-size:12px;color:var(--accent);">
                        <?= e(date('d.m.Y', strtotime($ev['starts_at']))) ?><br>
                        <span style="color:var(--text-1);"><?= e(date('H:i', strtotime($ev['starts_at']))) ?></span>
                    </div>
                    <div style="flex:1;">
                        <div style="font-weight:600;"><?= e($ev['title']) ?></div>
                        <?php if ($ev['description']): ?><div style="font-size:12px;color:var(--text-1);margin-top:4px;"><?= e($ev['description']) ?></div><?php endif; ?>
                    </div>
                    <div style="display:flex;gap:6px;">
                        <a href="/calendar/events/<?= (int) $ev['id'] ?>/edit" class="btn btn--ghost" style="padding:6px 12px;font-size:12px;">✏</a>
                        <form method="POST" action="/calendar/events/<?= (int) $ev['id'] ?>/delete" style="margin:0;">
                            <?= csrf_field() ?>
                            <button type="submit" class="btn btn--ghost" style="padding:6px 12px;font-size:12px;color:#FF647C;" onclick="return confirm('Удалить?');">🗑</button>
                        </form>
                    </div>
                </div>
            <?php endforeach; ?>
        </div>
    <?php endif; ?>
</div>
