<?php
$lastOutput = $_SESSION['terminal_last_output'] ?? [];
$history = $_SESSION['terminal_history'] ?? [];
?>
<style>
.terminal-app { padding: 20px; font-family: var(--font-mono); font-size: 13px; color: #C5D0E6; }
.terminal-app__output { display: flex; flex-direction: column; gap: 4px; margin-bottom: 20px; }
.terminal-line { line-height: 1.5; white-space: pre-wrap; word-break: break-word; }
.terminal-line--out { color: #C5D0E6; }
.terminal-line--err { color: #FF647C; }
.terminal-line--ok { color: #45D6A0; }
.terminal-line--info { color: #6C8CFF; }
.terminal-line--cmd { color: #9B7CFF; }
.terminal-prompt { color: #45D6A0; }
.terminal-app__form { display: flex; gap: 8px; align-items: center; }
.terminal-app__prompt { color: #45D6A0; white-space: nowrap; }
.terminal-app__input { flex: 1; padding: 8px 12px; background: rgba(0,0,0,0.3); border: 1px solid rgba(108,140,255,0.25); border-radius: 8px; color: #C5D0E6; font-family: var(--font-mono); font-size: 13px; outline: none; }
.terminal-app__input:focus { border-color: var(--accent); }
</style>

<div class="terminal-app">
    <div class="terminal-app__output">
        <div class="terminal-line terminal-line--info">NEXUS OS Terminal v1.0.0</div>
        <div class="terminal-line terminal-line--info">Введите 'help' для списка команд</div>
        <div class="terminal-line"></div>

        <?php foreach ($history as $h): ?>
            <div class="terminal-line terminal-line--cmd">$ <?= e($h) ?></div>
        <?php endforeach; ?>

        <?php foreach ($lastOutput as $line): ?>
            <?php if (($line['type'] ?? '') === 'clear') continue; ?>
            <div class="terminal-line terminal-line--<?= e($line['type']) ?>"><?= e($line['text']) ?></div>
        <?php endforeach; ?>
    </div>

    <form method="POST" action="/terminal/execute" class="terminal-app__form" autocomplete="off">
        <?= csrf_field() ?>
        <span class="terminal-app__prompt">nexus@user:/$</span>
        <input type="text" name="command" class="terminal-app__input" placeholder="Введите команду..." autofocus>
    </form>
</div>
