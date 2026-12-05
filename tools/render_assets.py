#!/usr/bin/env python3
"""Rendert de Splitr-iconen en het launch-logo naar de asset catalogs.

Bron: icoon 4C (licht) en 4B (donker) uit het ontwerpcanvas.
Vereist: rsvg-convert en Pillow.  Draai: python3 tools/render_assets.py
"""
import json
import os
import subprocess
import tempfile

from PIL import Image, ImageOps

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DESIGN = os.path.join(ROOT, "Design")

RECEIPT = ("M126 108 Q126 96 138 96 H294 Q306 96 306 108 V380 L296 368 L286 380 L276 368 L266 380 "
           "L256 368 L246 380 L236 368 L226 380 L216 368 L206 380 L196 368 L186 380 L176 368 L166 380 "
           "L156 368 L146 380 L136 368 L126 380 Z")


def graphic(bg, paper, lines, total, c1, c2, c3, ring):
    return f"""
  <path d="{RECEIPT}" fill="{paper}"/>
  <g fill="{lines}">
    <rect x="150" y="128" width="96" height="11" rx="5.5"/>
    <rect x="150" y="160" width="132" height="11" rx="5.5"/>
    <rect x="150" y="192" width="74" height="11" rx="5.5"/>
    <rect x="150" y="224" width="112" height="11" rx="5.5"/>
  </g>
  <rect x="150" y="266" width="132" height="14" rx="7" fill="{total}"/>
  <circle cx="286" cy="372" r="46" fill="{c1}" stroke="{ring}" stroke-width="10"/>
  <circle cx="340" cy="372" r="46" fill="{c2}" stroke="{ring}" stroke-width="10"/>
  <circle cx="394" cy="372" r="46" fill="{c3}" stroke="{ring}" stroke-width="10"/>"""


LIGHT = dict(bg="#E2F5EE", paper="#0F7A5C", lines="#4FA889", total="#E2F5EE",
             c1="#FFFFFF", c2="#8FDDBF", c3="#0B4D3B", ring="#E2F5EE")
DARK = dict(bg="#0F7A5C", paper="#FFFFFF", lines="#D3E6DE", total="#0F7A5C",
            c1="#0B4D3B", c2="#8FDDBF", c3="#E2F5EE", ring="#0F7A5C")
DARK_ON_DEEP = dict(bg="#0E2A22", paper="#E2F5EE", lines="#B5DCCB", total="#0E2A22",
                    c1="#1F9B74", c2="#8FDDBF", c3="#FFFFFF", ring="#0E2A22")
TINTED = dict(bg="#000000", paper="#FFFFFF", lines="#A6A6A6", total="#000000",
              c1="#5A5A5A", c2="#A6A6A6", c3="#FFFFFF", ring="#000000")


def icon_svg(p):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="0 0 512 512">'
            f'<rect width="512" height="512" fill="{p["bg"]}"/>{graphic(**p)}</svg>')


def logo_svg(p):
    # Alleen de tekening, transparant, strak bijgesneden.
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="334" height="318" viewBox="116 86 334 318">'
            f'{graphic(**p)}</svg>')


def render(svg, out, w, h=None):
    h = h or w
    with tempfile.NamedTemporaryFile("w", suffix=".svg", delete=False) as f:
        f.write(svg)
        src = f.name
    subprocess.run(["rsvg-convert", "-w", str(w), "-h", str(h), "-o", out, src], check=True)
    os.unlink(src)


def flatten(path):
    """App Store-iconen mogen geen alfakanaal hebben."""
    im = Image.open(path).convert("RGB")
    im.save(path)


def write_json(folder, data):
    os.makedirs(folder, exist_ok=True)
    with open(os.path.join(folder, "Contents.json"), "w") as f:
        json.dump(data, f, indent=2)
        f.write("\n")


INFO = {"author": "xcode", "version": 1}


def color(r_light, r_dark):
    def comp(hexs):
        h = hexs.lstrip("#")
        return {"color-space": "srgb", "components": {
            "red": f"0x{h[0:2]}", "green": f"0x{h[2:4]}", "blue": f"0x{h[4:6]}", "alpha": "1.000"}}
    return {"colors": [
        {"idiom": "universal", "color": comp(r_light)},
        {"idiom": "universal", "appearances": [{"appearance": "luminosity", "value": "dark"}],
         "color": comp(r_dark)},
    ], "info": INFO}


