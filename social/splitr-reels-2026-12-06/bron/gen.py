"""Splitr Instagram Reel (NL, feestdagen), zelfde opzet als de Pasr-reel: één HTML-pagina 1080x1920 met
window.setT(t); render.py zet per frame de tijd en maakt er scènes van met ffmpeg."""
import json, re, sys, random
W, H = 1080, 1920
OUT = sys.argv[1]

def caption(id_, lines, y, size=112):
    out, k = [], 0
    for ln in lines:
        words = []
        for wd in re.findall(r'<em>.*?</em>|\S+', ln):
            if wd.startswith("<em>"):
                for w2 in wd[4:-5].split():
                    words.append(f'<span class="w" data-k="{k}"><em>{w2}</em></span>'); k += 1
            else:
                words.append(f'<span class="w" data-k="{k}">{wd}</span>'); k += 1
        out.append('<span class="ln">' + " ".join(words) + "</span>")
    return f'<div class="cap" id="{id_}" style="top:{y}px;font-size:{size}px">' + "".join(out) + "</div>"

def el(id_, inner, z=1):
    return f'<div class="el" id="{id_}" style="z-index:{z}">{inner}</div>'

def phone(img):
    return f'<div class="phone"><img src="{img}" alt=""><i class="island"></i></div>'

PEOPLE = {"J": "#0F7A5C", "S": "#B4387A", "M": "#2B59C3"}
def dot(k, s=46):
    return f'<span class="dot" style="background:{PEOPLE[k]};width:{s}px;height:{s}px;font-size:{s*.5}px">{k}</span>'

LINES = [("Bruschetta", "7,50", "JSM"), ("Pizza margherita", "13,50", "J"), ("Tagliatelle funghi", "14,00", "S"),
         ("Bistecca", "22,50", "M"), ("Huiswijn 0,5 l", "8,50", "JM"), ("Tiramisu", "7,25", "S")]

def receipt():
    rows = "".join(f'<div class="rr"><span>{n}</span><span class="rd">{"".join(dot(k, 34) for k in w)}</span><b>{p}</b></div>' for n, p, w in LINES)
    return (f'<div class="paper"><div class="ph">Trattoria Bella</div><div class="pd">vr 4 dec 2026</div>{rows}'
            f'<div class="rt"><span>Totaal</span><b>€80,75</b></div></div>')

def picture():
    rows = "".join(f'<div class="rr"><span>{n}</span><span class="rd">{"".join(dot(k, 30) for k in w)}</span><b>{p}</b></div>' for n, p, w in LINES)
    leg = "".join(f'<div class="lg">{dot(k, 40)}<span>{nm}</span><b>{a}</b></div>' for k, nm, a in
                  (("J", "Jij", "€22,32"), ("S", "Sanne", "€26,18"), ("M", "Mark", "€32,25")))
    return (f'<div class="pic"><div class="pich"><img src="icon.png" alt=""><b>Splitr</b></div>'
            f'<div class="paper flat"><div class="ph">Trattoria Bella</div>{rows}<div class="rt"><span>Totaal</span><b>€80,75</b></div></div>'
            f'<div class="legend"><div class="lgt">Wie is welk puntje</div>{leg}</div></div>')

def chip(text, color=None):
    d = f'<span class="cd" style="background:{color}"></span>' if color else ''
    return f'<span class="chip">{d}{text}</span>'

