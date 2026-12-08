# HUD variant mockups for Kart (04.11). Renders HTML -> PNG via Playwright.
import os, sys
from playwright.sync_api import sync_playwright

D = os.path.dirname(os.path.abspath(__file__))
F = D + "/fonts/"
OUT = D + "/out/"
os.makedirs(OUT, exist_ok=True)

INK = "#140f22"
PLAYERS = [  # rank order: name, kills, bg, shirt
    ("Blaze", 9, "#ff6b3d", "#c22f2f"),
    ("Nova", 7, "#4cc3ff", "#2856c9"),
    ("YOU", 6, "#7ee06b", "#1f9a4a"),
    ("Comet", 4, "#ff7ad9", "#9b2fb8"),
    ("Tyre", 3, "#ffd23f", "#d8731c"),
    ("Sparky", 2, "#9c8cff", "#4b3bc2"),
    ("Drift", 1, "#5fe0c8", "#13897a"),
    ("Fizz", 0, "#c7cfe0", "#5b6478"),
]
RANK = ["#ffd23f", "#dfe8f5", "#ff9a4a", "#ffffff", "#ffffff", "#ffffff", "#ffffff", "#ffffff"]
EPIC = "#b45cff"


def avatar(i, size, shape="circle"):
    name, k, bg, shirt = PLAYERS[i]
    hair = ["#3a2412", "#f2c14e", "#1a1426", "#c0392b", "#6b3d1e", "#1a1426", "#e8e8e8", "#3a2412"][i]
    clip = '<circle cx="50" cy="50" r="50"/>' if shape == "circle" else '<rect width="100" height="100" rx="18"/>'
    return f'''<svg width="{size}" height="{size}" viewBox="0 0 100 100"><defs><clipPath id="c{i}{size}{shape}">{clip}</clipPath></defs>
<g clip-path="url(#c{i}{size}{shape})"><rect width="100" height="100" fill="{bg}"/>
<rect x="0" y="60" width="100" height="40" fill="#000" opacity=".12"/>
<rect x="18" y="76" width="64" height="40" rx="12" fill="{shirt}" stroke="{INK}" stroke-width="4"/>
<rect x="27" y="24" width="46" height="48" rx="13" fill="#ffd23f" stroke="{INK}" stroke-width="4"/>
<path d="M25 34 Q27 16 50 16 Q73 16 75 34 L75 30 Q66 26 50 27 Q34 26 25 32Z" fill="{hair}" stroke="{INK}" stroke-width="3"/>
<circle cx="41" cy="46" r="4.2" fill="{INK}"/><circle cx="59" cy="46" r="4.2" fill="{INK}"/>
<path d="M39 57 Q50 66 61 57" stroke="{INK}" stroke-width="4" fill="none" stroke-linecap="round"/></g></svg>'''


def hammer(size, glow=True):
    return f'''<svg width="{size}" height="{size}" viewBox="0 0 100 100">
<g transform="rotate(-32 50 55)"><rect x="44" y="44" width="12" height="50" rx="5" fill="#9a6431" stroke="{INK}" stroke-width="4"/>
<rect x="44" y="80" width="12" height="10" fill="#5b3a1c"/>
<rect x="16" y="18" width="68" height="34" rx="9" fill="#c9d3ec" stroke="{INK}" stroke-width="5"/>
<rect x="21" y="22" width="58" height="9" rx="4" fill="#fff" opacity=".8"/>
<rect x="16" y="40" width="68" height="12" rx="6" fill="#7c86a8"/>
<rect x="16" y="18" width="68" height="34" rx="9" fill="none" stroke="{INK}" stroke-width="5"/></g>
<path d="M76 2 L62 28 H73 L64 50 L88 20 H77 L86 2Z" fill="#ffe14a" stroke="{INK}" stroke-width="3.5" stroke-linejoin="round"/></svg>'''


def rocket(size, col="#ff5a5a"):
    return f'''<svg width="{size}" height="{size}" viewBox="0 0 100 100"><g transform="rotate(45 50 50)">
<path d="M50 6 Q66 22 64 60 H36 Q34 22 50 6Z" fill="#f1f3fa" stroke="{INK}" stroke-width="5"/>
<path d="M36 50 L24 70 L36 66Z M64 50 L76 70 L64 66Z" fill="{col}" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>
<circle cx="50" cy="34" r="7" fill="{col}" stroke="{INK}" stroke-width="3"/>
<path d="M40 62 L50 92 L60 62Z" fill="#ffb12e" stroke="{INK}" stroke-width="3"/></g></svg>'''


def bolt(size, col="#5ec8ff"):
    return f'''<svg width="{size}" height="{size}" viewBox="0 0 100 100"><path d="M58 4 L22 56 H46 L36 96 L78 40 H54 L66 4Z" fill="{col}" stroke="{INK}" stroke-width="6" stroke-linejoin="round"/></svg>'''


def saw(size, col="#ffd23f"):
    pts = []
    import math
    for j in range(16):
        r = 46 if j % 2 == 0 else 34
        a = j * math.pi / 8
        pts.append(f"{50+r*math.cos(a):.1f},{50+r*math.sin(a):.1f}")
    return f'''<svg width="{size}" height="{size}" viewBox="0 0 100 100"><polygon points="{' '.join(pts)}" fill="{col}" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/><circle cx="50" cy="50" r="12" fill="#fff" stroke="{INK}" stroke-width="5"/></svg>'''


