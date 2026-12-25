<?php
$today = $today ?? date('Y-m-d');
$selectedDate = $selectedDate ?? '';
$notesByDate = $notesByDate ?? [];
$month = $month ?? (int) date('n');
$year = $year ?? (int) date('Y');

$monthName = ['','Январь','Февраль','Март','Апрель','Май','Июнь','Июль','Август','Сентябрь','Октябрь','Ноябрь','Декабрь'][$month];
$firstTs = strtotime(sprintf('%04d-%02d-01', $year, $month));
$daysInMonth = (int) date('t', $firstTs);
$startWeekday = (int) date('N', $firstTs);

$prevMonth = $month - 1; $prevYear = $year;
if ($prevMonth < 1) { $prevMonth = 12; $prevYear--; }
$nextMonth = $month + 1; $nextYear = $year;
if ($nextMonth > 12) { $nextMonth = 1; $nextYear++; }

$formDate = $selectedDate ?: $today;
?>
<div class="calendar-app">
    <div class="calendar-header">
        <a class="btn" href="/calendar?month=<?= $prevMonth ?>&year=<?= $prevYear ?>">←</a>
        <h2><?= $monthName ?> <?= $year ?></h2>
        <a class="btn" href="/calendar?month=<?= $nextMonth ?>&year=<?= $nextYear ?>">→</a>
    </div>

    <div class="calendar-grid">
        <div class="calendar-weekday">Пн</div>
        <div class="calendar-weekday">Вт</div>
        <div class="calendar-weekday">Ср</div>
        <div class="calendar-weekday">Чт</div>
        <div class="calendar-weekday">Пт</div>
        <div class="calendar-weekday">Сб</div>
        <div class="calendar-weekday">Вс</div>

        <?php for ($i = 1; $i < $startWeekday; $i++): ?>
            <div class="calendar-day calendar-day--empty"></div>
        <?php endfor; ?>

        <?php for ($d = 1; $d <= $daysInMonth; $d++):
            $dateStr = sprintf('%04d-%02d-%02d', $year, $month, $d);
            $isToday = $dateStr === $today;
            $isSelected = $dateStr === $selectedDate;
            $notes = $notesByDate[$dateStr] ?? [];
            $cls = 'calendar-day';
            if ($isToday) $cls .= ' calendar-day--today';
            if ($isSelected) $cls .= ' calendar-day--selected';
        ?>
            <a class="<?= $cls ?>"
               href="/calendar?month=<?= $month ?>&year=<?= $year ?>&date=<?= urlencode($dateStr) ?>">
                <div class="calendar-day__num"><?= $d ?></div>
                <?php foreach ($notes as $n): ?>
                    <div class="calendar-note">
                        <?php if (!empty($n['remind_time'])): ?>
                            <span class="calendar-note__time"><?= substr($n['remind_time'], 0, 5) ?></span>
                        <?php endif; ?>
                        <span class="calendar-note__title"><?= htmlspecialchars($n['title']) ?></span>
                        <form method="POST" action="/calendar/delete" style="display:inline;" onclick="event.stopPropagation();">
                            <?= csrf_field() ?>
                            <input type="hidden" name="id" value="<?= (int)$n['id'] ?>">
                            <button type="submit" class="calendar-note__del" title="Удалить">×</button>
                        </form>
                    </div>
                <?php endforeach; ?>
            </a>
        <?php endfor; ?>
    </div>

    <div class="calendar-add">
        <h3>Добавить напоминание на <?= htmlspecialchars($formDate) ?></h3>
        <form method="POST" action="/calendar/add">
            <?= csrf_field() ?>
            <input type="hidden" name="note_date" value="<?= htmlspecialchars($formDate) ?>">
            <div class="calendar-add__row">
                <input type="time" name="remind_time" value="09:00">
                <input type="text" name="title" placeholder="Название" required>
            </div>
            <div class="calendar-add__row">
                <input type="text" name="body" placeholder="Описание (необязательно)">
                <label><input type="checkbox" name="remind" value="1" checked> Напомнить</label>
            </div>
            <button type="submit" class="btn btn--primary">Сохранить</button>
        </form>
    </div>
</div>
