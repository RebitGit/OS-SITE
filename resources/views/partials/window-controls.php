<?php
$appId = $appId ?? 0;
$isMaximized = $isMaximized ?? false;
$isMoving = !empty($_SESSION['moving_app_id']) && (int) $_SESSION['moving_app_id'] === (int) $appId;
?>
<div class="window__controls">
    <?php if (!$isMaximized): ?>
        <?php if ($isMoving): ?>
            <form method="POST" action="/desktop/apps/cancel-move" class="window__ctrl-form">
                <?= csrf_field() ?>
                <button type="submit" class="window__ctrl window__ctrl--move-active" title="Отменить перемещение">✕</button>
            </form>
        <?php else: ?>
            <form method="POST" action="/desktop/apps/start-move" class="window__ctrl-form">
                <?= csrf_field() ?>
                <input type="hidden" name="id" value="<?= (int) $appId ?>">
                <button type="submit" class="window__ctrl window__ctrl--move" title="Переместить (клик по рабочему столу)">🖱</button>
            </form>
        <?php endif; ?>

        <form method="POST" action="/desktop/apps/snap" class="window__ctrl-form">
            <?= csrf_field() ?>
            <input type="hidden" name="id" value="<?= (int) $appId ?>">
            <input type="hidden" name="zone" value="left">
            <button type="submit" class="window__ctrl window__ctrl--snap" title="Слева">◧</button>
        </form>
        <form method="POST" action="/desktop/apps/snap" class="window__ctrl-form">
            <?= csrf_field() ?>
            <input type="hidden" name="id" value="<?= (int) $appId ?>">
            <input type="hidden" name="zone" value="right">
            <button type="submit" class="window__ctrl window__ctrl--snap" title="Справа">◨</button>
        </form>
    <?php endif; ?>

    <form method="POST" action="/desktop/apps/minimize" class="window__ctrl-form">
        <?= csrf_field() ?>
        <input type="hidden" name="id" value="<?= (int) $appId ?>">
        <button type="submit" class="window__ctrl window__ctrl--min" title="Свернуть">–</button>
    </form>

    <form method="POST" action="<?= $isMaximized ? '/desktop/apps/restore' : '/desktop/apps/maximize' ?>" class="window__ctrl-form">
        <?= csrf_field() ?>
        <input type="hidden" name="id" value="<?= (int) $appId ?>">
        <button type="submit" class="window__ctrl window__ctrl--max" title="<?= $isMaximized ? 'Восстановить' : 'Развернуть' ?>">
            <?= $isMaximized ? '❐' : '☐' ?>
        </button>
    </form>

    <form method="POST" action="/desktop/apps/close" class="window__ctrl-form">
        <?= csrf_field() ?>
        <input type="hidden" name="id" value="<?= (int) $appId ?>">
        <button type="submit" class="window__ctrl window__ctrl--close" title="Закрыть">×</button>
    </form>
</div>