CSS = """
*{box-sizing:border-box}
html,body{margin:0;width:1080px;height:1920px;overflow:hidden}
body{--gx:50%;--gy:100%;font-family:Inter,sans-serif;color:#fff;position:relative;
 background:radial-gradient(ellipse at var(--gx) -8%,rgba(217,247,230,.30),transparent 55%),
 radial-gradient(ellipse at 100% var(--gy),rgba(180,56,122,.25),transparent 45%),
 radial-gradient(ellipse at 0% 100%,rgba(43,89,195,.25),transparent 45%),linear-gradient(170deg,#11906B,#0B5E47 60%,#08463A)}
.el{position:absolute;left:0;top:0;will-change:transform,opacity;opacity:0}
.cap{position:absolute;left:60px;right:60px;text-align:center;font-weight:800;line-height:1.02;letter-spacing:-.035em;z-index:30}
.cap .ln{display:block}.cap .w{display:inline-block;opacity:0}
.cap em{font-style:normal;color:#D9F7E6}
.brand{display:flex;align-items:center;gap:24px}.brand img{width:96px;height:96px;border-radius:22px;box-shadow:0 14px 34px rgba(0,0,0,.3)}
.brand b{font-weight:800;font-size:80px;letter-spacing:-.03em}
.phone{position:relative;width:572px;height:1218px;padding:13px;border-radius:84px;background:#1B1C20;box-shadow:0 60px 120px -30px rgba(0,0,0,.6),inset 0 0 0 2px #44464d}
.phone img{width:546px;height:1192px;border-radius:72px;display:block}
.island{position:absolute;left:50%;top:31px;width:168px;height:48px;margin-left:-84px;background:#000;border-radius:99px}
.dot{display:inline-flex;align-items:center;justify-content:center;border-radius:50%;color:#fff;font-weight:700;flex:none}
.paper{width:720px;background:#fff;color:#16181B;border-radius:22px 22px 6px 6px;padding:44px 48px 40px;box-shadow:0 50px 100px -30px rgba(0,0,0,.55);
 font-size:30px;-webkit-mask:linear-gradient(#000,#000) top/100% calc(100% - 18px) no-repeat,radial-gradient(circle at 18px 0,transparent 12px,#000 13px) bottom/36px 18px repeat-x}
.paper.flat{width:auto;-webkit-mask:none;border-radius:20px;box-shadow:none;padding:30px 34px;font-size:24px}
.ph{font-weight:800;font-size:1.5em;letter-spacing:-.02em}.pd{color:#555A61;font-size:.8em;margin:4px 0 14px}
.rr{display:flex;align-items:center;gap:14px;padding:12px 0;border-bottom:2px dashed #D8DED9}
.rr span:first-child{flex:1}.rd{display:flex;gap:5px}.rr b{min-width:96px;text-align:right}
.rt{display:flex;justify-content:space-between;font-weight:800;font-size:1.2em;padding-top:16px}
.pic{width:760px;background:#0F7A5C;border-radius:36px;padding:34px;box-shadow:0 60px 120px -30px rgba(0,0,0,.6);display:flex;flex-direction:column;gap:22px;border:2px solid rgba(217,247,230,.35)}
.pich{display:flex;align-items:center;gap:14px}.pich img{width:56px;height:56px;border-radius:13px}.pich b{font-size:40px;font-weight:800}
.legend{background:#D9F7E6;color:#16181B;border-radius:20px;padding:20px 34px;font-size:28px}
.lgt{font-size:22px;font-weight:600;color:#0B5E47;margin-bottom:6px}
.lg{display:flex;align-items:center;gap:16px;padding:8px 0}.lg span:not(.dot){flex:1;font-weight:600}
.chip{display:inline-flex;align-items:center;gap:14px;white-space:nowrap;background:#fff;color:#16181B;font-weight:800;font-size:40px;border-radius:999px;padding:20px 32px;box-shadow:0 20px 40px -18px rgba(0,0,0,.5)}
.cd{width:30px;height:30px;border-radius:50%}
.sub2{font-weight:600;font-size:46px;color:rgba(255,255,255,.85);white-space:nowrap}
.url{font-weight:800;font-size:58px;letter-spacing:-.02em;white-space:nowrap}.url em{font-style:normal;color:#D9F7E6}
.conf{position:absolute;border-radius:50%;opacity:.5}
"""

ENGINE = open(sys.argv[2]).read()  # tijdlijn-motor uit de Pasr-reel

