#!/opt/homebrew/bin/python3
"""Generate 5 uSentry logo options as SVG files."""
import math, os

OUT = "/Users/faisalshomemacmini/rea-work/usentry/docs/brand/logo-options"
os.makedirs(OUT, exist_ok=True)

SHIELD = "M512 168 C 616 168 716 214 756 244 L 756 500 C 756 656 664 772 512 856 C 360 772 268 656 268 500 L 268 244 C 308 214 408 168 512 168 Z"

def icon_wrap(defs, body):
    return f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" width="1024" height="1024">
<defs>
{defs}
</defs>
{body}
</svg>
'''

def squircle(defs_id="bg"):
    return f'<rect x="100" y="100" width="824" height="824" rx="185" fill="url(#{defs_id})"/>'

# ---------- Option 1: Tile Shield (evolution of the existing AppMark) ----------
def option1():
    defs = f'''
<linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">
  <stop offset="0" stop-color="#2B3A52"/><stop offset="1" stop-color="#0C1119"/>
</linearGradient>
<clipPath id="shield"><path d="{SHIELD}"/></clipPath>'''
    body = f'''{squircle()}
<g clip-path="url(#shield)">
  <rect x="150" y="150" width="351" height="339" rx="28" fill="#F5F7FA"/>
  <rect x="523" y="150" width="351" height="339" rx="28" fill="#AEB7C6"/>
  <rect x="150" y="511" width="351" height="400" rx="28" fill="#6C7A8E"/>
  <rect x="523" y="511" width="351" height="400" rx="28" fill="#FF7A2F"/>
</g>
<path d="{SHIELD}" fill="none" stroke="#FFFFFF" stroke-opacity="0.16" stroke-width="5"/>'''
    return icon_wrap(defs, body)

# ---------- Option 2: Signal Shield ----------
def arc(cx, cy, r, a1, a2):
    p1 = (cx + r*math.cos(math.radians(a1)), cy + r*math.sin(math.radians(a1)))
    p2 = (cx + r*math.cos(math.radians(a2)), cy + r*math.sin(math.radians(a2)))
    return f"M {p1[0]:.1f} {p1[1]:.1f} A {r} {r} 0 0 1 {p2[0]:.1f} {p2[1]:.1f}"

def option2():
    defs = '''
<linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">
  <stop offset="0" stop-color="#0E2033"/><stop offset="1" stop-color="#091320"/>
</linearGradient>
<linearGradient id="teal" x1="0" y1="0" x2="1" y2="1">
  <stop offset="0" stop-color="#3FE0C8"/><stop offset="1" stop-color="#1C8CE0"/>
</linearGradient>
<clipPath id="shield"><path d="''' + SHIELD + '''"/></clipPath>'''
    arcs = "\n".join(
        f'<path d="{arc(512, 560, r, 210, 330)}" fill="none" stroke="#0B1726" stroke-width="28" stroke-linecap="round"/>'
        for r in (95, 170, 245))
    body = f'''{squircle()}
<path d="{SHIELD}" fill="url(#teal)"/>
<g clip-path="url(#shield)">
  {arcs}
  <circle cx="512" cy="560" r="38" fill="#FFB03A"/>
</g>'''
    return icon_wrap(defs, body)

# ---------- Option 3: Beacon Shield ----------
def option3():
    defs = '''
<linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">
  <stop offset="0" stop-color="#182740"/><stop offset="1" stop-color="#0B1320"/>
</linearGradient>
<linearGradient id="ivory" x1="0" y1="0" x2="0" y2="1">
  <stop offset="0" stop-color="#FFFFFF"/><stop offset="1" stop-color="#DEE6F0"/>
</linearGradient>
<linearGradient id="beam" x1="0" y1="0" x2="1" y2="0">
  <stop offset="0" stop-color="#F7A233"/><stop offset="1" stop-color="#FFC15A"/>
</linearGradient>
<clipPath id="shield"><path d="''' + SHIELD + '''"/></clipPath>'''
    body = f'''{squircle()}
<path d="{SHIELD}" fill="url(#ivory)"/>
<g clip-path="url(#shield)">
  <path d="M512 448 L262 392 L262 512 Z" fill="url(#beam)" opacity="0.95"/>
  <path d="M512 448 L762 392 L762 512 Z" fill="url(#beam)" opacity="0.95"/>
  <path d="M452 800 L476 470 Q512 428 548 470 L572 800 Z" fill="#101B2E"/>
  <circle cx="512" cy="448" r="26" fill="#FFD27A"/>
  <circle cx="512" cy="448" r="26" fill="none" stroke="#101B2E" stroke-width="12"/>
</g>'''
    return icon_wrap(defs, body)

# ---------- Option 4: Keyhole Shield ----------
def option4():
    defs = '''
<linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">
  <stop offset="0" stop-color="#EEF3F9"/><stop offset="1" stop-color="#CCD8E8"/>
</linearGradient>
<linearGradient id="graphite" x1="0" y1="0" x2="0" y2="1">
  <stop offset="0" stop-color="#323B48"/><stop offset="1" stop-color="#151A21"/>
</linearGradient>
<mask id="keyhole">
  <rect x="100" y="100" width="824" height="824" fill="white"/>
  <circle cx="512" cy="470" r="62" fill="black"/>
  <path d="M486 505 L478 650 Q512 675 546 650 L538 505 Z" fill="black"/>
</mask>'''
    body = f'''{squircle()}
<mask id="shieldmask" maskUnits="userSpaceOnUse" x="0" y="0" width="1024" height="1024">
  <rect x="0" y="0" width="1024" height="1024" fill="black"/>
  <path d="{SHIELD}" fill="white"/>
</mask>
<g mask="url(#keyhole)">
  <g mask="url(#shieldmask)">
    <path d="{SHIELD}" fill="url(#graphite)"/>
  </g>
</g>
<circle cx="512" cy="334" r="26" fill="#FF7A2F"/>'''
    return icon_wrap(defs, body)

# ---------- Option 5: uS Monogram ----------
def option5():
    defs = '''
<linearGradient id="bg" x1="0" y1="0" x2="1" y2="1">
  <stop offset="0" stop-color="#3A3787"/><stop offset="1" stop-color="#16143D"/>
</linearGradient>
<linearGradient id="cyan" x1="0" y1="0" x2="1" y2="0">
  <stop offset="0" stop-color="#56DFC8"/><stop offset="1" stop-color="#38B9F0"/>
</linearGradient>
<clipPath id="icon"><rect x="100" y="100" width="824" height="824" rx="185"/></clipPath>'''
    body = f'''{squircle()}
<g clip-path="url(#icon)">
  <path d="{SHIELD}" fill="#FFFFFF" opacity="0.07" transform="translate(512 512) scale(0.92) translate(-512 -512)"/>
</g>
<text x="497" y="610" text-anchor="middle"
  font-family="-apple-system, 'SF Pro Display', 'Helvetica Neue', Arial, sans-serif"
  font-weight="800" font-size="400" letter-spacing="-18" fill="#FFFFFF">uS</text>
<rect x="283" y="660" width="458" height="24" rx="12" fill="url(#cyan)"/>'''
    return icon_wrap(defs, body)

files = {
    "option-1-tile-shield.svg": option1(),
    "option-2-signal-shield.svg": option2(),
    "option-3-beacon-shield.svg": option3(),
    "option-4-keyhole-shield.svg": option4(),
    "option-5-uS-monogram.svg": option5(),
}
for name, svg in files.items():
    with open(os.path.join(OUT, name), "w") as f:
        f.write(svg)
    print("wrote", name)
