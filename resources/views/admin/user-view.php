<h1>👤 <?= e($target['username']) ?></h1>
<div style="padding:20px;background:rgba(21,30,45,0.85);border:1px solid rgba(108,140,255,0.15);border-radius:12px;max-width:600px;">
    <table style="width:100%;font-size:13px;">
        <tr><td style="padding:8px 0;color:var(--text-1);">ID</td><td><?= (int) $target['id'] ?></td></tr>
        <tr><td style="padding:8px 0;color:var(--text-1);">Username</td><td><?= e($target['username']) ?></td></tr>
        <tr><td style="padding:8px 0;color:var(--text-1);">Email</td><td><?= e($target['email']) ?></td></tr>
        <tr><td style="padding:8px 0;color:var(--text-1);">Display Name</td><td><?= e($target['display_name']) ?></td></tr>
        <tr><td style="padding:8px 0;color:var(--text-1);">Role</td><td><span class="admin-badge admin-badge--<?= e($target['role']) ?>"><?= e($target['role']) ?></span></td></tr>
        <tr><td style="padding:8px 0;color:var(--text-1);">Status</td><td><span class="admin-badge admin-badge--<?= e($target['status']) ?>"><?= e($target['status']) ?></span></td></tr>
        <tr><td style="padding:8px 0;color:var(--text-1);">Bio</td><td><?= e($target['bio']) ?></td></tr>
        <tr><td style="padding:8px 0;color:var(--text-1);">Registered</td><td><?= e($target['created_at']) ?></td></tr>
        <tr><td style="padding:8px 0;color:var(--text-1);">Last Login</td><td><?= e($target['last_login_at'] ?? '—') ?></td></tr>
    </table>
</div>
<a href="/admin/users" class="admin-btn" style="margin-top:16px;display:inline-block;">← Назад</a>
