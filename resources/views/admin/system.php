<h1>💻 System</h1>
<div style="padding:20px;background:rgba(21,30,45,0.85);border:1px solid rgba(108,140,255,0.15);border-radius:12px;max-width:600px;">
    <table style="width:100%;font-size:13px;">
        <tr><td style="padding:8px 0;color:var(--text-1);">NEXUS OS Version</td><td><?= e($version) ?></td></tr>
        <tr><td style="padding:8px 0;color:var(--text-1);">Environment</td><td><?= e($env) ?></td></tr>
        <tr><td style="padding:8px 0;color:var(--text-1);">Debug Mode</td><td><?= $debug ? '✅ ON' : '❌ OFF' ?></td></tr>
        <tr><td style="padding:8px 0;color:var(--text-1);">PHP Version</td><td><?= e($php_version) ?></td></tr>
        <tr><td style="padding:8px 0;color:var(--text-1);">SAPI</td><td><?= e($sapi) ?></td></tr>
        <tr><td style="padding:8px 0;color:var(--text-1);">Database</td><td><?= e($db_version) ?></td></tr>
        <tr><td style="padding:8px 0;color:var(--text-1);">Users</td><td><?= (int) $stats['users'] ?></td></tr>
        <tr><td style="padding:8px 0;color:var(--text-1);">Files</td><td><?= (int) $stats['files'] ?></td></tr>
        <tr><td style="padding:8px 0;color:var(--text-1);">Total Storage</td><td><?= number_format($stats['total_size'] / 1024, 1) ?> КБ</td></tr>
    </table>
</div>