def coin(size):
    return f'''<svg width="{size}" height="{size}" viewBox="0 0 100 100"><circle cx="50" cy="54" r="44" fill="#c46a0c" stroke="{INK}" stroke-width="6"/>
<circle cx="50" cy="48" r="44" fill="#ffc21f" stroke="{INK}" stroke-width="6"/><circle cx="50" cy="48" r="31" fill="#ffd95a" stroke="#d9890f" stroke-width="5"/>
<path d="M50 28 L56 42 L71 43 L59 52 L63 67 L50 58 L37 67 L41 52 L29 43 L44 42Z" fill="#fff3b8" stroke="#d9890f" stroke-width="3" stroke-linejoin="round"/>
<path d="M20 34 Q30 14 52 10" stroke="#fff" stroke-width="6" fill="none" stroke-linecap="round" opacity=".8"/></svg>'''


def crown(size, col="#ffd23f"):
    return f'''<svg width="{size}" height="{size*0.8:.0f}" viewBox="0 0 100 80"><path d="M8 26 L30 46 L50 8 L70 46 L92 26 L82 72 H18Z" fill="{col}" stroke="{INK}" stroke-width="7" stroke-linejoin="round"/>
<circle cx="50" cy="54" r="7" fill="#ff4d6d" stroke="{INK}" stroke-width="4"/><path d="M22 62 H78" stroke="#fff6c9" stroke-width="5" stroke-linecap="round" opacity=".8"/></svg>'''


def skull(size, col="#fff"):
    return f'''<svg width="{size}" height="{size}" viewBox="0 0 100 100"><path d="M50 8 C24 8 12 28 14 48 C15 60 22 64 26 68 V84 H74 V68 C78 64 85 60 86 48 C88 28 76 8 50 8Z" fill="{col}" stroke="{INK}" stroke-width="7"/>
<circle cx="35" cy="46" r="10" fill="{INK}"/><circle cx="65" cy="46" r="10" fill="{INK}"/><path d="M44 66 L50 56 L56 66Z" fill="{INK}"/></svg>'''


def car(size, col="#fff"):
    return f'''<svg width="{size}" height="{size*0.6:.0f}" viewBox="0 0 100 60"><path d="M10 38 L18 20 Q22 14 30 14 H64 Q72 14 78 22 L88 34 Q94 36 94 42 V46 H6 V42 Q6 38 10 38Z" fill="{col}" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/>
<circle cx="28" cy="46" r="10" fill="{INK}"/><circle cx="74" cy="46" r="10" fill="{INK}"/><circle cx="28" cy="46" r="4" fill="#bbb"/><circle cx="74" cy="46" r="4" fill="#bbb"/></svg>'''


def stroke(px, col=INK):
    s = []
    import math
    n = 16
    for j in range(n):
        a = 2 * math.pi * j / n
        s.append(f"{px*math.cos(a):.1f}px {px*math.sin(a):.1f}px 0 {col}")
    return ",".join(s)


FONTS = f'''
@font-face{{font-family:Fred;src:url(file://{F}Fredoka.ttf);font-weight:300 700}}
@font-face{{font-family:Luck;src:url(file://{F}Luckiest.ttf)}}
@font-face{{font-family:Mont;src:url(file://{F}Montserrat.ttf);font-weight:100 900}}
*{{box-sizing:border-box;margin:0;padding:0}}
body{{width:var(--w);height:var(--h);overflow:hidden;position:relative;background:#000}}
.bg{{position:absolute;inset:0;background:url(file://{D}/BGFILE) center/cover}}
.dim{{position:absolute;inset:0;background:rgba(10,8,24,.22)}}
.abs{{position:absolute}}
.row{{display:flex;align-items:center}}
.tag{{position:absolute;font:600 15px Mont;color:#fff;background:rgba(0,0,0,.55);padding:4px 8px;border-radius:6px;letter-spacing:.5px}}
'''


def page(w, h, bgfile, css, body):
    return f'''<!doctype html><html><head><meta charset="utf-8"><style>:root{{--w:{w}px;--h:{h}px}}{FONTS.replace("BGFILE", bgfile)}{css}</style></head>
<body><div class="bg"></div><div class="dim"></div>{body}</body></html>'''


FEED = [  # killer, icon fn, victim, mine, streak
    ("YOU", "hammer", "Comet", True, "2 KILLS!"),
    ("Blaze", "rocket", "Tyre", False, "5 STREAK"),
    ("Nova", "bolt", "Drift", False, None),
    ("Sparky", "saw", "Fizz", False, None),
]
ICON = {"hammer": (hammer, EPIC), "rocket": (rocket, "#9aa6bd"), "bolt": (bolt, "#3d9bff"), "saw": (saw, "#3d9bff")}


def icon(n, s):
    fn, _ = ICON[n]
    return fn(s)


