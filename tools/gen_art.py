"""Draws the original 2D assets: UI icons (SVG) and the building face atlas (PNG)."""
import os
from PIL import Image, ImageDraw
ROOT = os.path.join(os.path.dirname(__file__), '..', 'assets')
W = '#ffffff'
def svg(name, body):
    with open(f'{ROOT}/icons/{name}.svg', 'w') as f:
        f.write(f'<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 96 96" fill="none" stroke-linecap="round" stroke-linejoin="round">{body}</svg>')
def p(d, fill=W, stroke=None, w=0):
    return f'<path d="{d}" fill="{fill}"' + (f' stroke="{stroke}" stroke-width="{w}"' if stroke else '') + '/>'
def line(d, c=W, w=9): return p(d, 'none', c, w)
def circ(x, y, r, fill=W, stroke=None, w=0):
    return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{fill}"' + (f' stroke="{stroke}" stroke-width="{w}"' if stroke else '') + '/>'
drop = 'M48 10C62 32 74 44 74 60a26 26 0 0 1-52 0C22 44 34 32 48 10Z'
flame = 'M50 6c4 16 24 24 24 50a26 28 0 0 1-52 2c0-12 6-18 10-26 4 6 6 8 10 10C40 28 42 16 50 6Z'
star = 'M48 6l12.6 26.6 29.2 3.8-21.4 20.2 5.4 29L48 71.500 22.200 85.600l5.400-29L6.200 36.400l29.200-3.800Z'
icons = {
 'fire': p(flame, '#ff8a3d') + p('M49 44c2 8 11 12 11 23a12 13 0 0 1-24 0c0-9 9-13 13-23Z', '#ffe27a'),
 'flood': p('M8 40c10-12 18-12 27 0s17 12 26 0 17-12 27 0v44H8Z', '#4cc3ff') + line('M10 62c9-10 17-10 25 0s17 10 26 0 17-10 25 0', '#d8f5ff', 6),
 'meteor': line('M84 12L58 38M66 8L48 28M88 32L68 50', '#ffd36b', 7) + circ(36, 60, 26, '#b8694e') + circ(28, 54, 6, '#8a4a38') + circ(44, 68, 5, '#8a4a38') + circ(42, 48, 3.5, '#8a4a38'),
 'sand': p('M6 82c14-34 28-36 40-20 10-18 26-14 44 20Z', '#f3bf63') + line('M14 28h44a9 9 0 1 0-9-9M22 44h58', '#ffe9bd', 7),
 'shortage': p('M14 34h68v48a6 6 0 0 1-6 6H20a6 6 0 0 1-6-6Z', '#d9935a') + p('M8 20h80v18H8Z', '#f3b67c') + p('M40 20h16v26l-8-6-8 6Z', '#fff'),
 'quake': p('M8 60h80v26H8Z', '#9a7b62') + line('M50 8L38 32l16 10-14 22 14 8-6 14', '#ff6b5e', 8),
 'storm': p('M26 54a18 18 0 1 1 6-35 22 22 0 0 1 41 6 15 15 0 0 1-3 29Z', '#b9c9ea') + p('M52 44L34 70h14l-6 20 24-30H51l8-16Z', '#ffd94a'),
 'blackout': p('M54 4L20 54h22l-8 38 40-54H50Z', '#ffd94a'),
 'cat': p('M14 12l18 14h32l18-14v42a34 32 0 0 1-68 0Z', '#ffb06a') + circ(35, 50, 6, '#3a2a3c') + circ(61, 50, 6, '#3a2a3c') + p('M43 60h10l-5 6Z', '#ff7f8e') + line('M48 66c-2 6-8 6-10 3M48 66c2 6 8 6 10 3', '#3a2a3c', 3.5),
 'gravity': line('M48 88V38M26 56l22-24 22 24', '#c9a2ff', 11) + circ(48, 14, 8, '#c9a2ff'),
 'wall': ''.join(f'<rect x="{x}" y="{y}" width="{w}" height="20" rx="4" fill="{c}"/>' for x, y, w, c in [(8,14,36,'#ff9d6c'),(48,14,40,'#f2875a'),(8,38,20,'#f2875a'),(32,38,34,'#ff9d6c'),(70,38,18,'#f2875a'),(8,62,38,'#ff9d6c'),(50,62,38,'#f2875a')]),
 'fix': p('M66 8a24 24 0 0 0-22 33L12 73a9 9 0 0 0 13 13l32-32A24 24 0 0 0 88 26L74 40 58 36 54 22 68 8Z', '#8fe3a4'),
 'yarn': circ(46, 46, 34, '#ff7fa8') + line('M20 34c18-10 40-6 54 12M16 50c18-10 38-4 46 22M34 16c18 4 34 18 38 44', '#ffd0df', 5) + line('M62 74c8 12 18 10 26 6', '#ff7fa8', 6),
 'rod': line('M48 90V26', '#c7d4ee', 9) + circ(48, 18, 11, '#ffd94a') + line('M30 90h36', '#c7d4ee', 9),
 'brace': line('M16 86V20h64v66M16 20l64 66M80 20L16 86', '#ffc56b', 9),
 'anchor': circ(48, 18, 9, 'none', '#9fd0ff', 8) + line('M48 28v56M30 42h36M12 58c4 18 18 28 36 28s32-10 36-28', '#9fd0ff', 9),
 'laser': circ(48, 48, 26, 'none', '#ff6b7e', 8) + circ(48, 48, 7, '#ff6b7e') + line('M48 6v20M48 70v20M6 48h20M70 48h20', '#ff6b7e', 8),
 'rotate': line('M76 34A32 32 0 1 0 80 56', '#7c5cff', 11) + p('M84 12v28H56Z', '#7c5cff'),
 'blow': line('M8 34h50a12 12 0 1 0-12-12M8 52h68a12 12 0 1 1-12 12M8 70h34', '#ffe9bd', 9),
 'water': p(drop, '#4cc3ff') + line('M34 62a14 14 0 0 0 12 14', '#e6f8ff', 6),
 'food': p('M12 46a36 32 0 0 1 72 0Z', '#f2b15c') + p('M10 50h76v9H10Z', '#7fd36b') + p('M10 62h76v6a16 16 0 0 1-16 16H26a16 16 0 0 1-16-16Z', '#e79a45') + circ(36,32,3,'#fff3d6') + circ(52,26,3,'#fff3d6') + circ(62,36,3,'#fff3d6'),
 'med': '<rect x="10" y="22" width="76" height="62" rx="12" fill="#fff"/>' + line('M34 22v-8h28v8', '#fff', 8) + p('M41 34h14v12h12v14H55v12H41V60H29V46h12Z', '#ff5d6c'),
 'star': p(star, '#ffd34d', '#f0a92e', 4),
 'star_off': p(star, '#4b4a75', '#3c3b63', 4),
 'coin': circ(48, 48, 40, '#f0a92e') + circ(48, 46, 34, '#ffd34d') + line('M48 26v20l13 9', '#c97f14', 8),
 'energy': p('M54 4L20 54h22l-8 38 40-54H50Z', '#7af0ff'),
 'play': p('M26 14l56 34-56 34Z', W, W, 8),
 'pause': line('M32 20v56M64 20v56', W, 14),
 'home': p('M48 10L8 46h12v38h20V60h16v24h20V46h12Z', W, W, 4),
 'gear': ''.join(f'<rect x="40" y="4" width="16" height="24" rx="5" fill="#fff" transform="rotate({a} 48 48)"/>' for a in range(0,360,45)) + circ(48,48,22,'none',W,14),
 'trophy': p('M26 10h44v26a22 22 0 0 1-44 0Z', '#ffd34d') + line('M24 18H10c0 16 6 24 18 26M72 18h14c0 16-6 24-18 26', '#ffd34d', 7) + p('M42 56h12v16h14v14H28V72h14Z', '#ffd34d'),
 'medal': p('M28 6h16l12 30H40ZM68 6H52L40 36h16Z', '#6fb7ff') + circ(48, 62, 27, '#ffd34d') + p('M48 46l5 10 11 1.500-8 8 2 11-10-5.500-10 5.500 2-11-8-8 11-1.500Z', '#c97f14'),
 'calendar': '<rect x="10" y="18" width="76" height="68" rx="12" fill="#fff"/><path d="M10 40V30a12 12 0 0 1 12-12h52a12 12 0 0 1 12 12v10Z" fill="#ff6b7e"/>' + line('M30 10v14M66 10v14', '#d5486a', 8) + line('M32 62l11 11 21-22', '#5ccb7d', 9),
 'share': line('M28 48L68 24M28 48l40 24', W, 8) + circ(24,48,14) + circ(70,22,14) + circ(70,74,14),
 'video': '<rect x="6" y="20" width="60" height="56" rx="12" fill="#fff"/>' + p('M70 42l20-14v40L70 54Z') + p('M28 34l22 14-22 14Z', '#8a5bff'),
 'lock': line('M30 44V32a18 18 0 0 1 36 0v12', W, 9) + '<rect x="18" y="42" width="60" height="44" rx="10" fill="#fff"/>',
 'friends': circ(34, 32, 16) + p('M6 82c0-20 12-28 28-28s28 8 28 28Z') + circ(68, 38, 12, '#ffffffb0') + p('M66 82h26c0-16-8-25-22-26 4 6 6 14 6 26Z', '#ffffffb0'),
 'up': line('M48 84V18M20 44l28-28 28 28', W, 13),
 'clock': circ(48, 48, 36, 'none', W, 10) + line('M48 28v22l14 9', W, 8),
 'freeze': line('M48 8v80M13 28l70 40M83 28L13 68M38 14l10 9 10-9M38 82l10-9 10 9', '#a8ecff', 7),
 'dome': p('M8 72a40 44 0 0 1 80 0Z', '#8fc7ff90', '#c8e6ff', 6) + p('M36 72V52l12-10 12 10v20Z', W),
 'heart': p('M48 84C10 58 6 38 14 24c9-14 27-11 34 4 7-15 25-18 34-4 8 14 4 34-34 60Z', '#ff6b7e') + p('M43 32h10v11h11v10H53v11H43V53H32V43h11Z', W),
 'close': line('M24 24l48 48M72 24L24 72', W, 13), 'back': line('M60 16L28 48l32 32', W, 13),
 'music': line('M36 72V20l42-8v52', W, 8) + circ(26,72,12) + circ(68,64,12),
 'sound': p('M10 36h16l22-18v60L26 60H10Z') + line('M62 34c8 8 8 20 0 28M74 22c14 14 14 38 0 52', W, 7),
 'globe': circ(48,48,38,'none',W,7) + line('M10 48h76M48 10c-24 22-24 54 0 76M48 10c24 22 24 54 0 76', W, 6),
 'hand': p('M36 88C26 74 16 64 12 54c-2-8 8-10 13-3l7 8V16c0-10 14-10 14 0v26c2-6 13-6 13 2 3-5 12-4 12 3 3-4 11-3 11 5 0 18-2 26-8 36Z', W, '#2b2850', 4),
 'gift': '<rect x="14" y="42" width="68" height="44" rx="6" fill="#ff7fa8"/><rect x="8" y="28" width="80" height="18" rx="5" fill="#ff9fbe"/>' + p('M42 28h12v58H42Z', '#ffe27a') + line('M48 28C30 28 24 10 36 10c8 0 12 10 12 18 0-8 4-18 12-18 12 0 6 18-12 18Z', '#ffe27a', 6),
 'info': circ(48,48,40,'#ffffff30') + circ(48,26,7) + line('M48 44v28', W, 12),
}
os.makedirs(f'{ROOT}/icons', exist_ok=True); os.makedirs(f'{ROOT}/tex', exist_ok=True)
import re
for k, v in icons.items():
    # SVG importers want alpha as a separate attribute
    svg(k, re.sub(r'(fill|stroke)="(#[0-9a-f]{6})([0-9a-f]{2})"', lambda m: f'{m[1]}="{m[2]}" {m[1]}-opacity="{int(m[3],16)/255:.2f}"', v))