def K(t, e="io", **p):
    return [t, p, e]

body, tr, caps = [], {}, {}
rnd = random.Random(7)
cols = ["#D9F7E6", "#F2B8D4", "#AFC4F5", "#F6D58A"]
conf = []
for i in range(34):
    x, y, d = rnd.random() * 1080, rnd.random() * 1920, rnd.choice([12, 16, 20, 26])
    conf.append((x, y, d, rnd.random() * 2 + 1, rnd.random() * 6.28))
    body.append(f'<span class="conf" id="cf{i}" style="left:{x}px;top:{y}px;width:{d}px;height:{d}px;background:{cols[i % 4]}"></span>')

body.append(el("brand", '<div class="brand"><img src="icon.png" alt=""><b>Splitr</b></div>', 40))
body.append(caption("hook", ["Feestdagen?", "<em>Splitr</em> deelt", "de rekening"], 420, 124))
body.append(caption("c1", ["Scan de <em>bon</em>"], 300, 118))
body.append(caption("c2", ["Tik aan wie", "<em>wat had</em>"], 260, 112))
body.append(caption("c3", ["Iedereen een", "eigen <em>Tikkie</em>"], 260, 112))
body.append(caption("c4", ["De bon met <em>puntjes</em>", "in de groep"], 240, 100))
body.append(el("rcpt", receipt(), 5))
body.append(el("p1", phone("02_bon-scannen.png"), 6))
body.append(el("p2", phone("03_wie-had-wat.png"), 7))
body.append(el("p3", phone("04_tikkie-per-persoon.png"), 8))
for k in "JSM":
    body.append(el(f"d{k}", dot(k, 120), 12))
body.append(el("t1", chip("Sanne €30,05 · Tikkie", PEOPLE["S"]), 14))
body.append(el("t2", chip("Mark €35,17 · Tikkie", PEOPLE["M"]), 14))
body.append(el("pic", picture(), 10))
body.append(el("e_icon", '<img src="icon.png" alt="" style="width:300px;height:300px;border-radius:68px;box-shadow:0 30px 70px rgba(0,0,0,.45);display:block">', 50))
body.append(el("e_name", '<div style="font-weight:800;font-size:150px;letter-spacing:-.04em;line-height:1">Splitr</div>', 50))
body.append(el("e_sub", '<div class="sub2">Gratis, de rekening eerlijk delen</div>', 50))
body.append(el("e_url", '<div class="url">Fijne <em>feestdagen</em></div>', 50))
body.append(el("e_badge", '<img src="appstore-nl-zwart.svg" alt="Download in de App Store" style="height:130px;display:block">', 50))

T = 19.5
caps = {"hook": [0.55, 3.0, .12], "c1": [3.55, 6.7, .12], "c2": [7.05, 10.2, .12], "c3": [10.55, 13.7, .12], "c4": [14.05, 15.95, .1]}
tr["brand"] = [K(0, x=540, y=300, s=.9, o=0), K(.5, "out", x=540, y=270, s=1, o=1), K(2.9, x=540, y=270, o=1), K(3.25, "in", x=540, y=240, o=0)]
# Bon vliegt op bij de hook, schuift weg als de telefoon komt
tr["rcpt"] = [K(0, x=540, y=2500, r=-14, s=1, o=1), K(.9, x=540, y=2500, r=-14), K(1.9, "out", x=540, y=1330, r=-4),
              K(3.2, x=540, y=1310, r=-3), K(3.9, "io", x=230, y=1480, r=-14, s=.8), K(6.6, x=210, y=1490, r=-15, s=.8),
              K(7.1, "in", x=-500, y=1600, r=-20, s=.8, o=1)]
# Telefoon 1 (scannen)
tr["p1"] = [K(0, x=640, y=2700, o=1), K(3.3, x=640, y=2700), K(4.2, "out", x=650, y=1290, r=3), K(6.7, x=650, y=1280, r=3),
            K(7.3, "in", x=-450, y=1300, r=-6)]