# ---------------- Variant A: close to Kart Arena, bright & flat, polished ----------------
def var_a():
    css = f'''
.f{{font-family:Fred;font-weight:700;color:#fff}}
.timer{{left:50%;top:22px;transform:translateX(-50%);width:236px;height:86px;background:#241d44;border:5px solid {INK};border-radius:18px;
 box-shadow:0 6px 0 {INK},inset 0 4px 0 rgba(255,255,255,.12);display:flex;align-items:center;justify-content:center;font-size:66px;letter-spacing:1px}}
.timer .bar{{position:absolute;left:14px;right:14px;bottom:9px;height:7px;border-radius:4px;background:rgba(255,255,255,.15)}}
.timer .bar i{{position:absolute;left:0;top:0;bottom:0;width:56%;border-radius:4px;background:#59e36a}}
.board{{left:50%;top:128px;transform:translateX(-50%);display:flex;gap:18px}}
.pl{{position:relative;width:100px;height:118px}}
.pl .av{{position:absolute;left:0;top:18px;width:100px;height:100px;border-radius:50%;border:5px solid {INK};overflow:hidden;background:{INK}}}
.pl .av svg{{display:block}}
.pl .rk{{position:absolute;left:0;right:0;top:-14px;text-align:center;font-size:34px}}
.pl .k{{position:absolute;right:-8px;bottom:-10px;font-size:42px}}
.pl.me .av{{border-color:#3fd6ff;box-shadow:0 0 0 4px {INK},0 0 18px #3fd6ff}}
.pl.king .av{{border-color:#ffd23f;box-shadow:0 0 0 4px {INK},0 0 22px #ffd23f}}
.pl .cr{{position:absolute;left:-16px;top:-4px;transform:rotate(-24deg)}}
.pl .you{{position:absolute;left:50%;transform:translateX(-50%);bottom:-34px;font-size:20px;background:#3fd6ff;color:{INK};border:3px solid {INK};border-radius:10px;padding:0 10px;text-shadow:none}}
.king{{}}
.kingbar{{left:50%;top:292px;transform:translateX(-50%);height:52px;padding:0 22px 0 12px;border-radius:26px;background:linear-gradient(#ffe36b,#ffb81f);
 border:5px solid {INK};box-shadow:0 5px 0 {INK};display:flex;align-items:center;gap:10px;font-size:30px;color:{INK}}}
.kingbar b{{color:#c2261e}}
.feed{{right:28px;top:26px;display:flex;flex-direction:column;align-items:flex-end;gap:10px}}
.fr{{height:52px;display:flex;align-items:center;gap:10px;padding:0 16px;border-radius:14px;background:rgba(20,15,34,.72);border:4px solid {INK};font-size:28px}}
.fr .ic{{width:44px;height:44px;border-radius:50%;display:flex;align-items:center;justify-content:center;border:3px solid {INK}}}
.fr.me{{border-color:#ffd23f;box-shadow:0 0 0 3px {INK}}}
.fr .st{{font-size:22px;color:#ffd23f}}
.coins{{left:34px;bottom:34px;display:flex;align-items:center;gap:10px;font-size:84px;color:#ffd23f}}
.coins .plus{{position:absolute;left:96px;top:-48px;font-size:44px;color:#ffe56b}}
.coins .lbl{{position:absolute;left:100px;bottom:-14px;font-size:20px;color:#fff;opacity:.9;letter-spacing:1px}}
.hp{{left:50%;bottom:34px;transform:translateX(-50%);width:600px;height:50px;border-radius:14px;background:#241d44;border:5px solid {INK};box-shadow:0 5px 0 {INK};overflow:hidden}}
.hp i{{position:absolute;left:4px;top:4px;bottom:4px;width:calc(100% - 8px);border-radius:9px;background:linear-gradient(#8bf27a,#2fbf3f)}}
.hp i:after{{content:"";position:absolute;left:8px;right:8px;top:4px;height:8px;border-radius:4px;background:rgba(255,255,255,.45)}}
.hp span{{position:absolute;inset:0;display:flex;align-items:center;justify-content:center;font-size:30px}}
.hpcar{{left:calc(50% - 360px);bottom:44px}}
.card{{right:40px;bottom:40px;width:232px;height:232px}}
.card .ring{{position:absolute;inset:0;border-radius:50%;background:conic-gradient({EPIC},#e3b3ff,{EPIC},#7b2fe0,{EPIC});border:6px solid {INK};box-shadow:0 0 34px {EPIC},0 7px 0 {INK}}}
.card .in{{position:absolute;inset:18px;border-radius:50%;background:radial-gradient(circle at 50% 35%,#5a3a92,#231a46 70%);border:5px solid {INK};display:flex;align-items:center;justify-content:center}}
.card .nm{{position:absolute;left:50%;top:-58px;transform:translateX(-50%);white-space:nowrap;height:48px;padding:0 18px;border-radius:24px;background:{EPIC};border:5px solid {INK};font-size:28px;display:flex;align-items:center;box-shadow:0 4px 0 {INK}}}
.card .rr{{position:absolute;left:50%;top:-88px;transform:translateX(-50%);font-size:20px;color:#e9ccff;letter-spacing:2px}}
.card .key{{position:absolute;left:-14px;bottom:-6px;height:40px;padding:0 10px;border-radius:10px;background:#fff;border:4px solid {INK};color:{INK};font-size:22px;display:flex;align-items:center}}
.ko{{left:calc(50% - 90px);top:392px;transform:translateX(-50%);display:flex;flex-direction:column;align-items:center}}
.ko .t1{{font-size:42px}}
.ko .t2{{display:flex;align-items:center;gap:6px;font-size:76px;color:#ffd23f;margin-top:-6px}}
.lock{{left:1166px;top:440px;width:250px;height:180px}}
.lock i{{position:absolute;width:46px;height:46px;border:8px solid #ff3b4f;filter:drop-shadow(0 0 0 {INK}) drop-shadow(0 3px 0 {INK})}}
.lock .a{{left:0;top:0;border-right:0;border-bottom:0;border-radius:12px 0 0 0}}.lock .b{{right:0;top:0;border-left:0;border-bottom:0;border-radius:0 12px 0 0}}
.lock .c{{left:0;bottom:0;border-right:0;border-top:0;border-radius:0 0 0 12px}}.lock .d{{right:0;bottom:0;border-left:0;border-top:0;border-radius:0 0 12px 0}}
.lock .nt{{position:absolute;left:50%;top:-74px;transform:translateX(-50%);display:flex;align-items:center;gap:6px;font-size:28px;white-space:nowrap}}
'''
    s3 = f"text-shadow:{stroke(3.5)}"
    s4 = f"text-shadow:{stroke(4.5)},0 5px 0 {INK}"
    pl = ""
    for i, (n, k, bg, sh) in enumerate(PLAYERS):
        cls = "pl" + (" me" if n == "YOU" else "") + (" king" if i == 0 else "")
        extra = f'<div class="cr">{crown(52)}</div>' if i == 0 else ""
        you = f'<div class="you f">YOU</div>' if n == "YOU" else ""
        pl += f'<div class="{cls} f"><div class="av">{avatar(i,90)}</div><div class="rk" style="color:{RANK[i]};{s3}">#{i+1}</div><div class="k" style="{s4}">{k}</div>{extra}{you}</div>'
    feed = ""
    for (a, ic, v, me, st) in FEED:
        col = ICON[ic][1]
        stt = f'<span class="st" style="{s3}">{st}</span>' if st else ""
        ac = "#ffd23f" if a == "YOU" else "#fff"
        feed += f'<div class="fr f {"me" if me else ""}">{stt}<span style="color:{ac};{s3}">{a}</span><span class="ic" style="background:{col}">{icon(ic,34)}</span><span style="{s3}">{v}</span></div>'
    body = f'''
<div class="abs timer f" style="{s4}">2:47<div class="bar"><i></i></div></div>
<div class="abs board">{pl}</div>
<div class="abs kingbar f">{crown(40)}<span>KING</span><b>Blaze</b><span style="font-size:24px">· 5 STREAK</span></div>
<div class="abs feed">{feed}</div>
<div class="abs lock f"><i class="a"></i><i class="b"></i><i class="c"></i><i class="d"></i><div class="nt" style="{s3}">{crown(34)}Blaze</div></div>
<div class="abs ko f"><div class="t1" style="{s4}">KNOCKED OUT <span style="color:#ff6b6b">Comet</span>!</div><div class="t2" style="{s4}">{coin(70)}+25</div></div>
<div class="abs coins f" style="{s4}">{coin(80)}75<div class="plus f" style="{s4}">+25</div></div>
<div class="abs hpcar">{car(60,"#7ee06b")}</div>
<div class="abs hp f"><i></i><span style="{s3}">100 / 100</span></div>
<div class="abs card f"><div class="rr" style="{s3}">EPIC</div><div class="nm" style="{s3}">SKY HAMMER</div><div class="ring"></div><div class="in">{hammer(150)}</div><div class="key">LMB</div></div>
'''
    return page(1920, 1080, "bg.jpg", css, body)


