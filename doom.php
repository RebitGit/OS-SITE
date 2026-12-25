cd "/home/student/Рабочий стол/nexus-os/nexus-os"

cat > public/doom.php <<'PHPEOF'
<?php
/**
 * DOOM-подобный raycasting-шутер — всё в одном файле.
 * Открыть: http://localhost:8081/doom.php
 * Без JavaScript. Управление — кнопки-формы.
 */
declare(strict_types=1);

session_start();

const MAP = [
    [1,1,1,1,1,1,1,1,1,1,1,1],
    [1,0,0,0,0,0,0,0,0,0,0,1],
    [1,0,1,1,0,1,1,1,0,1,0,1],
    [1,0,1,0,0,0,0,1,0,0,0,1],
    [1,0,1,0,1,1,0,1,1,1,0,1],
    [1,0,0,0,1,3,0,0,0,1,0,1],
    [1,0,1,0,1,1,0,1,0,1,0,1],
    [1,0,1,0,0,0,0,1,0,0,0,1],
    [1,0,1,1,1,1,0,1,1,1,0,1],
    [1,0,0,0,0,0,0,0,0,0,3,1],
    [1,0,1,1,1,1,1,1,1,1,0,1],
    [1,2,1,1,1,1,1,1,1,1,1,1],
];
const MAP_W = 12;
const MAP_H = 12;

/* ---------- Состояние ---------- */
function freshState(): array {
    $enemies = [];
    foreach (MAP as $y => $row) {
        foreach ($row as $x => $cell) {
            if ($cell === 3) $enemies[] = ['x' => $x + 0.5, 'y' => $y + 0.5, 'dead' => false];
        }
    }
    return [
        'x' => 1.5, 'y' => 1.5, 'angle' => 0.0,
        'hp' => 100, 'ammo' => 50, 'score' => 0, 'kills' => 0,
        'enemies' => $enemies,
        'msg' => 'Найди выход. Убей врагов.',
        'finished' => false,
    ];
}

if (empty($_SESSION['doom']) || isset($_POST['restart'])) {
    $_SESSION['doom'] = freshState();
}
$s = &$_SESSION['doom'];

function isWalkable(float $x, float $y): bool {
    $cx = (int)$x; $cy = (int)$y;
    if ($cx < 0 || $cy < 0 || $cx >= MAP_W || $cy >= MAP_H) return false;
    return in_array(MAP[$cy][$cx], [0,2,3], true);
}

function angleDiff(float $a, float $b): float {
    $d = $a - $b;
    while ($d > M_PI)  $d -= 2 * M_PI;
    while ($d < -M_PI) $d += 2 * M_PI;
    return $d;
}

function raycastHit(array $s): ?int {
    $best = null; $bestDist = 999;
    foreach ($s['enemies'] as $i => $e) {
        if ($e['dead']) continue;
        $dx = $e['x'] - $s['x']; $dy = $e['y'] - $s['y'];
        $dist = hypot($dx, $dy);
        if ($dist > 5) continue;
        $ang = atan2($dy, $dx);
        if (abs(angleDiff($ang, $s['angle'])) < 0.25 && $dist < $bestDist) {
            $bestDist = $dist; $best = $i;
        }
    }
    return $best;
}

