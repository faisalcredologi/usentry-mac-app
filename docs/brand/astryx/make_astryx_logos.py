#!/opt/homebrew/bin/python3
"""5 uSentry logo options coloured with the Astryx-generated uSentry palette.

Palette source: usentry.palette.ts (astryx theme palette generate).
  ink   (seed #111827): 15 #12234c, 10 #0b193b, 5 #050f29
  watch (seed #22C7B8): 60 #1da69a (dark), 70 #43c2b4 (light), 80 #87d8cd, 95 #d4faf4
  signal(seed #FF7A2F): 70 #fe8546 (light), 65 #f17530
"""
import math, os

OUT = "/Users/faisalshomemacmini/rea-work/usentry/docs/brand/astryx/logos"
os.makedirs(OUT, exist_ok=True)

INK_TOP = "#12234c"
INK_BOT = "#050f29"
WATCH_60 = "#1da69a"
WATCH_70 = "#43c2b4"
WATCH_80 = "#87d8cd"
WATCH_95 = "#d4faf4"
SIGNAL_70 = "#fe8546"
SIGNAL_65 = "#f17530"

DEFS = f'''<linearGradient id="ink" x1="0" y1="0" x2="0" y2="1">
  <stop offset="0" stop-color="{INK_TOP}"/><stop offset="1" stop-color="{INK_BOT}"/>
</linearGradient>
<linearGradient id="watch" x1="0" y1="0" x2="1" y2="1">
  <stop offset="0" stop-color="{WATCH_70}"/><stop offset="1" stop-color="{WATCH_60}"/>
</linearGradient>
<linearGradient id="trace" x1="0" y1="0" x2="0" y2="1">
  <stop offset="0" stop-color="{WATCH_70}"/><stop offset="0.5" stop-color="{WATCH_70}"/><stop offset="0.5" stop-color="{SIGNAL_70}"/><stop offset="1" stop-color="{SIGNAL_70}"/>
</linearGradient>'''

TILE = '<rect x="100" y="100" width="824" height="824" rx="185" fill="url(#ink)"/>'


def wrap(body):
    return f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" width="1024" height="1024">
<defs>
{DEFS}
</defs>
{TILE}
{body}
</svg>
'''


def polar(cx, cy, r, deg):
    a = math.radians(deg)
    return cx + r * math.cos(a), cy + r * math.sin(a)


def arc(cx, cy, r, a1, a2):
    x1, y1 = polar(cx, cy, r, a1)
    x2, y2 = polar(cx, cy, r, a2)
    large = 1 if (a2 - a1) % 360 > 180 else 0
    return f"M {x1:.1f} {y1:.1f} A {r} {r} 0 {large} 1 {x2:.1f} {y2:.1f}"


# 1. Watch Ring: an open scanning ring, gap at the upper right holding the signal dot.
def option1():
    cx, cy, r = 512, 512, 236
    ring = arc(cx, cy, r, -8, 284)
    dx, dy = polar(cx, cy, r, -42)
    return wrap(f'''<circle cx="{cx}" cy="{cy}" r="120" fill="none" stroke="{WATCH_70}" stroke-width="16" opacity="0.45"/>
<path d="{ring}" fill="none" stroke="url(#watch)" stroke-width="96" stroke-linecap="round"/>
<circle cx="{dx:.1f}" cy="{dy:.1f}" r="56" fill="{SIGNAL_70}"/>
<circle cx="{cx}" cy="{cy}" r="58" fill="{WATCH_95}"/>''')


# 2. Sentry Eye: an almond eye with teal iris and signal pupil.
def option2():
    eye = "M 198 512 C 300 322 724 322 826 512 C 724 702 300 702 198 512 Z"
    return wrap(f'''<path d="{eye}" fill="{WATCH_95}"/>
<circle cx="512" cy="512" r="128" fill="url(#watch)"/>
<circle cx="512" cy="512" r="62" fill="{SIGNAL_70}"/>
<circle cx="488" cy="486" r="20" fill="#ffffff" opacity="0.9"/>''')


# 3. Trace S: a bold S drawn as a signal trace, teal at the top fading to signal orange.
def option3():
    s = "M 684 362 C 684 258 348 250 348 388 C 348 518 676 500 676 640 C 676 772 344 778 340 660"
    return wrap(f'''<path d="{s}" fill="none" stroke="url(#trace)" stroke-width="106" stroke-linecap="round"/>
<circle cx="684" cy="362" r="28" fill="{WATCH_95}"/>''')


# 4. Node Web: three watched nodes around an orange hub.
def option4():
    a, b, c, d = (512, 300), (336, 700), (688, 700), (512, 566)
    tri = f"M {a[0]} {a[1]} L {b[0]} {b[1]} L {c[0]} {c[1]} Z"
    return wrap(f'''<path d="{tri}" fill="none" stroke="{WATCH_70}" stroke-width="30" stroke-linejoin="round"/>
<circle cx="{a[0]}" cy="{a[1]}" r="66" fill="{WATCH_80}"/>
<circle cx="{b[0]}" cy="{b[1]}" r="66" fill="{WATCH_80}"/>
<circle cx="{c[0]}" cy="{c[1]}" r="66" fill="{WATCH_80}"/>
<circle cx="{d[0]}" cy="{d[1]}" r="92" fill="{SIGNAL_70}"/>''')


# 5. Sentry Chevrons: three stacked chevrons, the top one signal orange.
def option5():
    return wrap(f'''<path d="M 356 441 L 512 303 L 668 441" fill="none" stroke="{SIGNAL_70}" stroke-width="94" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M 356 581 L 512 443 L 668 581" fill="none" stroke="{WATCH_80}" stroke-width="94" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M 356 721 L 512 583 L 668 721" fill="none" stroke="{WATCH_60}" stroke-width="94" stroke-linecap="round" stroke-linejoin="round"/>''')


files = {
    "astryx-1-watch-ring.svg": option1(),
    "astryx-2-sentry-eye.svg": option2(),
    "astryx-3-trace-s.svg": option3(),
    "astryx-4-node-web.svg": option4(),
    "astryx-5-sentry-chevrons.svg": option5(),
}
for name, svg in files.items():
    with open(os.path.join(OUT, name), "w") as f:
        f.write(svg)
    print("wrote", name)
