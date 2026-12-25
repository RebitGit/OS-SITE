<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>403 — NEXUS OS</title>
    <style>
        body { margin:0; min-height:100vh; display:grid; place-items:center; background:#080B12; color:#F1F4FC; font-family:system-ui,sans-serif; }
        .card { padding:48px; background:#151E2D; border:1px solid rgba(255,100,124,.25); border-radius:16px; text-align:center; max-width:480px; }
        .code { font-size:64px; font-weight:800; color:#FF647C; margin-bottom:8px; }
        h1 { font-size:20px; margin:0 0 8px; }
        p { color:#8995AA; font-size:14px; margin:0 0 24px; }
        a { display:inline-block; padding:10px 24px; background:#6C8CFF; color:#F1F4FC; text-decoration:none; border-radius:10px; font-weight:600; }
    </style>
</head>
<body>
    <div class="card">
        <div class="code">403</div>
        <h1>Access Denied</h1>
        <p><?= e($message ?? 'You do not have permission to access this resource.') ?></p>
        <a href="/">Return to NEXUS</a>
    </div>
</body>
</html>
