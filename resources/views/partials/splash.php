<?php if (!empty($_SESSION['show_splash'])): ?>
<?php unset($_SESSION['show_splash']); ?>
<div class="splash" id="splash">
    <div class="splash__logo">
        <svg width="80" height="80" viewBox="0 0 28 28" fill="none">
            <rect x="2" y="2" width="10" height="10" rx="2.5" fill="url(#sp-g1)"/>
            <rect x="16" y="2" width="10" height="10" rx="2.5" fill="url(#sp-g1)" opacity="0.6"/>
            <rect x="2" y="16" width="10" height="10" rx="2.5" fill="url(#sp-g1)" opacity="0.6"/>
            <rect x="16" y="16" width="10" height="10" rx="2.5" fill="url(#sp-g1)"/>
            <defs>
                <linearGradient id="sp-g1" x1="0" y1="0" x2="28" y2="28">
                    <stop stop-color="#6C8CFF"/>
                    <stop offset="1" stop-color="#9B7CFF"/>
                </linearGradient>
            </defs>
        </svg>
    </div>
    <div class="splash__name">NEXUS OS</div>
    <div class="splash__slogan">Your digital universe.</div>
    <div class="splash__bar"><div class="splash__bar-fill"></div></div>
    <div class="splash__hint">Загрузка системы...</div>
</div>
<style>
.splash {
    position: fixed; inset: 0; z-index: 9999;
    background: #080B12;
    display: flex; flex-direction: column;
    align-items: center; justify-content: center; gap: 16px;
    animation: splashFade 2s ease forwards;
}
.splash__logo { animation: splashPulse 1.5s ease-in-out infinite; }
.splash__name {
    font-size: 32px; font-weight: 800; letter-spacing: 0.15em;
    background: linear-gradient(135deg, #6C8CFF, #9B7CFF);
    -webkit-background-clip: text; background-clip: text; color: transparent;
}
.splash__slogan { font-size: 11px; color: #8995AA; letter-spacing: 0.2em; text-transform: uppercase; }
.splash__bar { width: 240px; height: 3px; background: rgba(108,140,255,0.15); border-radius: 2px; overflow: hidden; margin-top: 8px; }
.splash__bar-fill { height: 100%; background: linear-gradient(90deg, #6C8CFF, #9B7CFF); animation: splashBar 1.5s ease-in-out forwards; }
.splash__hint { font-size: 11px; color: #5A6478; margin-top: 4px; }
@keyframes splashFade {
    0% { opacity: 1; }
    85% { opacity: 1; }
    100% { opacity: 0; pointer-events: none; }
}
@keyframes splashPulse {
    0%, 100% { transform: scale(1); }
    50% { transform: scale(1.08); }
}
@keyframes splashBar {
    0% { width: 0%; }
    100% { width: 100%; }
}
</style>
<?php endif; ?>
