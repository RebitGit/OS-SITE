<?php
$history = $history ?? [];
$expr = $expr ?? '';
$result = $result ?? null;
$error = $error ?? null;
?>
<style>
.calc-wrap { padding: 24px; max-width: 460px; margin: 0 auto; font-family: var(--font); }
.calc-display { padding: 20px; background: rgba(15,22,35,0.85); border: 1px solid rgba(108,140,255,0.2); border-radius: 12px; margin-bottom: 16px; text-align: right; min-height: 88px; }
.calc-display__expr { color: var(--text-1); font-family: var(--font-mono); font-size: 13px; min-height: 18px; }
.calc-display__result { color: var(--text-0); font-family: var(--font-mono); font-size: 32px; font-weight: 700; margin-top: 4px; }
.calc-display__error { color: var(--danger); font-size: 13px; margin-top: 4px; }
.calc-form { display: flex; gap: 8px; margin-bottom: 16px; }
.calc-form input { flex: 1; padding: 14px 18px; background: rgba(15,22,35,0.85); border: 1px solid rgba(108,140,255,0.25); border-radius: 10px; color: var(--text-0); font-family: var(--font-mono); font-size: 16px; outline: none; }
.calc-form input:focus { border-color: var(--accent); box-shadow: 0 0 0 3px rgba(108,140,255,0.15); }
.calc-form button { padding: 14px 24px; font-size: 18px; }
.calc-pad { display: grid; grid-template-columns: repeat(4, 1fr); gap: 8px; margin-bottom: 16px; }
.calc-btn { padding: 16px; border-radius: 10px; border: 1px solid rgba(108,140,255,0.2); background: rgba(21,30,45,0.85); color: var(--text-0); font-size: 16px; font-weight: 600; cursor: pointer; transition: all .15s; font-family: var(--font-mono); }
.calc-btn:hover { background: rgba(108,140,255,0.18); border-color: var(--accent); }
.calc-btn--op { color: var(--accent); }
.calc-btn--fn { color: var(--cyan); background: rgba(69,214,160,0.1); }
.calc-btn--eq { background: linear-gradient(135deg, var(--accent), var(--accent-2)); color: #fff; border: none; }
.calc-btn--eq:hover { box-shadow: var(--neon-glow); }
.calc-history { padding: 14px; background: rgba(15,22,35,0.7); border: 1px solid rgba(108,140,255,0.15); border-radius: 10px; max-height: 220px; overflow-y: auto; }
.calc-history__item { padding: 6px 0; border-bottom: 1px solid rgba(108,140,255,0.08); font-family: var(--font-mono); font-size: 12px; color: var(--text-1); }
.calc-history__item:last-child { border-bottom: none; }
.calc-history__item strong { color: var(--text-0); }
</style>

<div class="calc-wrap">
    <div class="calc-display">
        <div class="calc-display__expr"><?= e($expr) ?></div>
        <?php if ($result !== null): ?>
            <div class="calc-display__result">= <?= is_numeric($result) ? e(rtrim(rtrim(number_format((float) $result, 10, '.', ''), '0'), '.')) : e((string) $result) ?></div>
        <?php endif; ?>
        <?php if ($error): ?>
            <div class="calc-display__error">⚠ <?= e($error) ?></div>
        <?php endif; ?>
    </div>

    <form method="POST" action="/calculator/evaluate" class="calc-form" id="calc-form">
        <?= csrf_field() ?>
        <input type="text" name="expr" id="calc-input" value="<?= e($expr) ?>" placeholder="Введите выражение..." autofocus>
        <button type="submit" class="btn-neon">=</button>
    </form>

    <div class="calc-pad">
        <?php
        $buttons = [
            ['C', 'fn'], ['(', 'fn'], [')', 'fn'], ['/', 'op'],
            ['7', 'num'], ['8', 'num'], ['9', 'num'], ['*', 'op'],
            ['4', 'num'], ['5', 'num'], ['6', 'num'], ['-', 'op'],
            ['1', 'num'], ['2', 'num'], ['3', 'num'], ['+', 'op'],
            ['0', 'num'], ['.', 'num'], ['sqrt(', 'fn'], ['^', 'op'],
        ];
        foreach ($buttons as [$label, $type]):
        ?>
            <form method="POST" action="/calculator/evaluate" style="margin:0;">
                <?= csrf_field() ?>
                <input type="hidden" name="expr" value="<?= e($expr) ?><?= $type === 'fn' && $label === 'C' ? '' : ($label === 'sqrt(' ? 'sqrt(' : $label) ?>">
                <button type="submit" class="calc-btn calc-btn--<?= $type ?>" style="width:100%;">
                    <?= e($label === 'C' ? 'C' : $label) ?>
                </button>
            </form>
        <?php endforeach; ?>
    </div>

    <p style="font-size:11px;color:var(--text-1);text-align:center;margin:0 0 16px;">
        Поддерживается: + - * / ^ % sqrt() скобки
    </p>

    <?php if (!empty($history)): ?>
        <h3 style="margin:0 0 8px;font-size:12px;color:var(--text-1);text-transform:uppercase;letter-spacing:0.06em;">История</h3>
        <div class="calc-history">
            <?php foreach ($history as $h): ?>
                <div class="calc-history__item"><?= e($h['expr']) ?> = <strong><?= e((string) $h['result']) ?></strong></div>
            <?php endforeach; ?>
        </div>
    <?php endif; ?>
</div>
