<?php
if (session_status() === PHP_SESSION_NONE) @session_start();

// === Подключение к БД ===
$pdo = null;
try {
    if (class_exists('App\\Core\\Database')) {
        $ref = new ReflectionClass('App\\Core\\Database');
        if ($ref->hasMethod('pdo')) {
            $pdo = \App\Core\Database::pdo();
        } elseif ($ref->hasMethod('query')) {
            $pdo = \App\Core\Database::query('SELECT 1')->getPdo();
        }
    }
} catch (\Throwable $e) {
    $pdo = null;
}

if (!$pdo) {
    // Fallback: прямое подключение из config
    $dbHost = 'localhost'; $dbName = 'nexus_os'; $dbUser = 'root'; $dbPass = '';
    $cfgFile = __DIR__ . '/../config/database.php';
    if (is_file($cfgFile)) {
        $cfg = require $cfgFile;
        $dbHost = $cfg['host'] ?? $dbHost;
        $dbName = $cfg['database'] ?? $cfg['name'] ?? $dbName;
        $dbUser = $cfg['username'] ?? $cfg['user'] ?? $dbUser;
        $dbPass = $cfg['password'] ?? $cfg['pass'] ?? $dbPass;
    }
    try {
        $pdo = new PDO("mysql:host=$dbHost;dbname=$dbName;charset=utf8mb4", $dbUser, $dbPass, [
            PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
        ]);
    } catch (\Throwable $e) {
        die('DB error: ' . htmlspecialchars($e->getMessage()));
    }
}

$userId = (int) ($_SESSION['user_id'] ?? 1);

// === POST: add / delete ===
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $action = $_POST['action'] ?? '';

    if ($action === 'add') {
        $date  = $_POST['note_date'] ?? '';
        $time  = $_POST['remind_time'] ?? '';
        $title = trim($_POST['title'] ?? '');
        $body  = trim($_POST['body'] ?? '');
        $remind = isset($_POST['remind']) ? 1 : 0;

        if ($date !== '' && $title !== '') {
            if ($time === '') $time = null;
            $stmt = $pdo->prepare('INSERT INTO calendar_notes (user_id, note_date, remind_time, title, body, remind) VALUES (?, ?, ?, ?, ?, ?)');
            $stmt->execute([$userId, $date, $time, $title, $body, $remind]);
        }
        $ts = strtotime($date);
        header('Location: /calendar.php?month=' . date('n', $ts) . '&year=' . date('Y', $ts) . '&date=' . urlencode($date));
        exit;
    }

    if ($action === 'delete') {
        $id = (int) ($_POST['id'] ?? 0);
        $stmt = $pdo->prepare('DELETE FROM calendar_notes WHERE id = ? AND user_id = ?');
        $stmt->execute([$id, $userId]);
        header('Location: /calendar.php');
        exit;
    }
}

// === GET: месяц, год, выбранная дата ===
$month = (int) ($_GET['month'] ?? date('n'));
$year  = (int) ($_GET['year'] ?? date('Y'));
$selectedDate = (string) ($_GET['date'] ?? '');
$today = date('Y-m-d');

if ($month < 1) { $month = 12; $year--; }
if ($month > 12) { $month = 1; $year++; }

$first = sprintf('%04d-%02d-01', $year, $month);
$last  = date('Y-m-t', strtotime($first));

$stmt = $pdo->prepare('SELECT * FROM calendar_notes WHERE user_id = ? AND note_date BETWEEN ? AND ? ORDER BY note_date, remind_time, id');
$stmt->execute([$userId, $first, $last]);
$rows = $stmt->fetchAll();

$notesByDate = [];
foreach ($rows as $r) {
    $notesByDate[$r['note_date']][] = $r;
}

$monthName = ['','Январь','Февраль','Март','Апрель','Май','Июнь','Июль','Август','Сентябрь','Октябрь','Ноябрь','Декабрь'][$month];
$firstTs = strtotime($first);
$daysInMonth = (int) date('t', $firstTs);
$startWeekday = (int) date('N', $firstTs);

$prevMonth = $month - 1; $prevYear = $year;
if ($prevMonth < 1) { $prevMonth = 12; $prevYear--; }
$nextMonth = $month + 1; $nextYear = $year;
if ($nextMonth > 12) { $nextMonth = 1; $nextYear++; }

