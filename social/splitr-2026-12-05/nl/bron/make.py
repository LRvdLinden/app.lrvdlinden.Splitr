import sys, pathlib
sys.path.insert(0, '/home/claude/splitr-appstore/bron')
from compose import BASE_CSS, device, data_uri, MINT
from playwright.sync_api import sync_playwright
RAW = pathlib.Path('/home/claude/splitr-appstore/raw/iphone-6.3')
ICON = '/home/claude/splitr-appstore/bron/icon.png'
OUT = pathlib.Path('/home/claude/splitr-social/social/splitr-2026-12-05/nl'); OUT.mkdir(parents=True, exist_ok=True)
W, H = 402, 874
shot = lambda n: data_uri(RAW / n)
COLORS = ['#D9F7E6', '#F2B8D4', '#AFC4F5', '#F6D58A']

def confetti(cw, ch, n=26, seed=3, avoid=None):
    import random; r = random.Random(seed); out = []; i = 0
    while len(out) < n:
        x, y = r.random() * cw, r.random() * ch
        i += 1
        if avoid and avoid[0] - 30 < x < avoid[2] + 30 and avoid[1] - 30 < y < avoid[3] + 30: continue
        d = r.choice([8, 10, 12, 16]) * cw / 1080
        out.append(f'<span style="position:absolute;left:{x}px;top:{y}px;width:{d}px;height:{d}px;border-radius:50%;background:{COLORS[i % 4]};opacity:.55"></span>')
    return ''.join(out)

def page(cw, ch, inner, extra_css='', avoid=None):
    return f"""<!doctype html><html><head><meta charset="utf-8"><style>{BASE_CSS}
    .brand{{display:flex;align-items:center;gap:.45em}} .brand img{{border-radius:22%;box-shadow:0 .2em .6em rgba(0,0,0,.3)}}
    .brand span{{font-weight:800;letter-spacing:-.02em;color:#fff}}
    h1{{font-weight:800;color:{MINT};letter-spacing:-.02em;line-height:1.05}}
    p{{font-weight:500;color:rgba(255,255,255,.88);line-height:1.4}}
    .cta{{display:inline-flex;align-items:center;background:#fff;color:#0B4D3B;font-weight:800;border-radius:999px}}
    .small{{color:rgba(255,255,255,.8);font-weight:600}}
    {extra_css}</style></head><body><div class="bg" style="width:{cw}px;height:{ch}px">{confetti(cw, ch, avoid=avoid)}{inner}</div></body></html>"""

def text_block(x, y, w, base, align='left'):
    return f"""<div style="position:absolute;left:{x}px;top:{y}px;width:{w}px;text-align:{align}">
    <div class="brand" style="font-size:{base*0.9}px;{'justify-content:center;' if align=='center' else ''}margin-bottom:{base*0.5}px"><img src="{data_uri(ICON)}" style="width:{base*1.5}px;height:{base*1.5}px"><span style="font-size:{base*1.1}px">Splitr</span></div>
    <h1 style="font-size:{base*1.6}px">Feestdagen eerlijk gedeeld</h1>
    <p style="font-size:{base*0.62}px;margin-top:{base*0.45}px">Kerstdiner, borrel of Oud en Nieuw: scan de bon, tik aan wie wat had en stuur iedereen een eigen Tikkie.</p>
    <div style="margin-top:{base*0.7}px;display:flex;flex-direction:column;gap:{base*0.3}px;{'align-items:center' if align=='center' else 'align-items:flex-start'}">
      <span class="cta" style="font-size:{base*0.62}px;padding:{base*0.42}px {base*0.9}px">Download in de App Store</span>
      <span class="small" style="font-size:{base*0.42}px">Gratis voor iPhone, iPad en Apple Watch</span></div></div>"""

def phone(n, s, left, top, rot=0, z=1):
    return device(shot(n), W, H, s, False, left, top, rot, z)

def pw(s): return W * s + 2 * (10 * s / 0.74)

jobs = {}
# Instagram 1080x1080: tekst links, telefoon rechts
s = 0.98; jobs['instagram-1080x1080'] = (1080, 1080, page(1080, 1080,
    text_block(72, 150, 500, 44) + phone('04_tikkie-per-persoon.png', s, 1080 - pw(s) - 40, 120, 4), avoid=(72, 150, 572, 960)))
# Instagram 1080x1350: tekst boven gecentreerd, twee telefoons
s = 0.78; jobs['instagram-1080x1350'] = (1080, 1350, page(1080, 1350,
    text_block(80, 70, 920, 42, 'center') + phone('03_wie-had-wat.png', s, 540 - pw(s) - 10, 640, -5, 1) + phone('04_tikkie-per-persoon.png', s, 550, 600, 5, 2), avoid=(80, 70, 1000, 560)))
# Story 1080x1920: veilige zone 250 boven en onder
s = 1.3; jobs['story-1080x1920'] = (1080, 1920, page(1080, 1920,
    text_block(80, 290, 920, 50, 'center') + phone('04_tikkie-per-persoon.png', s, (1080 - pw(s)) / 2, 900, 0), avoid=(80, 290, 1000, 880)))
# LinkedIn 1200x627: tekst links, twee telefoons rechts (bijgesneden onder)
s = 0.62; jobs['linkedin-1200x627'] = (1200, 627, page(1200, 627,
    text_block(64, 70, 560, 30) + phone('03_wie-had-wat.png', s, 700, 90, -5, 1) + phone('04_tikkie-per-persoon.png', s, 930, 60, 5, 2), avoid=(64, 70, 624, 400)))

with sync_playwright() as p:
    b = p.chromium.launch()
    for name, (w, h, html) in jobs.items():
        if len(sys.argv) > 1 and name not in sys.argv[1:]: continue
        pg = b.new_page(viewport={'width': w, 'height': h}, device_scale_factor=1)
        pg.set_content(html, wait_until='load'); pg.evaluate('document.fonts.ready')
        pg.screenshot(path=str(OUT / f'{name}.png'), clip={'x': 0, 'y': 0, 'width': w, 'height': h})
        pathlib.Path(OUT / 'bron').mkdir(exist_ok=True)
        pg.close()
    b.close()
from PIL import Image
for f in OUT.glob('*.png'):
    im = Image.open(f); im.convert('RGB').save(f); print(f.name, im.size)
