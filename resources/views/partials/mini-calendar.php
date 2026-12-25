<?php
if (empty($_SESSION['show_mini_calendar'])) return;
$year = (int) date('Y');
$month = (int) date('n');
$firstDay = (int) date('N', mktime(0, 0, 0, $month, 1, $year));
$daysInMonth = (int) date('t', mktime(0, 0, 0, $month, 1, $year));
$today = date('Y-n-j');
?>
<div class="mini-calendar">
    <div class="mini-calendar__header">
        <span><?= date('F Y', mktime(0, 0, 0, $month, 1, $year)) ?></span>
    </div>
    <div class="mini-calendar__grid">
        <?php foreach (['Пн','Вт','Ср','Чт','Пт','Сб','Вс'] as $d): ?>
            <div class="mini-calendar__dow"><?= $d ?></div>
        <?php endforeach; ?>
        <?php for ($i = 1; $i < $firstDay; $i++): ?>
            <div class="mini-calendar__day mini-calendar__day--empty"></div>
        <?php endfor; ?>
        <?php for ($d = 1; $d <= $daysInMonth; $d++): ?>
            <div class="mini-calendar__day <?= "$year-$month-$d" === $today ? 'mini-calendar__day--today' : '' ?>"><?= $d ?></div>
        <?php endfor; ?>
    </div>
</div>
<style>
.mini-calendar {
    position: fixed; bottom: 70px; right: 12px; width: 280px;
    background: rgba(21,30,45,0.98);
    backdrop-filter: blur(28px);
    border: 1px solid rgba(108,140,255,0.25);
    border-radius: 16px;
    padding: 16px;
    z-index: 998;
    box-shadow: var(--shadow-lg);
}
.mini-calendar__header { text-align: center; font-size: 14px; font-weight: 700; margin-bottom: 12px; }
.mini-calendar__grid { display: grid; grid-template-columns: repeat(7, 1fr); gap: 2px; }
.mini-calendar__dow { padding: 4px; text-align: center; font-size: 10px; color: var(--text-1); text-transform: uppercase; }
.mini-calendar__day { padding: 6px 4px; text-align: center; font-size: 12px; border-radius: 6px; }
.mini-calendar__day--empty { }
.mini-calendar__day--today { background: var(--accent); color: #fff; font-weight: 700; }
</style>