$formDate = $selectedDate ?: $today;
?>
<!DOCTYPE html>
<html lang="ru">
<head>
<meta charset="utf-8">
<title>🗓 Календарь — NEXUS OS</title>
<style>
    * { box-sizing: border-box; }
    body { margin: 0; padding: 20px; background: #0f1117; color: #e5e9f0; font-family: monospace; }
    a { color: #8fa6ff; text-decoration: none; }
    .back { display: inline-block; margin-bottom: 12px; }
    .cal-header { display: flex; justify-content: space-between; align-items: center; margin-bottom: 12px; }
    .cal-header h2 { margin: 0; }
    .cal-nav { display: inline-block; padding: 6px 12px; background: #1e2230; border: 1px solid #2c3244; border-radius: 6px; color: #e5e9f0; }
    .cal-nav:hover { background: #283047; }
    .cal-grid { display: grid; grid-template-columns: repeat(7, 1fr); gap: 4px; }
    .cal-weekday { text-align: center; font-weight: 600; font-size: 12px; color: #8a93a8; padding: 6px; }
    .cal-day { display: block; min-height: 80px; background: #1e2230; border: 1px solid #2c3244; border-radius: 6px; padding: 6px; font-size: 12px; color: #e5e9f0; text-decoration: none; cursor: pointer; transition: background .15s, border-color .15s, box-shadow .15s; }
    .cal-day:hover { background: #283047; border-color: #6a8cff; box-shadow: 0 0 0 2px rgba(106,140,255,.4); }
    .cal-day--empty { background: transparent; border: none; cursor: default; }
    .cal-day--today { border-color: #6a8cff; }
    .cal-day--selected { background: #2b3a5a; border-color: #8fa6ff; box-shadow: 0 0 0 2px rgba(143,166,255,.6); }
    .cal-day__num { font-weight: 600; margin-bottom: 4px; }
    .cal-note { background: #2c3244; border-radius: 4px; padding: 2px 4px; margin-top: 2px; display: flex; justify-content: space-between; align-items: center; font-size: 11px; }
    .cal-note__time { color: #8fd6ff; font-weight: 600; margin-right: 4px; }
    .cal-note__del { background: none; border: none; color: #ff6b6b; cursor: pointer; font-weight: 700; }
    .cal-add { margin-top: 16px; padding: 12px; background: #1e2230; border-radius: 8px; }
    .cal-add h3 { margin: 0 0 8px; font-size: 15px; }
    .cal-add__row { display: flex; gap: 8px; margin-bottom: 8px; }
    .cal-add input[type=text], .cal-add input[type=time] { flex: 1; padding: 6px; background: #11141c; border: 1px solid #2c3244; color: #e5e9f0; border-radius: 4px; }
    .cal-add button { width: 100%; padding: 10px; background: #6a8cff; border: none; color: #fff; font-weight: 600; border-radius: 6px; cursor: pointer; font-family: monospace; }
    .cal-add button:hover { background: #8fa6ff; }
</style>
</head>
<body>

<a href="/desktop" class="back">← Назад в NEXUS OS</a>

<div class="cal-header">
    <a class="cal-nav" href="/calendar.php?month=<?= $prevMonth ?>&year=<?= $prevYear ?>">←</a>
    <h2><?= $monthName ?> <?= $year ?></h2>
    <a class="cal-nav" href="/calendar.php?month=<?= $nextMonth ?>&year=<?= $nextYear ?>">→</a>
</div>

<div class="cal-grid">
    <div class="cal-weekday">Пн</div>
    <div class="cal-weekday">Вт</div>
    <div class="cal-weekday">Ср</div>
    <div class="cal-weekday">Чт</div>
    <div class="cal-weekday">Пт</div>
    <div class="cal-weekday">Сб</div>
    <div class="cal-weekday">Вс</div>

    <?php for ($i = 1; $i < $startWeekday; $i++): ?>
        <div class="cal-day cal-day--empty"></div>
    <?php endfor; ?>

    <?php for ($d = 1; $d <= $daysInMonth; $d++):
        $dateStr = sprintf('%04d-%02d-%02d', $year, $month, $d);
        $isToday = $dateStr === $today;
        $isSelected = $dateStr === $selectedDate;
        $notes = $notesByDate[$dateStr] ?? [];
        $cls = 'cal-day';
        if ($isToday) $cls .= ' cal-day--today';
        if ($isSelected) $cls .= ' cal-day--selected';
    ?>
        <a class="<?= $cls ?>"
           href="/calendar.php?month=<?= $month ?>&year=<?= $year ?>&date=<?= urlencode($dateStr) ?>">
            <div class="cal-day__num"><?= $d ?></div>
            <?php foreach ($notes as $n): ?>
                <div class="cal-note">
                    <?php if (!empty($n['remind_time'])): ?>
                        <span class="cal-note__time"><?= substr($n['remind_time'], 0, 5) ?></span>
                    <?php endif; ?>
                    <span><?= htmlspecialchars($n['title']) ?></span>
                </div>
            <?php endforeach; ?>
        </a>
    <?php endfor; ?>
</div>

<?php if ($selectedDate): ?>
<div class="cal-add">
    <h3>Добавить напоминание на <?= htmlspecialchars($selectedDate) ?></h3>
    <form method="POST" action="/calendar.php">
        <input type="hidden" name="action" value="add">
        <input type="hidden" name="note_date" value="<?= htmlspecialchars($selectedDate) ?>">
        <div class="cal-add__row">
            <input type="time" name="remind_time" value="09:00">
            <input type="text" name="title" placeholder="Название" required>
        </div>
        <div class="cal-add__row">
            <input type="text" name="body" placeholder="Описание (необязательно)">
            <label><input type="checkbox" name="remind" value="1" checked> Напомнить</label>
        </div>
        <button type="submit">Сохранить</button>
    </form>
</div>
<?php endif; ?>

</body>
</html>
