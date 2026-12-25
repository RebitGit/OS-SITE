<?php if (class_exists('Flash')): ?>
    <?php foreach (Flash::pull() as $f): ?>
        <div class="flash flash--<?= e($f['type']) ?>" role="alert">
            <span class="flash__dot"></span>
            <span class="flash__text"><?= e($f['message']) ?></span>
        </div>
    <?php endforeach; ?>
<?php endif; ?>