# ---------------- Variant B: arcade shooter, thick outlines, slanted plates ----------------
def b_parts(m=False):
    # m = mobile 1280x720 layout
    k = 0.62 if m else 1.0
    def p(v):
        return f"{v*k:.0f}px"
    css = f'''
.l{{font-family:Luck;color:#fff;letter-spacing:1px}}
.mo{{font-family:Mont;font-weight:900;color:#fff}}
.sk{{transform:skewX(-12deg)}}
.us{{transform:skewX(12deg)}}
.plate{{background:{INK};border:{p(6)} solid {INK};box-shadow:0 {p(7)} 0 rgba(0,0,0,.55)}}
.timer{{left:50%;top:{p(18)};transform:translateX(-50%) skewX(-12deg);width:{p(250)};height:{p(92)};background:linear-gradient(#ffe74d,#ffbf00);border:{p(6)} solid {INK};box-shadow:0 {p(8)} 0 {INK};display:flex;align-items:center;justify-content:center}}
.timer span{{transform:skewX(12deg);font-size:{p(70)};color:{INK};padding-top:{p(10)}}}
.mode{{left:50%;top:{p(124)};transform:translateX(-50%) skewX(-12deg);background:{INK};padding:{p(4)} {p(18)};}}
.mode span{{display:block;transform:skewX(12deg);font-size:{p(20)};color:#ffe74d;letter-spacing:3px;padding-top:{p(3)}}}
.side{{top:{p(40)};display:flex;gap:{p(10)}}}
.sideL{{right:calc(50% + {p(150)})}}
.sideR{{left:calc(50% + {p(150)})}}
.t{{position:relative;width:{p(96)};height:{p(104)};transform:skewX(-12deg);background:#2b2350;border:{p(5)} solid {INK};box-shadow:0 {p(6)} 0 {INK};overflow:visible}}
.t .av{{position:absolute;left:{p(6)};top:{p(6)};width:{p(74)};height:{p(74)};transform:skewX(12deg);border-radius:{p(14)};overflow:hidden;border:{p(4)} solid {INK}}}
.t .av svg{{width:100%;height:100%;display:block}}
.t .rk{{position:absolute;left:{p(-10)};top:{p(-16)};transform:skewX(12deg);font-size:{p(28)}}}
.t .k{{position:absolute;right:{p(-6)};bottom:{p(-12)};transform:skewX(12deg);font-size:{p(46)}}}
.t.me{{background:#1aa9e0}}
.t.kg{{background:linear-gradient(#ffe74d,#ff9f00)}}
.t .cr{{position:absolute;left:{p(34)};top:{p(-38)};transform:skewX(12deg) rotate(12deg)}}
.kingb{{left:50%;top:{p(176)};transform:translateX(-50%) skewX(-12deg);display:flex;align-items:stretch;border:{p(6)} solid {INK};box-shadow:0 {p(7)} 0 {INK}}}
.kingb .a{{background:linear-gradient(#ffe74d,#ffb000);padding:0 {p(16)};display:flex;align-items:center;gap:{p(8)}}}
.kingb .b{{background:#e8213d;padding:0 {p(18)};display:flex;align-items:center;gap:{p(10)}}}
.kingb .a>*,.kingb .b>*{{transform:skewX(12deg)}}
.kingb .a span{{font-size:{p(34)};color:{INK};padding-top:{p(6)}}}
.kingb .b span{{font-size:{p(32)};padding-top:{p(6)}}}
.feed{{right:{p(30)};top:{p(140) if not m else p(150)};display:flex;flex-direction:column;align-items:flex-end;gap:{p(10)}}}
.fr{{display:flex;align-items:stretch;transform:skewX(-12deg);height:{p(50)};border:{p(5)} solid {INK};box-shadow:0 {p(5)} 0 rgba(0,0,0,.5)}}
.fr .st{{background:#ffe74d;color:{INK};padding:0 {p(12)};display:flex;align-items:center;font-size:{p(24)}}}
.fr .bd{{background:rgba(20,15,34,.86);padding:0 {p(14)};display:flex;align-items:center;gap:{p(10)};font-size:{p(26)}}}
.fr .st>*,.fr .bd>*{{transform:skewX(12deg)}}
.fr.me .bd{{background:#1aa9e0}}
.fr .ic{{width:{p(44)};height:{p(44)};display:flex;align-items:center;justify-content:center;border-radius:{p(8)};border:{p(3)} solid {INK}}}
.coins{{left:{p(34)};bottom:{p(120) if not m else p(330)};transform:skewX(-12deg);height:{p(88)};padding:0 {p(26)} 0 {p(14)};display:flex;align-items:center;gap:{p(10)};background:{INK};border:{p(6)} solid {INK};box-shadow:0 {p(7)} 0 rgba(0,0,0,.55)}}
.coins>*{{transform:skewX(12deg)}}
.coins b{{font-weight:normal;font-size:{p(68)};color:#ffe74d;padding-top:{p(10)}}}
.coins .pl{{position:absolute;right:{p(-80)};top:{p(-30)};font-size:{p(46)};color:#ffe74d;transform:skewX(12deg) rotate(-8deg)}}
.hp{{left:{p(34)};bottom:{p(34)};transform:skewX(-12deg);display:flex;align-items:center;gap:{p(6)};padding:{p(8)} {p(12)};background:{INK};border:{p(5)} solid {INK};box-shadow:0 {p(6)} 0 rgba(0,0,0,.55)}}
.hp .seg{{width:{p(40)};height:{p(34)};background:linear-gradient(#9cff6b,#25c23c);border-radius:{p(3)}}}
.hp .seg.e{{background:#3a3260}}
.hp .num{{transform:skewX(12deg);font-size:{p(36)};margin-left:{p(10)};padding-top:{p(6)}}}
.hp .ic{{transform:skewX(12deg);margin-right:{p(6)}}}
.card{{right:{p(44)};bottom:{p(40)};width:{p(214)};height:{p(290)};transform:rotate(5deg)}}
.card .fr2{{position:absolute;inset:0;border-radius:{p(22)};background:linear-gradient(160deg,#e6b8ff,{EPIC} 40%,#6a1fd6);border:{p(7)} solid {INK};box-shadow:0 {p(10)} 0 {INK},0 0 {p(40)} {EPIC}}}
.card .art{{position:absolute;left:{p(16)};right:{p(16)};top:{p(16)};height:{p(178)};border-radius:{p(14)};background:radial-gradient(circle at 50% 40%,#7b4fd0,#2a1d55 75%);border:{p(5)} solid {INK};display:flex;align-items:center;justify-content:center;overflow:hidden}}
.card .art:before{{content:"";position:absolute;inset:0;background:repeating-conic-gradient(from 0deg,rgba(255,255,255,.08) 0 10deg,transparent 10deg 20deg)}}
.card .gem{{position:absolute;left:50%;top:{p(-22)};transform:translateX(-50%) rotate(45deg);width:{p(38)};height:{p(38)};background:#d79bff;border:{p(5)} solid {INK}}}
.card .nm{{position:absolute;left:{p(-14)};right:{p(-14)};bottom:{p(34)};height:{p(56)};transform:skewX(-12deg);background:{INK};display:flex;align-items:center;justify-content:center}}
.card .nm span{{transform:skewX(12deg);font-size:{p(30)};padding-top:{p(6)}}}
.card .rr{{position:absolute;left:0;right:0;bottom:{p(8)};text-align:center;font-size:{p(20)};color:#fff;letter-spacing:3px}}
.card .key{{position:absolute;left:{p(-40)};top:{p(70)};transform:rotate(-5deg);background:#fff;border:{p(5)} solid {INK};border-radius:{p(10)};padding:{p(4)} {p(10)} 0;font-size:{p(24)};color:{INK};box-shadow:0 {p(4)} 0 {INK}}}
.ko{{left:50%;top:{p(370)};transform:translateX(-50%);display:flex;flex-direction:column;align-items:center}}
.ko .stamp{{transform:skewX(-12deg) rotate(-6deg);background:#e8213d;border:{p(7)} solid {INK};box-shadow:0 {p(9)} 0 {INK};padding:{p(4)} {p(34)} 0}}
.ko .stamp span{{display:block;transform:skewX(12deg);font-size:{p(96)}}}
.ko .sub{{margin-top:{p(16)};display:flex;align-items:center;gap:{p(14)};font-size:{p(38)}}}
.ko .chip{{display:flex;align-items:center;gap:{p(6)};transform:skewX(-12deg);background:#ffe74d;border:{p(5)} solid {INK};padding:0 {p(14)};box-shadow:0 {p(5)} 0 {INK};color:{INK};font-size:{p(40)}}}
.ko .chip>*{{transform:skewX(12deg)}}
.lock{{left:{p(1176)};top:{p(430)};width:{p(230)};height:{p(190)}}}
.lock>svg{{position:absolute;inset:0}}
.lock .nt{{position:absolute;left:50%;top:{p(-66)};transform:translateX(-50%) skewX(-12deg);background:#e8213d;border:{p(5)} solid {INK};padding:{p(4)} {p(16)} {p(2)} {p(10)};white-space:nowrap;display:flex;gap:{p(10)};align-items:center}}
.lock .nt svg{{flex:none}}
.lock .nt>*{{transform:skewX(12deg)}}
.lock .nt span{{font-size:{p(28)}}}
.stick{{left:{p(150)};bottom:{p(150)};width:{p(230)};height:{p(230)};border-radius:50%;border:{p(6)} dashed rgba(255,255,255,.35);display:flex;align-items:center;justify-content:center}}
.stick i{{width:{p(100)};height:{p(100)};border-radius:50%;background:rgba(255,255,255,.25);border:{p(5)} solid rgba(20,15,34,.6)}}
.stick b{{position:absolute;bottom:{p(-46)};font-size:{p(26)};color:rgba(255,255,255,.7);font-weight:normal;white-space:nowrap}}
.rbx{{left:{p(16)};top:{p(14)};display:flex;gap:{p(10)}}}
.rbx i{{width:{p(66)};height:{p(66)};border-radius:{p(18)};background:rgba(0,0,0,.45)}}
'''
    s = lambda px: f"text-shadow:{stroke(px*k)},0 {px*1.4*k:.0f}px 0 {INK}"
    def tile(i):
        n, kk, bg, sh = PLAYERS[i]
        cls = "t" + (" me" if n == "YOU" else "") + (" kg" if i == 0 else "")
        cr = f'<div class="cr">{crown(int(54*k))}</div>' if i == 0 else ""
        return f'<div class="{cls} l"><div class="av">{avatar(i,100,"sq")}</div><div class="rk" style="color:{RANK[i]};{s(3)}">#{i+1}</div><div class="k" style="{s(4)}">{kk}</div>{cr}</div>'
    left = "".join(tile(i) for i in range(4))
    right = "".join(tile(i) for i in range(4, 8))
    feed = ""
    rows = FEED[:3] if m else FEED
    for (a, ic, v, me, st) in rows:
        col = ICON[ic][1]
        stt = f'<div class="st l"><span>{st}</span></div>' if st else ""
        feed += f'<div class="fr {"me" if me else ""}">{stt}<div class="bd l"><span style="{s(2.5)}">{a}</span><span class="ic" style="background:{col}">{icon(ic,int(34*k))}</span><span style="{s(2.5)}">{v}</span></div></div>'
    segs = "".join('<i class="seg"></i>' for _ in range(5))
    lock = f'''<svg viewBox="0 0 230 190" width="{230*k:.0f}" height="{190*k:.0f}"><g fill="none" stroke-linejoin="round">
<path d="M115 6 L224 95 L115 184 L6 95Z" stroke="{INK}" stroke-width="16" stroke-dasharray="70 38"/>
<path d="M115 6 L224 95 L115 184 L6 95Z" stroke="#ffe74d" stroke-width="8" stroke-dasharray="70 38"/></g>
<circle cx="115" cy="95" r="9" fill="#e8213d" stroke="{INK}" stroke-width="5"/></svg>'''
    body = f'''
{'<div class="abs rbx"><i></i><i></i><i></i></div>' if m else ''}
<div class="abs side sideL">{left}</div>
<div class="abs timer l"><span>2:47</span></div>
<div class="abs side sideR">{right}</div>
<div class="abs mode l"><span>FREE FOR ALL</span></div>
<div class="abs kingb l"><div class="a">{crown(int(42*k))}<span>KING</span></div><div class="b"><span style="{s(3)}">BLAZE</span><span style="{s(3)};color:#ffe74d">x5</span></div></div>
<div class="abs feed">{feed}</div>
<div class="abs lock l">{lock}<div class="nt">{crown(int(30*k))}<span style="{s(2.5)}">BLAZE</span></div></div>
<div class="abs ko l"><div class="stamp"><span style="{s(5)}">KO!</span></div><div class="sub"><span style="{s(4)}">COMET</span><div class="chip">{coin(int(44*k))}<span style="padding-top:{p(6)}">+25</span></div></div></div>
{'<div class="abs stick l"><i></i><b style="'+s(2)+'">DRAG TO STEER</b></div>' if m else ''}
<div class="abs coins l">{coin(int(70*k))}<b style="text-shadow:0 {p(4)} 0 #000">75</b><div class="pl" style="{s(4)}">+25</div></div>
<div class="abs hp l"><span class="ic">{car(int(56*k),"#9cff6b")}</span>{segs}<span class="num" style="{s(3)}">100</span></div>
<div class="abs card l"><div class="fr2"></div><div class="art">{hammer(int(150*k))}</div><div class="gem"></div><div class="nm"><span style="{s(3)}">SKY HAMMER</span></div><div class="rr" style="{s(2.5)}">EPIC</div>{'' if m else '<div class="key">LMB</div>'}</div>
'''
    return css, body


