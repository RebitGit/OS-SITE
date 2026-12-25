<h1>📋 Logs</h1>
<div style="display:flex;gap:8px;margin-bottom:16px;">
    <a href="/admin/logs/logins" class="admin-btn <?= ($tab ?? '') === 'logins' ? '' : '' ?>" style="<?= ($tab ?? '') === 'logins' ? 'background:rgba(108,140,255,0.3);' : '' ?>">Login History</a>
    <a href="/admin/logs/activity" class="admin-btn" style="<?= ($tab ?? '') === 'activity' ? 'background:rgba(108,140,255,0.3);' : '' ?>">Activity</a>
    <a href="/admin/logs/admin" class="admin-btn" style="<?= ($tab ?? '') === 'admin' ? 'background:rgba(108,140,255,0.3);' : '' ?>">Admin Ops</a>
</div>

<?php if (($tab ?? '') === 'logins'): ?>
    <table class="admin-table">
        <tr><th>Time</th><th>User</th><th>Email</th><th>Success</th><th>IP</th><th>UA</th></tr>
        <?php foreach ($logins as $l): ?>
            <tr>
                <td><?= e($l['created_at']) ?></td>
                <td><?= (int) ($l['user_id'] ?? 0) ?: '—' ?></td>
                <td><?= e($l['email']) ?></td>
                <td><span class="admin-badge admin-badge--<?= (int) $l['success'] ? 'active' : 'blocked' ?>"><?= (int) $l['success'] ? 'OK' : 'FAIL' ?></span></td>
                <td><?= e($l['ip_address']) ?></td>
                <td style="font-size:11px;color:var(--text-1);"><?= e(mb_substr($l['user_agent'], 0, 40)) ?></td>
            </tr>
        <?php endforeach; ?>
    </table>
<?php else: ?>
    <table class="admin-table">
        <tr><th>Time</th><th>User ID</th><th>Action</th><th>Subject</th><th>Details</th></tr>
        <?php foreach ($activities as $a): ?>
            <tr>
                <td><?= e($a['created_at']) ?></td>
                <td><?= (int) ($a['user_id'] ?? 0) ?: '—' ?></td>
                <td><?= e($a['action']) ?></td>
                <td><?= e(($a['subject_type'] ?? '') . ':' . ($a['subject_id'] ?? '')) ?></td>
                <td style="font-size:11px;color:var(--text-1);"><?= e(mb_substr((string) $a['details'], 0, 60)) ?></td>
            </tr>
        <?php endforeach; ?>
    </table>
<?php endif; ?>
