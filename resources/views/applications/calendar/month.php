<style>
.cal-app { padding: 20px; }
.cal-toolbar { display: flex; gap: 12px; align-items: center; margin-bottom: 16px; flex-wrap: wrap; }
.cal-toolbar h2 { margin: 0; }
.cal-nav { display: flex; gap: 6px; }
.cal-nav a { padding: 6px 12px; border-radius: 8px; background: rgba(108,140,255,0.1); border: 1px solid rgba(108,140,255,0.25); color: var(--text-0); text-decoration: none; font-size: 12px; }
.cal-grid { display: grid; grid-template-columns: repeat(7, 1fr); gap: 6px; }
.cal-dow { padding: 8px; text-align: center; font-size: 11px; color: var(--text-1); text-transform: uppercase; letter-spacing: 0.05em; }
.cal-cell { min-height: 100px; padding: 8px; background: rgba(15,22,35,0.6); border: 1px solid rgba(108,140,255,0.1); border-radius: 8px; }
.cal-cell--today { border-color: var(--accent); background: rgba(108,140,255,0.1); }
.cal-cell--empty { background: transparent; border-color: transparent; }
.cal-day { font-size: 13px; font-weight: 600; margin-bottom: 4px; }
.cal-event { padding: 3px 6px; margin-bottom: 3px; border-radius: 4px; background: rgba(108,140,255,0.25); font-size: 10px; color: var(--text-0); overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
.cal-event a { color: inherit; text-decoration: none; }
</style>

<div class="cal-app">
    <div class="cal-toolbar">
        <h2><?= e($title) ?></h2>
        <div class="cal-nav">
            <?php
            $prevM = $month - 1; $prevY = $year;
            if ($prevM < 1) { $prevM = 12; $prevY--; }
            $nextM = $month + 1; $nextY = $year;
            if ($nextM > 12) { $nextM = 1; $nextY++; }
            ?>
            <a href="/calendar?y=<?= $prevY ?>&m=<?= $prevM ?>">← Пред.</a>
            <a href="/calendar">Сегодня</a>
            <a href="/calendar?y=<?= $nextY ?>&m=<?= $nextM ?>">След. →</a>
            <a href="/calendar/list">Список</a>
            <a href="/calendar/events/new" style="background: linear-gradient(135deg, #6C8CFF, #9B7CFF); border:none;">+ Событие</a>
        </div>
    </div>

    <div class="cal-grid">
        <?php foreach (['Пн','Вт','Ср','Чт','Пт','Сб','Вс'] as $dow): ?>
            <div class="cal-dow"><?= $dow ?></div>
        <?php endforeach; ?>

        <?php
        $firstDay = (int) date('N', mktime(0,0,0,$month,1,$year));
        $daysInMonth = (int) date('t', mktime(0,0,0,$month,1,$year));
        $today = date('Y-n-j');

        // Пустые клетки до первого дня
        for ($i = 1; $i < $firstDay; $i++) {
            echo '<div class="cal-cell cal-cell--empty"></div>';
        }

        for ($d = 1; $d <= $daysInMonth; $d++) {
            $isToday = ($today === "$year-$month-$d");
            echo '<div class="cal-cell ' . ($isToday ? 'cal-cell--today' : '') . '">';
            echo '<div class="cal-day">' . $d . '</div>';
            foreach (($byDay[$d] ?? []) ?? [] as $ev) {
                echo '<div class="cal-event"><a href="/calendar/events/' . (int) $ev['id'] . '/edit">' . e(mb_substr($ev['title'], 0, 20)) . '</a></div>';
            }
            echo '</div>';
        }
        ?>
    </div>
</div>