def var_b():
    css, body = b_parts(False)
    return page(1920, 1080, "bg.jpg", css, body)


def var_mobile():
    css, body = b_parts(True)
    # mobile: card must be thumb-sized and away from the edge; feed drops below the side rows
    css += '''
.card{right:40px;bottom:30px}
.ko{top:176px;left:40%}
.hp{left:50%;bottom:20px;transform:translateX(-50%) skewX(-12deg)}
.coins{left:20px;bottom:auto;top:96px}
.coins .pl{display:none}
.feed{top:auto;bottom:250px;right:24px}
.stick{left:90px;bottom:110px}
'''
    return page(1280, 720, "bg_m.jpg", css, body)


# ---------------- Variant C: minimal glass, the card is the hero ----------------
def var_c():
    css = f'''
.m{{font-family:Mont;color:#fff}}
.glass{{background:rgba(14,14,30,.58);border:1.5px solid rgba(255,255,255,.18);border-radius:16px;backdrop-filter:blur(8px)}}
.timer{{left:50%;top:24px;transform:translateX(-50%);width:200px;height:78px;display:flex;flex-direction:column;align-items:center;justify-content:center}}
.timer b{{font-weight:900;font-size:46px;letter-spacing:1px;line-height:1}}
.timer .bar{{width:150px;height:5px;margin-top:8px;border-radius:3px;background:rgba(255,255,255,.18);position:relative}}
.timer .bar i{{position:absolute;left:0;top:0;bottom:0;width:56%;border-radius:3px;background:#fff}}
.kingc{{left:50%;top:116px;transform:translateX(-50%);height:44px;padding:0 18px 0 12px;display:flex;align-items:center;gap:10px;font-weight:800;font-size:20px;border-color:rgba(255,210,63,.7)}}
.kingc em{{font-style:normal;color:#ffd23f;letter-spacing:2px}}
.list{{left:28px;top:28px;width:330px;padding:10px}}
.li{{height:46px;display:flex;align-items:center;gap:12px;padding:0 10px;border-radius:10px;font-weight:700;font-size:21px}}
.li .r{{width:28px;font-weight:900;text-align:right;opacity:.9}}
.li .av{{width:36px;height:36px;border-radius:50%;overflow:hidden;flex:none}}
.li .n{{flex:1}}
.li .k{{font-weight:900;font-size:24px}}
.li.me{{background:rgba(63,214,255,.22);box-shadow:inset 0 0 0 2px #3fd6ff}}
.li.kg .n{{color:#ffd23f}}
.feed{{right:28px;top:28px;display:flex;flex-direction:column;align-items:flex-end;gap:8px}}
.fr{{height:42px;padding:0 14px;display:flex;align-items:center;gap:10px;font-weight:700;font-size:20px}}
.fr.me{{border-color:#ffd23f}}
.fr .ic{{width:30px;height:30px;display:flex;align-items:center;justify-content:center}}
.coins{{left:28px;bottom:30px;height:64px;padding:0 20px 0 12px;display:flex;align-items:center;gap:10px;font-weight:900;font-size:40px}}
.coins small{{font-size:16px;font-weight:700;opacity:.7;letter-spacing:2px;margin-left:4px}}
.coins .pl{{position:absolute;left:120px;top:-40px;font-weight:900;font-size:30px;color:#ffd23f}}
.hp{{left:50%;bottom:36px;transform:translateX(-50%);display:flex;align-items:center;gap:14px}}
.hp .tr{{width:420px;height:12px;border-radius:6px;background:rgba(255,255,255,.22);position:relative;overflow:hidden}}
.hp .tr i{{position:absolute;inset:0;background:linear-gradient(90deg,#3fe07a,#a7ff6b)}}
.hp b{{font-weight:900;font-size:24px}}
.card{{right:34px;bottom:30px;width:276px;height:372px;border-radius:22px;overflow:hidden;
 background:linear-gradient(180deg,rgba(180,92,255,.95),rgba(84,30,170,.95));box-shadow:0 0 0 3px rgba(255,255,255,.85),0 0 0 7px {EPIC},0 0 50px rgba(180,92,255,.8),0 18px 40px rgba(0,0,0,.45)}}
.card .art{{position:absolute;left:14px;right:14px;top:14px;height:226px;border-radius:14px;background:radial-gradient(circle at 50% 42%,#a26bff,#2b1660 78%);display:flex;align-items:center;justify-content:center}}
.card .art:after{{content:"";position:absolute;left:-40%;top:-60%;width:60%;height:220%;transform:rotate(25deg);background:linear-gradient(90deg,transparent,rgba(255,255,255,.22),transparent)}}
.card .nm{{position:absolute;left:0;right:0;top:252px;text-align:center;font-weight:900;font-size:30px;letter-spacing:.5px}}
.card .rr{{position:absolute;left:0;right:0;top:292px;text-align:center;font-weight:800;font-size:16px;letter-spacing:5px;color:#ead2ff}}
.card .ready{{position:absolute;left:14px;right:14px;bottom:14px;height:34px;border-radius:10px;background:rgba(255,255,255,.95);color:#3c1680;display:flex;align-items:center;justify-content:center;gap:8px;font-weight:900;font-size:18px;letter-spacing:2px}}
.card .ready span{{background:#3c1680;color:#fff;border-radius:6px;padding:1px 8px;font-size:15px}}
.ko{{left:50%;top:600px;transform:translateX(-50%);display:flex;align-items:center;gap:14px;font-weight:800;font-size:28px}}
.ko .x{{color:#ff5a6a;font-weight:900;letter-spacing:2px}}
.ko .chip{{display:flex;align-items:center;gap:6px;background:#ffd23f;color:{INK};border-radius:10px;padding:2px 12px;font-weight:900;font-size:30px}}
.lock{{left:1180px;top:446px;width:226px;height:164px}}
.lock i{{position:absolute;width:30px;height:30px;border:3px solid #fff}}
.lock .a{{left:0;top:0;border-right:0;border-bottom:0}}.lock .b{{right:0;top:0;border-left:0;border-bottom:0}}
.lock .c{{left:0;bottom:0;border-right:0;border-top:0}}.lock .d{{right:0;bottom:0;border-left:0;border-top:0}}
.lock .nt{{position:absolute;left:50%;top:-46px;transform:translateX(-50%);height:34px;padding:0 12px;display:flex;align-items:center;gap:6px;font-weight:800;font-size:18px;white-space:nowrap;border-color:rgba(255,210,63,.7)}}
.cross{{left:50%;top:50%;width:6px;height:6px;margin:-3px;border-radius:50%;background:#fff;box-shadow:0 0 0 2px rgba(0,0,0,.4)}}
'''
    sh = "text-shadow:0 2px 6px rgba(0,0,0,.55)"
    rows = ""
    for i, (n, k, bg, s_) in enumerate(PLAYERS):
        cls = "li" + (" me" if n == "YOU" else "") + (" kg" if i == 0 else "")
        cr = crown(24) if i == 0 else ""
        rows += f'<div class="{cls}"><span class="r" style="color:{RANK[i] if i<3 else "#fff"}">{i+1}</span><span class="av">{avatar(i,36)}</span><span class="n">{n}</span>{cr}<span class="k">{k}</span></div>'
    feed = ""
    for (a, ic, v, me, st) in FEED[:3]:
        feed += f'<div class="fr glass {"me" if me else ""}"><span style="color:{"#ffd23f" if a=="YOU" else "#fff"}">{a}</span><span class="ic">{icon(ic,28)}</span><span>{v}</span></div>'
    body = f'''
<div class="abs list glass m">{rows}</div>
<div class="abs timer glass m"><b>2:47</b><div class="bar"><i></i></div></div>
<div class="abs kingc glass m">{crown(28)}<em>KING</em><span>Blaze</span><span style="opacity:.7">· 5 streak</span></div>
<div class="abs feed m">{feed}</div>
<div class="abs lock m"><i class="a"></i><i class="b"></i><i class="c"></i><i class="d"></i><div class="nt glass">{crown(22)}Blaze</div></div>
<div class="abs cross"></div>
<div class="abs ko m" style="{sh}"><span class="x">ELIMINATED</span><span>Comet</span><span class="chip">{coin(30)}+25</span></div>
<div class="abs coins glass m">{coin(42)}75<small>MATCH</small><div class="pl" style="{sh}">+25</div></div>
<div class="abs hp m" style="{sh}">{car(40,"#fff")}<div class="tr"><i></i></div><b>100</b></div>
<div class="abs card m"><div class="art">{hammer(190)}</div><div class="nm" style="{sh}">SKY HAMMER</div><div class="rr">EPIC</div><div class="ready">READY <span>LMB</span></div></div>
'''
    return page(1920, 1080, "bg.jpg", css, body)


JOBS = [("ui_var_A", var_a, 1920, 1080), ("ui_var_B", var_b, 1920, 1080), ("ui_var_C", var_c, 1920, 1080), ("ui_var_mobile", var_mobile, 1280, 720)]
with sync_playwright() as pw:
    br = pw.chromium.launch(args=["--allow-file-access-from-files"])
    for name, fn, w, h in JOBS:
        html = OUT + name + ".html"
        open(html, "w").write(fn())
        pg = br.new_page(viewport={"width": w, "height": h})
        pg.goto("file://" + html)
        pg.wait_for_timeout(400)
        pg.screenshot(path=OUT + name + ".png")
        pg.close()
        print("ok", name)
    br.close()
