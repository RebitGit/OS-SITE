<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>404 — NEXUS OS</title>
    <style>
        body { margin:0; min-height:100vh; display:grid; place-items:center; background:#080B12; color:#F1F4FC; font-family:'Inter',system-ui,sans-serif; }
        .card { padding:48px; background:#151E2D; border:1px solid rgba(108,140,255,.2); border-radius:16px; text-align:center; max-width:480px; }
        .code { font-size:64px; font-weight:800; background:linear-gradient(135deg,#6C8CFF,#9B7CFF); -webkit-background-clip:text; background-clip:text; color:transparent; margin-bottom:8px; }
        h1 { font-size:20px; margin:0 0 8px; }
        p { color:#8995AA; font-size:14px; margin:0 0 24px; }
        a { display:inline-block; padding:10px 24px; background:#6C8CFF; color:#F1F4FC; text-decoration:none; border-radius:10px; font-weight:600; }
        a:hover { background:#5A7BE8; }
    </style>
</head>
<body>
    <div class="card">
        <div class="code">404</div>
        <h1>Page Not Found</h1>
        <p><?= e($message ?? 'The page you are looking for does not exist.') ?></p>
        <a href="/">Return to NEXUS</a>
    </div>
</body>
</html>
