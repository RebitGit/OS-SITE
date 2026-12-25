<?php
use App\Models\UserApplication;
$userId = (int) \App\Core\Session::get('user_id');
?>
<main class="desktop">
    <?php include BASE_PATH . '/resources/views/partials/widgets.php'; ?>
    <?php if (!empty($todayNotes)): ?>
<div class="calendar-banner">
  <strong>🔔 Напоминания на сегодня:</strong>
  <ul>
  <?php foreach ($todayNotes as $n): ?>
      <li><?= htmlspecialchars($n['title']) ?><?= $n['body'] ? ' — ' . htmlspecialchars($n['body']) : '' ?></li>
  <?php endforeach; ?>
  </ul>
</div>
<?php endif; ?>
<div class="desktop__icons">
        <?php foreach ($apps as $key => $meta): ?>
            <form method="POST" action="/desktop/apps/open" class="desktop-icon">
                <?= csrf_field() ?>
                <input type="hidden" name="app_key" value="<?= e($key) ?>">
                <button type="submit" class="desktop-icon__btn" title="<?= e($meta['name']) ?>">
                    <span class="desktop-icon__glyph" data-icon="<?= e($meta['icon']) ?>">
                        <?= app_icon($meta['icon']) ?>
                    </span>
                    <span class="desktop-icon__label"><?= e($meta['name']) ?></span>
                </button>
            </form>
        <?php endforeach; ?>
    </div>

    <?php foreach ($openApps as $app): ?>
        <?php
        $isActive = (int) $app['is_active'] === 1;
        $isMinimized = (int) $app['is_minimized'] === 1;
        $appCfg = $apps[$app['app_key']] ?? ['name' => $app['title'], 'icon' => 'app'];
        $stateJson = json_decode($app['state_json'] ?? '{}', true) ?: []; $isMaximized = !empty($stateJson['maximized']);
        $appData = $appDataMap[(int) $app['id']] ?? [];
        ?>

        <section class="window <?= $isActive ? 'window--active' : '' ?> <?= $isMinimized ? 'window--minimized' : '' ?> <?= $isMaximized ? 'window--maximized' : '' ?>"
                 <?php if ($isMaximized): ?>
                     style="z-index: <?= (int) $app['z_index'] + 10 ?>;"
                 <?php else: ?>
                     style="left: <?= (int) $app['position_x'] ?>px; top: <?= (int) $app['position_y'] ?>px;
                            width: <?= (int) $app['size_w'] ?>px; height: <?= (int) $app['size_h'] ?>px;
                            z-index: <?= (int) $app['z_index'] + 10 ?>;"
                 <?php endif; ?>>
            <header class="window__titlebar">
                <form method="POST" action="/desktop/apps/activate" class="window__title-form">
                    <?= csrf_field() ?>
                    <input type="hidden" name="id" value="<?= (int) $app['id'] ?>">
                    <button type="submit" class="window__title-btn">
                        <span class="window__icon"><?= app_icon($appCfg['icon'] ?? 'app') ?></span>
                        <span class="window__title"><?= e($app['title']) ?></span>
                    </button>
                </form>

                <?php $appId = (int) $app['id']; $isMaximized = $isMaximized; $posX = (int) $app['position_x']; $posY = (int) $app['position_y']; include BASE_PATH . '/resources/views/partials/window-controls.php'; ?>
            </header>

            <div class="window__body">
                <?php
                $viewFile = BASE_PATH . '/resources/views/applications/' . $app['app_key'] . '/index.php';
                if (is_file($viewFile)) {
                    extract($appData, EXTR_SKIP);
                    $app_key = $app['app_key'];
                    $app_id = (int) $app['id'];
                    require $viewFile;
                } else {
                    echo '<div class="app-placeholder">';
                    echo '<div class="app-placeholder__icon">' . app_icon($appCfg['icon'] ?? 'app') . '</div>';
                    echo '<h2>' . e($app['title']) . '</h2>';
                    echo '<p>Приложение не найдено.</p>';
                    echo '</div>';
                }
                ?>
            </div>
        </section>
    <?php endforeach; ?>

    <?php if (!empty($_SESSION['moving_app_id'])): ?>
        <?php
        $movingId = (int) $_SESSION['moving_app_id'];
        $movingApp = \App\Models\UserApplication::find((int) \App\Core\Session::get('user_id'), $movingId);
        ?>
        <div class="place-overlay">
            <div class="place-overlay__hint">
                🖱 Кликните по рабочему столу, куда переместить <strong><?= e($movingApp['title'] ?? 'окно') ?></strong>
            </div>
            <form method="POST" action="/desktop/apps/place" class="place-overlay__form">
                <?= csrf_field() ?>
                <input type="image" src="data:image/svg+xml;utf8,<svg xmlns='http://www.w3.org/2000/svg' width='10' height='10'/>" name="place" alt="" class="place-overlay__area" onclick="return true;">
            </form>
            <form method="POST" action="/desktop/apps/cancel-move" class="place-overlay__cancel">
                <?= csrf_field() ?>
                <button type="submit" class="btn-neon" style="padding:8px 20px;">Отменить</button>
            </form>
        </div>
    <?php endif; ?>
</main>