/* ---------- Обработка действий ---------- */
if ($_SERVER['REQUEST_METHOD'] === 'POST' && !$s['finished']) {
    $move = $_POST['move'] ?? '';
    $act  = $_POST['action'] ?? '';

    if ($move === 'left')  $s['angle'] -= 0.12;
    if ($move === 'right') $s['angle'] += 0.12;

    if ($move === 'forward' || $move === 'back') {
        $step = $move === 'forward' ? 0.25 : -0.25;
        $nx = $s['x'] + cos($s['angle']) * $step;
        $ny = $s['y'] + sin($s['angle']) * $step;
        if (isWalkable($nx, $s['y'])) $s['x'] = $nx;
        if (isWalkable($s['x'], $ny)) $s['y'] = $ny;

        $cell = MAP[(int)$s['y']][(int)$s['x']] ?? 1;
        if ($cell === 2) {
            $s['finished'] = true;
            $s['msg'] = '🏆 ВЫХОД НАЙДЕН! Счёт: ' . $s['score'];
        }
    }

    if ($act === 'shoot' && $s['ammo'] > 0) {
        $s['ammo']--;
        $hit = raycastHit($s);
        if ($hit !== null) {
            $s['enemies'][$hit]['dead'] = true;
            $s['score'] += 100; $s['kills']++;
            $s['msg'] = '💥 Попадание! +100';
        } else {
            $s['msg'] = 'Промах.';
        }
    }

    foreach ($s['enemies'] as &$e) {
        if ($e['dead']) continue;
        $d = hypot($e['x'] - $s['x'], $e['y'] - $s['y']);
        if ($d < 0.8 && random_int(0, 3) === 0) {
            $s['hp'] -= 10;
            $s['msg'] = '🩸 Ты ранен!';
            if ($s['hp'] <= 0) {
                $s['hp'] = 0; $s['finished'] = true;
                $s['msg'] = '💀 Ты погиб. Счёт: ' . $s['score'];
            }
        }
    }
    unset($e);

    header('Location: doom.php');
    exit;
}

/* ---------- Raycast для рендера ---------- */
$RAYS = 80;
$FOV  = 1.0;
$columns = [];
for ($i = 0; $i < $RAYS; $i++) {
    $rayAng = $s['angle'] - $FOV/2 + ($FOV * $i / ($RAYS - 1));
    $dist = 0.1; $hit = false;
    while ($dist < 12 && !$hit) {
        $rx = $s['x'] + cos($rayAng) * $dist;
        $ry = $s['y'] + sin($rayAng) * $dist;
        $cx = (int)$rx; $cy = (int)$ry;
        if ($cx < 0 || $cy < 0 || $cx >= MAP_W || $cy >= MAP_H) { $hit = true; break; }
        $cell = MAP[$cy][$cx];
        if ($cell === 1 || $cell === 2) $hit = true;
        else $dist += 0.05;
    }
    $columns[] = min($dist, 12);
}

