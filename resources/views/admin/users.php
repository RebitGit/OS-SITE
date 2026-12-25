<h1>👥 Users</h1>
<table class="admin-table">
    <tr>
        <th>ID</th><th>Username</th><th>Email</th><th>Role</th><th>Status</th><th>Registered</th><th>Actions</th>
    </tr>
    <?php foreach ($users as $u): ?>
        <tr>
            <td><?= (int) $u['id'] ?></td>
            <td><?= e($u['username']) ?></td>
            <td><?= e($u['email']) ?></td>
            <td><span class="admin-badge admin-badge--<?= e($u['role']) ?>"><?= e($u['role']) ?></span></td>
            <td><span class="admin-badge admin-badge--<?= e($u['status']) ?>"><?= e($u['status']) ?></span></td>
            <td><?= e(date('d.m.Y', strtotime($u['created_at']))) ?></td>
            <td>
                <a href="/admin/users/<?= (int) $u['id'] ?>" class="admin-btn">Просмотр</a>
                <?php if ($u['status'] === 'active'): ?>
                    <form method="POST" action="/admin/users/<?= (int) $u['id'] ?>/block" style="display:inline;margin:0;">
                        <?= csrf_field() ?>
                        <button type="submit" class="admin-btn admin-btn--danger">Блок</button>
                    </form>
                <?php else: ?>
                    <form method="POST" action="/admin/users/<?= (int) $u['id'] ?>/unblock" style="display:inline;margin:0;">
                        <?= csrf_field() ?>
                        <button type="submit" class="admin-btn">Разблокировать</button>
                    </form>
                <?php endif; ?>
                <form method="POST" action="/admin/users/<?= (int) $u['id'] ?>/role" style="display:inline;margin:0;">
                    <?= csrf_field() ?>
                    <select name="role" style="padding:4px 8px;border-radius:4px;background:rgba(255,255,255,0.05);border:1px solid rgba(108,140,255,0.2);color:var(--text-0);font-size:11px;">
                        <option value="user" <?= $u['role'] === 'user' ? 'selected' : '' ?>>user</option>
                        <option value="admin" <?= $u['role'] === 'admin' ? 'selected' : '' ?>>admin</option>
                    </select>
                    <button type="submit" class="admin-btn">OK</button>
                </form>
            </td>
        </tr>
    <?php endforeach; ?>
</table>