def main():
    os.makedirs(DESIGN, exist_ok=True)
    for name, p in [("icon-light", LIGHT), ("icon-dark", DARK), ("icon-tinted", TINTED)]:
        with open(os.path.join(DESIGN, name + ".svg"), "w") as f:
            f.write(icon_svg(p))

    # ---------- iOS app ----------
    app = os.path.join(ROOT, "Splitr", "Assets.xcassets")
    write_json(app, {"info": INFO})
    icon = os.path.join(app, "AppIcon.appiconset")
    write_json(icon, {"images": [
        {"filename": "AppIcon-Light.png", "idiom": "universal", "platform": "ios", "size": "1024x1024"},
        {"appearances": [{"appearance": "luminosity", "value": "dark"}],
         "filename": "AppIcon-Dark.png", "idiom": "universal", "platform": "ios", "size": "1024x1024"},
        {"appearances": [{"appearance": "luminosity", "value": "tinted"}],
         "filename": "AppIcon-Tinted.png", "idiom": "universal", "platform": "ios", "size": "1024x1024"},
    ], "info": INFO})
    for fn, p in [("AppIcon-Light.png", LIGHT), ("AppIcon-Dark.png", DARK), ("AppIcon-Tinted.png", TINTED)]:
        out = os.path.join(icon, fn)
        render(icon_svg(p), out, 1024)
        flatten(out)
    tinted = os.path.join(icon, "AppIcon-Tinted.png")
    ImageOps.grayscale(Image.open(tinted)).convert("RGB").save(tinted)

    disp = os.path.join(app, "AppIconDisplay.imageset")
    write_json(disp, {"images": [
        {"filename": "AppIconDisplay-Light.png", "idiom": "universal"},
        {"appearances": [{"appearance": "luminosity", "value": "dark"}],
         "filename": "AppIconDisplay-Dark.png", "idiom": "universal"},
    ], "info": INFO})
    render(icon_svg(LIGHT), os.path.join(disp, "AppIconDisplay-Light.png"), 512)
    render(icon_svg(DARK), os.path.join(disp, "AppIconDisplay-Dark.png"), 512)

    logo = os.path.join(app, "LaunchLogo.imageset")
    images = []
    for scale in (2, 3):
        for mode, p in [("Light", LIGHT), ("Dark", DARK)]:
            fn = f"LaunchLogo-{mode}@{scale}x.png"
            render(logo_svg(p), os.path.join(logo, fn) if os.path.isdir(logo) else _mk(logo, fn),
                   int(120 * scale * 334 / 318), 120 * scale)
            entry = {"filename": fn, "idiom": "universal", "scale": f"{scale}x"}
            if mode == "Dark":
                entry["appearances"] = [{"appearance": "luminosity", "value": "dark"}]
            images.append(entry)
    write_json(logo, {"images": images, "info": INFO})

    write_json(os.path.join(app, "AccentColor.colorset"), color("#0F7A5C", "#3FBF94"))
    write_json(os.path.join(app, "LaunchBackground.colorset"), color("#E2F5EE", "#0F7A5C"))
    write_json(os.path.join(app, "BrandMint.colorset"), color("#E2F5EE", "#123B30"))
    write_json(os.path.join(app, "BrandInk.colorset"), color("#0B4D3B", "#E2F5EE"))

    # ---------- Watch ----------
    watch = os.path.join(ROOT, "SplitrWatch", "Assets.xcassets")
    write_json(watch, {"info": INFO})
    wicon = os.path.join(watch, "AppIcon.appiconset")
    write_json(wicon, {"images": [
        {"filename": "AppIcon-Watch.png", "idiom": "universal", "platform": "watchos", "size": "1024x1024"},
    ], "info": INFO})
    render(icon_svg(DARK), os.path.join(wicon, "AppIcon-Watch.png"), 1024)
    flatten(os.path.join(wicon, "AppIcon-Watch.png"))
    write_json(os.path.join(watch, "AccentColor.colorset"), color("#3FBF94", "#3FBF94"))

    # ---------- Widget ----------
    widget = os.path.join(ROOT, "SplitrWidget", "Assets.xcassets")
    write_json(widget, {"info": INFO})
    write_json(os.path.join(widget, "AccentColor.colorset"), color("#0F7A5C", "#3FBF94"))
    write_json(os.path.join(widget, "WidgetBackground.colorset"), color("#E2F5EE", "#0E2A22"))
    mark = os.path.join(widget, "WidgetMark.imageset")
    os.makedirs(mark, exist_ok=True)
    render(logo_svg(LIGHT), os.path.join(mark, "WidgetMark-Light@3x.png"), 50, 48)
    render(logo_svg(DARK_ON_DEEP), os.path.join(mark, "WidgetMark-Dark@3x.png"), 50, 48)
    write_json(mark, {"images": [
        {"filename": "WidgetMark-Light@3x.png", "idiom": "universal", "scale": "3x"},
        {"appearances": [{"appearance": "luminosity", "value": "dark"}],
         "filename": "WidgetMark-Dark@3x.png", "idiom": "universal", "scale": "3x"},
    ], "info": INFO})
    print("Assets gerenderd")


def _mk(folder, fn):
    os.makedirs(folder, exist_ok=True)
    return os.path.join(folder, fn)


if __name__ == "__main__":
    main()