$enemiesOnScreen = [];
foreach ($s['enemies'] as $e) {
    if ($e['dead']) continue;
    $dx = $e['x'] - $s['x']; $dy = $e['y'] - $s['y'];
    $d = hypot($dx, $dy);
    if ($d > 8) continue;
    $diff = angleDiff(atan2($dy, $dx), $s['angle']);
    if (abs($diff) < $FOV / 2) {
        $enemiesOnScreen[] = [
            'x' => ($diff / ($FOV/2)) * ($RAYS/2) + $RAYS/2,
            'size' => max(2, 40 / $d),
        ];
    }
}
?>
<!DOCTYPE html>
<html lang="ru">
<head>
<meta charset="utf-8">
<title>🔫 DOOM — NEXUS OS</title>
<style>
    * { box-sizing: border-box; }
    body {
        margin: 0; padding: 20px;
        background: #111; color: #eee;
        font-family: monospace;
    }
    .hud {
        display: flex; gap: 20px; flex-wrap: wrap;
        color: #ff5555; margin-bottom: 12px; font-size: 15px;
        padding: 10px; background: #000; border: 2px solid #444;
    }
    .hud .msg { color: #88ff88; }
    .viewport {
        width: 100%; aspect-ratio: 16/9;
        background: #000; border: 3px solid #555;
        overflow: hidden; position: relative;
    }
    .viewport svg { width: 100%; height: 100%; display: block; }
    .controls {
        display: grid;
        grid-template-columns: 1fr 1fr 1fr;
        gap: 8px;
        margin-top: 12px;
        max-width: 500px;
    }
    .controls form { margin: 0; }
    .btn {
        width: 100%; padding: 14px 8px;
        background: #333; color: #eee;
        border: 2px solid #666; border-radius: 6px;
        font-size: 16px; cursor: pointer;
        font-family: monospace;
    }
    .btn:hover { background: #444; border-color: #888; }
    .btn--fire { background: #8b0000; border-color: #ff3333; color: #fff; }
    .btn--fire:hover { background: #b00000; }
    .center-btn { grid-column: 2; }
    .finished {
        text-align: center; padding: 80px 20px;
        background: #1a1a1a; border: 2px solid #555;
    }
    .finished h2 { color: #ffaa00; font-size: 28px; margin-bottom: 24px; }
    .back { color: #88aaff; text-decoration: none; margin-bottom: 12px; display: inline-block; }
</style>
</head>
<body>

<a href="/desktop" class="back">← Назад в NEXUS OS</a>

<div class="hud">
    <span>❤ HP: <?= (int)$s['hp'] ?></span>
    <span>🔫 AMMO: <?= (int)$s['ammo'] ?></span>
    <span>💀 KILLS: <?= (int)$s['kills'] ?></span>
    <span>⭐ SCORE: <?= (int)$s['score'] ?></span>
    <span class="msg"><?= htmlspecialchars($s['msg']) ?></span>
</div>

<?php if ($s['finished']): ?>
    <div class="finished">
        <h2><?= htmlspecialchars($s['msg']) ?></h2>
        <form method="POST">
            <button type="submit" name="restart" value="1" class="btn" style="max-width:300px;margin:0 auto;">🔄 Играть снова</button>
        </form>
    </div>
<?php else: ?>

    <div class="viewport">
        <svg viewBox="0 0 <?= $RAYS ?> 100" preserveAspectRatio="none">
            <rect x="0" y="0" width="<?= $RAYS ?>" height="50" fill="#1a1a2e"/>
            <rect x="0" y="50" width="<?= $RAYS ?>" height="50" fill="#2a1a0e"/>

            <?php foreach ($columns as $i => $d): ?>
                <?php
                $h = min(100, 70 / max($d, 0.3));
                $y = 50 - $h / 2;
                $bright = max(0.15, min(1, 1.8 - $d / 6));
                $r = (int)(220 * $bright);
                $g = (int)(150 * $bright);
                $b = (int)(90  * $bright);
                ?>
                <rect x="<?= $i ?>" y="<?= round($y,2) ?>" width="1" height="<?= round($h,2) ?>"
                      fill="rgb(<?= $r ?>,<?= $g ?>,<?= $b ?>)" />
            <?php endforeach; ?>

            <?php foreach ($enemiesOnScreen as $e): ?>
                <circle cx="<?= round($e['x'],2) ?>" cy="55"
                        r="<?= round($e['size']/10,2) ?>" fill="#ff2222"/>
            <?php endforeach; ?>

            <line x1="<?= $RAYS/2 ?>" y1="46" x2="<?= $RAYS/2 ?>" y2="54"
                  stroke="#00ff00" stroke-width="0.4"/>
        </svg>
    </div>

    <div class="controls">
        <form method="POST"><input type="hidden" name="move" value="left"><button class="btn">◀ Влево</button></form>
        <form method="POST"><input type="hidden" name="move" value="forward"><button class="btn">▲ Вперёд</button></form>
        <form method="POST"><input type="hidden" name="move" value="right"><button class="btn">Вправо ▶</button></form>

        <form method="POST"><input type="hidden" name="move" value="back"><button class="btn">▼ Назад</button></form>
        <form method="POST"><input type="hidden" name="action" value="shoot"><button class="btn btn--fire">🔥 СТРЕЛЯТЬ</button></form>
        <form method="POST"><input type="hidden" name="restart" value="1"><button class="btn">🔄 Заново</button></form>
    </div>

<?php endif; ?>

</body>
</html>
PHPEOF

php -l public/doom.php