# Telefoon 2 (wie had wat)
tr["p2"] = [K(0, x=1600, y=1300, r=8, o=1), K(6.8, x=1600, y=1300, r=8), K(7.6, "out", x=540, y=1290, r=0), K(10.2, x=540, y=1280),
            K(10.8, "in", x=-500, y=1300, r=-6)]
tr["p3"] = [K(0, x=1600, y=1300, r=8, o=1), K(10.3, x=1600, y=1300, r=8), K(11.1, "out", x=540, y=1290, r=0), K(13.6, x=540, y=1280),
            K(14.0, "in", x=540, y=1330, s=.9, o=0)]
for i, (k, dx, dy) in enumerate((("J", -380, 760), ("S", 380, 900), ("M", -370, 1180))):
    t0 = 8.0 + i * .35
    tr[f"d{k}"] = [K(0, x=540 + dx, y=dy, s=0, o=0), K(t0, x=540 + dx, y=dy, s=0, o=0), K(t0 + .45, "back", x=540 + dx, y=dy, s=1, o=1),
                   K(10.0, x=540 + dx, y=dy - 15, s=1, o=1), K(10.4, "in", x=540 + dx, y=dy - 30, s=.6, o=0)]
for i, (cid, y) in enumerate((("t1", 1060), ("t2", 1230))):
    t0 = 11.6 + i * .4
    tr[cid] = [K(0, x=540, y=y, s=.6, o=0), K(t0, x=540, y=y, s=.6, o=0), K(t0 + .45, "back", x=540, y=y, s=1, o=1),
               K(13.5, x=540, y=y - 10, s=1, o=1), K(13.9, "in", x=540, y=y - 30, s=.9, o=0)]
tr["pic"] = [K(0, x=540, y=2600, r=6, o=1), K(13.8, x=540, y=2600, r=6), K(14.7, "out", x=540, y=1160, r=-2), K(15.9, x=540, y=1150, r=-2),
             K(16.4, "in", x=540, y=1220, s=.85, o=0)]
end = 16.3
tr["e_icon"] = [K(0, x=540, y=720, s=.6, o=0), K(end, x=540, y=720, s=.6, o=0), K(end + .6, "back", x=540, y=720, s=1, o=1)]
tr["e_name"] = [K(0, x=540, y=1010, o=0), K(end + .3, x=540, y=1040, o=0), K(end + .9, "out", x=540, y=1010, o=1)]
tr["e_sub"] = [K(0, x=540, y=1130, o=0), K(end + .5, x=540, y=1160, o=0), K(end + 1.1, "out", x=540, y=1130, o=1)]
tr["e_url"] = [K(0, x=540, y=1240, o=0), K(end + .7, x=540, y=1270, o=0), K(end + 1.3, "out", x=540, y=1240, o=1)]
tr["e_badge"] = [K(0, x=540, y=1400, o=0), K(end + .9, x=540, y=1430, o=0), K(end + 1.5, "out", x=540, y=1400, o=1)]

hook = "window.HOOK=function(t){" + "".join(
    f"document.getElementById('cf{i}').style.transform='translateY('+(Math.sin(t*{sp:.2f}+{ph:.2f})*18-t*{sp*6:.1f})+'px)';"
    for i, (_, _, _, sp, ph) in enumerate(conf)) + "document.body.style.setProperty('--gx',(50+Math.sin(t/3)*20)+'%');};"
html = f"""<!doctype html><html lang="nl"><head><meta charset="utf-8"><style>{CSS}</style></head><body>{''.join(body)}
<script>const TR={json.dumps(tr)};const CAP={json.dumps(caps)};{ENGINE}
{hook}
document.fonts.ready.then(()=>{{setT(0);window.__ready=true;}});</script></body></html>"""
open(OUT + "/reel-splitr.html", "w").write(html)
json.dump({"splitr": T}, open(OUT + "/reels.json", "w"))
print("ok")