# Face atlas: happy, worried, scared, hurt, blink (5 cells)
S = 256; SS = 3
im = Image.new('RGBA', (S*5*SS, S*SS), (40, 32, 62, 0)); d = ImageDraw.Draw(im); INK = (40, 32, 62, 255)
def el(c, x, y, rx, ry, f): d.ellipse([((c*S)+x-rx)*SS, (y-ry)*SS, ((c*S)+x+rx)*SS, (y+ry)*SS], fill=f)
def arc(c, x, y, rx, ry, a, b, w, f=INK): d.arc([((c*S)+x-rx)*SS, (y-ry)*SS, ((c*S)+x+rx)*SS, (y+ry)*SS], a, b, fill=f, width=w*SS)
WH = (255, 255, 255, 255)
for c in range(5):
    for sx in (-1, 1):
        ex = 128 + sx*52
        if c == 0: el(c, ex, 100, 25, 33, INK); el(c, ex+8, 88, 9, 11, WH); el(c, ex-6, 112, 5, 6, WH)
        if c == 1: el(c, ex, 104, 31, 34, WH); el(c, ex, 104, 28, 31, INK); el(c, ex+9, 92, 11, 12, WH); arc(c, ex, 72, 26, 16, 200 if sx<0 else 230, 310 if sx<0 else 340, 8)
        if c == 2: el(c, ex, 100, 40, 44, INK); el(c, ex, 100, 34, 38, WH); el(c, ex, 104, 13, 15, INK); el(c, ex+4, 98, 5, 6, WH)
        if c == 3:
            for a in (-1, 1): d.line([((c*S)+ex-22)*SS, (100-20*a)*SS, ((c*S)+ex+22)*SS, (100+20*a)*SS], fill=INK, width=12*SS)
        if c == 4: arc(c, ex, 98, 25, 18, 20, 160, 10)
        el(c, 128+sx*92, 148, 19, 12, (255, 120, 130, 150 if c in (0, 4) else 70))
    if c in (0, 4): d.pieslice([((c*S)+98)*SS, 116*SS, ((c*S)+158)*SS, 186*SS], 0, 180, fill=INK); el(c, 128, 174, 15, 9, (255, 110, 125, 255))
    if c == 1: arc(c, 128, 180, 26, 20, 200, 340, 9)
    if c == 2: el(c, 128, 180, 27, 32, INK); el(c, 128, 196, 16, 13, (255, 110, 125, 255))
    if c == 3: d.line([((c*S)+x)*SS if i % 2 == 0 else x*SS for i, x in enumerate([96, 176, 112, 164, 128, 176, 144, 164, 160, 176])], fill=INK, width=9*SS, joint='curve')
im.resize((S*5, S), Image.LANCZOS).save(f'{ROOT}/tex/faces.png')
