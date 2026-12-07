#!/usr/bin/env python3
"""Bouwt website/ (index, privacy, support) en website/i18n.js uit strings.py.

Draai vanuit de repo-root:  python3 tools/website/build_site.py
Nederlands staat in de HTML (werkt zonder JavaScript); Frans en Engels
worden op basis van de taal van het toestel toegepast door app.js.
"""
import html
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(ROOT, "website")
sys.path.insert(0, HERE)
from strings import S  # noqa: E402

SUB = json.load(open(os.path.join(HERE, "subpages.json"), encoding="utf-8"))
HTML_KEYS = {"pvP6", "spContact"}  # bevatten een link

T = {"nl": {}, "fr": {}, "en": {}}
for k, (nl, fr, en) in S.items():
    T["nl"][k], T["fr"][k], T["en"][k] = nl, fr, en
for lang in ("nl", "fr", "en"):
    T[lang].update(SUB[lang])

LOGO = """<svg viewBox="0 0 512 512" aria-hidden="true"><rect width="512" height="512" rx="114" fill="var(--c-mint)"/><path fill="var(--c-green)" d="M126 108Q126 96 138 96H294Q306 96 306 108V380L296 368 286 380 276 368 266 380 256 368 246 380 236 368 226 380 216 368 206 380 196 368 186 380 176 368 166 380 156 368 146 380 136 368 126 380Z"/><g fill="var(--c-green-soft)"><rect x="150" y="128" width="96" height="11" rx="5.5"/><rect x="150" y="160" width="132" height="11" rx="5.5"/><rect x="150" y="192" width="74" height="11" rx="5.5"/><rect x="150" y="224" width="112" height="11" rx="5.5"/></g><rect x="150" y="266" width="132" height="14" rx="7" fill="var(--c-mint)"/><g stroke="var(--c-mint)" stroke-width="10"><circle cx="286" cy="372" r="46" fill="var(--c-white)"/><circle cx="340" cy="372" r="46" fill="var(--c-mint-2)"/><circle cx="394" cy="372" r="46" fill="var(--c-deep)"/></g></svg>"""

CHECK = '<svg class="ic-check" viewBox="0 0 24 24" aria-hidden="true"><path d="M5 12.5l4.5 4.5L19 7.5"/></svg>'
PHONE = '<svg class="ic" viewBox="0 0 24 24" aria-hidden="true"><rect x="6.5" y="2.5" width="11" height="19" rx="2.6"/><path d="M10.5 18.5h3"/></svg>'

HEAD = """<!doctype html>
<html lang="nl">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{title}</title>
<meta name="description" content="{desc}">
<link rel="canonical" href="https://splitr.lrvdlinden.app/{path}">
<link rel="alternate" hreflang="nl" href="https://splitr.lrvdlinden.app/{path}">
<link rel="alternate" hreflang="fr" href="https://splitr.lrvdlinden.app/{path}">
<link rel="alternate" hreflang="en" href="https://splitr.lrvdlinden.app/{path}">
<meta name="theme-color" content="#F3FAF6">
<meta property="og:type" content="website">
<meta property="og:site_name" content="Splitr">
<meta property="og:title" content="{title}">
<meta property="og:description" content="{desc}">
<meta property="og:url" content="https://splitr.lrvdlinden.app/{path}">
<meta property="og:image" content="https://splitr.lrvdlinden.app/assets/og-image.png">
<meta property="og:image:width" content="1200">
<meta property="og:image:height" content="630">
<meta property="og:locale" content="nl_NL">
<meta property="og:locale:alternate" content="fr_BE">
<meta property="og:locale:alternate" content="en_GB">
<meta name="twitter:card" content="summary_large_image">
<link rel="icon" href="{root}assets/favicon.png" type="image/png">
<link rel="apple-touch-icon" href="{root}assets/apple-touch-icon.png">
<link rel="preload" href="{root}fonts/inter.woff2" as="font" type="font/woff2" crossorigin>
<link rel="stylesheet" href="{root}styles.css">
{extra}</head>
<body>
<a class="skip" href="#main" data-i18n="skip">{{{{skip}}}}</a>
"""

TOPBAR = """<div class="topbar">
  <ul class="container topbar__list">
    <li>{check}<span data-i18n="tb1">{{{{tb1}}}}</span></li>
    <li>{check}<span data-i18n="tb2">{{{{tb2}}}}</span></li>
    <li>{check}<span data-i18n="tb3">{{{{tb3}}}}</span></li>
  </ul>
</div>
"""

NAV = """<header class="nav">
  <div class="container nav__bar">
    <a class="brand" href="{root}./">{logo}<span>Splitr</span></a>
    <nav class="nav__links" aria-label="{{{{navLabel}}}}" data-i18n-attr="aria-label:navLabel">
      <a href="{root}#functies" data-i18n="navFeatures">{{{{navFeatures}}}}</a>
      <a href="{root}#privacy" data-i18n="navPrivacy">{{{{navPrivacy}}}}</a>
      <a href="{root}#vragen" data-i18n="navFaq">{{{{navFaq}}}}</a>
      <a href="{root}support/" data-i18n="navSupport">{{{{navSupport}}}}</a>
    </nav>
    <div class="lang" role="group" aria-label="{{{{langLabel}}}}" data-i18n-attr="aria-label:langLabel">
      <button type="button" data-lang="nl" aria-pressed="true">NL</button>
      <button type="button" data-lang="fr" aria-pressed="false">FR</button>
      <button type="button" data-lang="en" aria-pressed="false">EN</button>
    </div>
  </div>
</header>
"""

FOOTER = """<footer class="footer">
  <div class="container footer__grid">
    <div class="footer__about">
      <a class="brand" href="{root}./">{logo}<span>Splitr</span></a>
      <p data-i18n="ftAbout">{{{{ftAbout}}}}</p>
    </div>
    <div>
      <p class="footer__head" data-i18n="ftApp">{{{{ftApp}}}}</p>
      <ul>
        <li><a href="{root}#functies" data-i18n="navFeatures">{{{{navFeatures}}}}</a></li>
        <li><a href="{root}#vragen" data-i18n="navFaq">{{{{navFaq}}}}</a></li>
      </ul>
    </div>
    <div>
      <p class="footer__head" data-i18n="ftHelp">{{{{ftHelp}}}}</p>
      <ul>
        <li><a href="{root}support/" data-i18n="navSupport">{{{{navSupport}}}}</a></li>
        <li><a href="{root}privacy/" data-i18n="navPrivacy">{{{{navPrivacy}}}}</a></li>
        <li><button type="button" class="linklike" data-cookie-open data-i18n="ftCookies">{{{{ftCookies}}}}</button></li>
      </ul>
    </div>
    <div>
      <p class="footer__head" data-i18n="ftMaker">{{{{ftMaker}}}}</p>
      <ul>
        <li><a href="https://lrvdlinden.app" data-i18n="ftMore">{{{{ftMore}}}}</a></li>
      </ul>
    </div>
  </div>
  <div class="container footer__legal">
    <p>© <span data-year>2026</span> Splitr. <span data-i18n="ftLegal">{{{{ftLegal}}}}</span></p>
  </div>
</footer>

<div class="cookie" role="dialog" aria-modal="false" aria-labelledby="ck-title" hidden>
  <p class="cookie__title" id="ck-title" data-i18n="ckTitle">{{{{ckTitle}}}}</p>
  <p class="cookie__text"><span data-i18n="ckText">{{{{ckText}}}}</span> <a href="{root}privacy/#cookies" data-i18n="ckMore">{{{{ckMore}}}}</a></p>
  <div class="cookie__actions">
    <button type="button" class="btn btn--dark" data-cookie="all" data-i18n="ckAccept">{{{{ckAccept}}}}</button>
    <button type="button" class="btn btn--quiet" data-cookie="necessary" data-i18n="ckNecessary">{{{{ckNecessary}}}}</button>
  </div>
</div>

<script src="{root}i18n.js" defer></script>
<script src="{root}app.js" defer></script>
</body>
</html>
"""

STORE = "https://apps.apple.com/nl/app/splitr-bon-delen/id6843274771?itscg=30200&amp;itsct=apps_box_badge&amp;mttnsubad=6843274771"
SOON = """<a class="store-badge" href="{store}" rel="noopener" aria-label="{{{{badgeAlt}}}}" data-i18n-attr="aria-label:badgeAlt"><img src="{{{{badgeSrc}}}}" data-i18n-attr="src:badgeSrc" alt="" width="246" height="82"></a>"""

ITEMS = [("Brood met dips", 675, [0, 1, 2]), ("Fles water 1L", 450, [0, 1, 2]),
         ("Pasta al tartufo", 1475, [0]), ("Coca-Cola", 250, [0]), ("Caesar salad", 1250, [1]),
         ("Ribeye 250g", 2125, [2]), ("Speciaalbier", 350, [2])]
PEOPLE = [("J", "p1", "phMe"), ("S", "p2", None), ("M", "p3", None)]


def euro(c):
    return f"€{c // 100},{c % 100:02d}"


def phone_items():
    rows = []
    for i, (name, cents, who) in enumerate(ITEMS):
        chips = "".join(
            f'<button type="button" class="pchip {cl}" aria-pressed="{"true" if j in who else "false"}" '
            f'data-person="{j}" aria-label="{ini}: {name}"><span>{ini}</span></button>'
            for j, (ini, cl, _) in enumerate(PEOPLE))
        rows.append(f'<li data-cents="{cents}"><span class="ph-item__name">{name}</span>'
                    f'<span class="ph-item__price" data-money="{cents}">{euro(cents)}</span>'
                    f'<span class="ph-item__who">{chips}</span></li>')
    return "\n            ".join(rows)


INDEX = """{head}{topbar}{nav}
<main id="main">

<section class="hero">
  <div class="container hero__grid">
    <div class="hero__text">
      <h1 data-i18n="heroTitle">{{{{heroTitle}}}}</h1>
      <ul class="checks">
        <li>{check}<span data-i18n="hb1">{{{{hb1}}}}</span></li>
        <li>{check}<span data-i18n="hb2">{{{{hb2}}}}</span></li>
        <li>{check}<span data-i18n="hb3">{{{{hb3}}}}</span></li>
        <li>{check}<span data-i18n="hb4">{{{{hb4}}}}</span></li>
      </ul>
      <div class="hero__actions">
        {soon}
        <a class="btn btn--outline" href="#functies" data-i18n="heroMore">{{{{heroMore}}}}</a>
      </div>
      <ul class="platforms">
        <li><b>iPhone</b> iOS 17+</li>
        <li><b>iPad</b> iPadOS 17+</li>
        <li><b>Apple Watch</b> watchOS 10+</li>
      </ul>
    </div>

    <div class="stage" data-slot="hero-screen" data-kind="product">
      <div class="stage__receipt float-a" aria-hidden="true">
        <p class="rc__shop">TRATTORIA BELLA</p>
        <p class="rc__line"><span>Pasta al tartufo</span><span>14,75</span></p>
        <p class="rc__line"><span>Caesar salad</span><span>12,50</span></p>
        <p class="rc__line"><span>Ribeye 250g</span><span>21,25</span></p>
        <p class="rc__line rc__line--total"><span>TOTAAL</span><span>65,75</span></p>
      </div>

      <div class="phone" id="demo">
        <div class="phone__screen">
          <div class="ph-bar">
            <span class="ph-bar__title" data-i18n="phTitle">{{{{phTitle}}}}</span>
            <span class="ph-bar__hint" data-i18n="phHint">{{{{phHint}}}}</span>
          </div>
          <ul class="ph-totals" aria-live="polite">
            <li><span class="badge p1" aria-hidden="true">J</span><span class="ph-totals__name" data-i18n="phMe">{{{{phMe}}}}</span><strong data-total="0">€23,40</strong></li>
            <li><span class="badge p2" aria-hidden="true">S</span><span class="ph-totals__name">Sanne</span><strong data-total="1">€18,10</strong></li>
            <li><span class="badge p3" aria-hidden="true">M</span><span class="ph-totals__name">Mark</span><strong data-total="2">€31,75</strong></li>
          </ul>
          <ul class="ph-items">
            {items}
          </ul>
          <div class="ph-foot">
            <span><span data-i18n="phTotal">{{{{phTotal}}}}</span> <b data-money="7325">€73,25</b></span>
            <span class="ph-foot__btn" data-i18n="phNext">{{{{phNext}}}}</span>
          </div>
        </div>
      </div>

      <p class="float-card float-card--tip float-b" aria-hidden="true"><b data-money="750">+€7,50</b><span data-i18n="fl1">{{{{fl1}}}}</span></p>
      <p class="float-card float-card--paid float-c" aria-hidden="true">{check}<span data-i18n="fl2">{{{{fl2}}}}</span></p>
    </div>
  </div>
</section>

<section class="features" id="functies" aria-labelledby="f-title">
  <div class="container">
    <div class="section-head">
      <h2 id="f-title" data-i18n="fTitle">{{{{fTitle}}}}</h2>
      <p class="lead" data-i18n="fLead">{{{{fLead}}}}</p>
    </div>
    <div class="bento">

      <article class="card span4" data-reveal>
        <div class="card__visual tint-mint">
          <div class="v-receipt">
            <p class="v-receipt__line"><span>Brood met dips</span><span>6,75</span></p>
            <p class="v-receipt__line"><span>Pasta al tartufo</span><span>14,75</span></p>
            <p class="v-receipt__line"><span>Caesar salad</span><span>12,50</span></p>
            <p class="v-receipt__line"><span>Ribeye 250g</span><span>21,25</span></p>
            <span class="v-receipt__scan" aria-hidden="true"></span>
          </div>
          <div class="v-sources">
            <span class="v-pill v-pill--on" data-i18n="v1a">{{{{v1a}}}}</span>
            <span class="v-pill" data-i18n="v1b">{{{{v1b}}}}</span>
            <span class="v-pill">PDF</span>
          </div>
        </div>
        <h3 data-i18n="c1t">{{{{c1t}}}}</h3>
        <p data-i18n="c1d">{{{{c1d}}}}</p>
      </article>

      <article class="card span2" data-reveal>
        <div class="card__visual tint-peach v-center">
          <p class="v-total" data-money="6575">€65,75</p>
          <p class="v-ok">{check}<span data-i18n="v2">{{{{v2}}}}</span></p>
        </div>
        <h3 data-i18n="c2t">{{{{c2t}}}}</h3>
        <p data-i18n="c2d">{{{{c2d}}}}</p>
      </article>

      <article class="card card--dark span2" data-reveal>
        <div class="card__visual v-center">
          <div class="v-chips">
            <span class="pchip p1 is-on"><span>J</span></span>
            <span class="pchip p2"><span>S</span></span>
            <span class="pchip p3 is-on"><span>M</span></span>
          </div>
        </div>
        <h3 data-i18n="c3t">{{{{c3t}}}}</h3>
        <p data-i18n="c3d">{{{{c3d}}}}</p>
      </article>

      <article class="card span4" data-reveal>
        <div class="card__visual tint-sky v-split">
          <p class="v-split__item"><span data-i18n="v4">{{{{v4}}}}</span><b data-money="675">€6,75</b></p>
          <div class="v-split__parts">
            <p><span class="badge p1">J</span><b data-money="225">€2,25</b></p>
            <p><span class="badge p2">S</span><b data-money="225">€2,25</b></p>
            <p><span class="badge p3">M</span><b data-money="225">€2,25</b></p>
          </div>
        </div>
        <h3 data-i18n="c4t">{{{{c4t}}}}</h3>
        <p data-i18n="c4d">{{{{c4d}}}}</p>
      </article>

      <article class="card span3" data-reveal>
        <div class="card__visual tint-mint v-tip">
          <div class="v-seg"><span data-i18n="v5a">{{{{v5a}}}}</span><span>10%</span><span class="is-on" data-i18n="v5c">{{{{v5c}}}}</span></div>
          <div class="v-bar" aria-hidden="true"><i class="p1" style="--w: 32"></i><i class="p2" style="--w: 24.7"></i><i class="p3" style="--w: 43.3"></i></div>
        </div>
        <h3 data-i18n="c5t">{{{{c5t}}}}</h3>
        <p data-i18n="c5d">{{{{c5d}}}}</p>
      </article>

      <article class="card span3" data-reveal>
        <div class="card__visual tint-rose v-chat">
          <p class="v-bubble"><span>Trattoria Bella</span><span data-i18n="v6a">{{{{v6a}}}}</span><span data-i18n="v6b">{{{{v6b}}}}</span></p>
        </div>
        <h3 data-i18n="c6t">{{{{c6t}}}}</h3>
        <p data-i18n="c6d">{{{{c6d}}}}</p>
      </article>

      <article class="card span4" data-reveal>
        <div class="card__visual tint-peach v-link">
          <p class="v-field"><span>tikkie.me/pay/…</span></p>
          <span class="v-btn" data-i18n="v7">{{{{v7}}}}</span>
        </div>
        <h3 data-i18n="c7t">{{{{c7t}}}}</h3>
        <p data-i18n="c7d">{{{{c7d}}}}</p>
      </article>

      <article class="card span2" data-reveal>
        <div class="card__visual tint-mint v-paid">
          <p><span class="badge p2">S</span><span>Sanne</span><span class="v-tick is-on">{check}</span></p>
          <p><span class="badge p3">M</span><span>Mark</span><span class="v-tick"></span></p>
        </div>
        <h3 data-i18n="c8t">{{{{c8t}}}}</h3>
        <p data-i18n="c8d">{{{{c8d}}}}</p>
      </article>

      <article class="card span3" data-reveal>
        <div class="card__visual tint-sky v-devices">
          <div class="v-watch"><div class="v-watch__face"><span class="v-watch__label" data-i18n="v9">{{{{v9}}}}</span><b data-money="3175">€31,75</b></div></div>
          <div class="v-widget"><span data-i18n="v9">{{{{v9}}}}</span><b data-money="4985">€49,85</b><span class="v-widget__row"><i class="badge p3">M</i><i class="badge p2">S</i></span></div>
        </div>
        <h3 data-i18n="c9t">{{{{c9t}}}}</h3>
        <p data-i18n="c9d">{{{{c9d}}}}</p>
      </article>

      <article class="card span3" data-reveal>
        <div class="card__visual tint-rose v-center">
          <div class="v-notif">
            <span class="v-notif__icon">{logo}</span>
            <span class="v-notif__body"><span class="v-notif__head"><b>Splitr</b><span data-i18n="v10c">{{{{v10c}}}}</span></span><b data-i18n="v10a">{{{{v10a}}}}</b><span data-i18n="v10b">{{{{v10b}}}}</span></span>
          </div>
        </div>
        <h3 data-i18n="c10t">{{{{c10t}}}}</h3>
        <p data-i18n="c10d">{{{{c10d}}}}</p>
      </article>

      <article class="card card--dark span2" data-reveal>
        <div class="card__visual v-center">
          <svg class="v-faceid" viewBox="0 0 48 48" aria-hidden="true"><path d="M4 14V9a5 5 0 0 1 5-5h5M34 4h5a5 5 0 0 1 5 5v5M44 34v5a5 5 0 0 1-5 5h-5M14 44H9a5 5 0 0 1-5-5v-5M16 17v4M32 17v4M24 17v9h-2M17 33c4 3 10 3 14 0"/></svg>
        </div>
        <h3 data-i18n="c11t">{{{{c11t}}}}</h3>
        <p data-i18n="c11d">{{{{c11d}}}}</p>
      </article>

      <article class="card span4" data-reveal>
        <div class="card__visual tint-mint v-history">
          <p class="v-search"><svg viewBox="0 0 24 24" aria-hidden="true"><circle cx="11" cy="11" r="6.5"/><path d="M16 16l4.5 4.5"/></svg><span data-i18n="v12">{{{{v12}}}}</span></p>
          <p class="v-row"><span><b>Trattoria Bella</b><small data-i18n="v12b">{{{{v12b}}}}</small></span><b data-money="7325">€73,25</b></p>
          <p class="v-row"><span><b>Pizzeria Da Vinci</b><small data-i18n="v12a">{{{{v12a}}}}</small></span><b data-money="5480">€54,80</b></p>
        </div>
        <h3 data-i18n="c12t">{{{{c12t}}}}</h3>
        <p data-i18n="c12d">{{{{c12d}}}}</p>
      </article>

      <article class="card span3" data-reveal>
        <div class="card__visual tint-sky v-center">
          <div class="v-cloud">
            <svg viewBox="0 0 24 24" aria-hidden="true"><rect x="7" y="2.5" width="10" height="19" rx="2.4"/></svg>
            <svg viewBox="0 0 24 24" aria-hidden="true"><rect x="3.5" y="3" width="17" height="18" rx="2.4"/></svg>
            <svg viewBox="0 0 24 24" aria-hidden="true"><rect x="6.5" y="6" width="11" height="12" rx="3.4"/><path d="M9 6l.6-3h4.8l.6 3M9 18l.6 3h4.8l.6-3"/></svg>
          </div>
        </div>
        <h3 data-i18n="c13t">{{{{c13t}}}}</h3>
        <p data-i18n="c13d">{{{{c13d}}}}</p>
      </article>

      <article class="card span3" data-reveal>
        <div class="card__visual tint-peach v-share">
          <div class="v-share__row">
            <span class="v-share__app">{logo}<small>Splitr</small></span>
            <span class="v-share__app v-share__app--plain"><i></i><small data-i18n="v14a">{{{{v14a}}}}</small></span>
            <span class="v-share__app v-share__app--plain"><i></i><small data-i18n="v14b">{{{{v14b}}}}</small></span>
          </div>
        </div>
        <h3 data-i18n="c14t">{{{{c14t}}}}</h3>
        <p data-i18n="c14d">{{{{c14d}}}}</p>
      </article>

    </div>
  </div>
</section>

<section class="compare" aria-labelledby="cmp-title">
  <div class="container">
    <div class="section-head">
      <h2 id="cmp-title" data-i18n="cmpTitle">{{{{cmpTitle}}}}</h2>
      <p class="lead" data-i18n="cmpLead">{{{{cmpLead}}}}</p>
    </div>
    <div class="compare__grid">
      <div class="compare__card compare__card--before" data-reveal>
        <p class="compare__label" data-i18n="beforeLabel">{{{{beforeLabel}}}}</p>
        <p class="compare__fig" data-money="2442">€24,42</p>
        <p data-i18n="beforeText">{{{{beforeText}}}}</p>
      </div>
      <div class="compare__card compare__card--after" data-reveal>
        <p class="compare__label" data-i18n="afterLabel">{{{{afterLabel}}}}</p>
        <p class="compare__fig" data-money="1810">€18,10</p>
        <p data-i18n="afterText">{{{{afterText}}}}</p>
      </div>
    </div>
  </div>
</section>

<section class="privacy-band" id="privacy" aria-labelledby="pvb-title">
  <div class="container">
    <h2 id="pvb-title" data-i18n="pvbTitle">{{{{pvbTitle}}}}</h2>
    <ul class="privacy-band__grid">
      <li data-reveal><h3 data-i18n="pb1t">{{{{pb1t}}}}</h3><p data-i18n="pb1d">{{{{pb1d}}}}</p></li>
      <li data-reveal><h3 data-i18n="pb2t">{{{{pb2t}}}}</h3><p data-i18n="pb2d">{{{{pb2d}}}}</p></li>
      <li data-reveal><h3 data-i18n="pb3t">{{{{pb3t}}}}</h3><p data-i18n="pb3d">{{{{pb3d}}}}</p></li>
    </ul>
    <a class="privacy-band__link" href="privacy/" data-i18n="pbLink">{{{{pbLink}}}}</a>
  </div>
</section>

<section class="faq" id="vragen" aria-labelledby="faq-title">
  <div class="container faq__grid">
    <h2 id="faq-title" data-i18n="faqTitle">{{{{faqTitle}}}}</h2>
    <div class="faq__list">
{faq}
    </div>
  </div>
</section>

<section class="cta" aria-labelledby="cta-title">
  <div class="container">
    <div class="cta__panel">
      <div class="cta__text">
        <h2 id="cta-title" data-i18n="ctaTitle">{{{{ctaTitle}}}}</h2>
        <p class="lead" data-i18n="ctaText">{{{{ctaText}}}}</p>
        {soon}
      </div>
      <div class="cta__icon" aria-hidden="true">{logo}</div>
    </div>
  </div>
</section>

</main>
{footer}"""

PRIVACY = """{head}{topbar}{nav}
<main id="main" class="container doc">
  <h1 data-i18n="pvTitle">{{{{pvTitle}}}}</h1>
  <p class="doc__date" data-i18n="pvDate">{{{{pvDate}}}}</p>
  <p data-i18n="pvIntro">{{{{pvIntro}}}}</p>
  <h2 data-i18n="pvH1">{{{{pvH1}}}}</h2><p data-i18n="pvP1">{{{{pvP1}}}}</p>
  <h2 data-i18n="pvH2">{{{{pvH2}}}}</h2><p data-i18n="pvP2">{{{{pvP2}}}}</p>
  <h2 data-i18n="pvH3">{{{{pvH3}}}}</h2><p data-i18n="pvP3">{{{{pvP3}}}}</p>
  <h2 data-i18n="pvH4">{{{{pvH4}}}}</h2><p data-i18n="pvP4">{{{{pvP4}}}}</p>
  <h2 data-i18n="pvH5">{{{{pvH5}}}}</h2><p data-i18n="pvP5">{{{{pvP5}}}}</p>
  <h2 id="cookies" data-i18n="pvH7">{{{{pvH7}}}}</h2><p data-i18n="pvP7">{{{{pvP7}}}}</p>
  <h2 data-i18n="pvH6">{{{{pvH6}}}}</h2><p data-i18n-html="pvP6">{{{{pvP6}}}}</p>
</main>
{footer}"""

SUPPORT = """{head}{topbar}{nav}
<main id="main" class="container doc">
  <h1 data-i18n="spTitle">{{{{spTitle}}}}</h1>
  <p data-i18n="spIntro">{{{{spIntro}}}}</p>
  <div class="faq__list">
{faq}
  </div>
  <h2 data-i18n="spContactH">{{{{spContactH}}}}</h2>
  <p data-i18n-html="spContact">{{{{spContact}}}}</p>
</main>
{footer}"""


def faq(prefix_q, prefix_a, n, indent="      "):
    return "\n".join(
        f'{indent}<details><summary data-i18n="{prefix_q}{i}">{{{{{prefix_q}{i}}}}}</summary>'
        f'<p data-i18n="{prefix_a}{i}">{{{{{prefix_a}{i}}}}}</p></details>' for i in range(1, n + 1))


def fill(tpl):
    def repl(m):
        key = m.group(1)
        val = T["nl"][key]
        return val if key in HTML_KEYS else html.escape(val, quote=True)
    return re.sub(r"\{\{(\w+)\}\}", repl, tpl)


def page(tpl, root, title, desc, path, extra="", **kw):
    parts = dict(
        head=HEAD.format(title=html.escape(title), desc=html.escape(desc), root=root, path=path, extra=extra),
        topbar=TOPBAR.format(check=CHECK),
        nav=NAV.format(root=root, logo=LOGO),
        footer=FOOTER.format(root=root, logo=LOGO),
        check=CHECK, logo=LOGO, soon=SOON.format(store=STORE), **kw)
    return fill(tpl.format(**parts))


JSONLD = """<script type="application/ld+json">
{"@context":"https://schema.org","@type":"SoftwareApplication","name":"Splitr: Bon delen","applicationCategory":"FinanceApplication","operatingSystem":"iOS 17, watchOS 10","description":"Scan de bon, tik aan wie wat had en deel het bericht met je Tikkie-link.","url":"https://splitr.lrvdlinden.app/","downloadUrl":"https://apps.apple.com/nl/app/splitr-bon-delen/id6843274771","installUrl":"https://apps.apple.com/nl/app/splitr-bon-delen/id6843274771","author":{"@type":"Person","name":"LRvdLinden","url":"https://lrvdlinden.app"},"offers":{"@type":"Offer","price":"0","priceCurrency":"EUR"}}
</script>
"""


def main():
    index = page(INDEX, "", "Splitr: de rekening eerlijk delen, tot op de cent",
                 "Scan de bon, tik aan wie wat had en deel het bericht met je Tikkie-link. Splitr verdeelt de rekening tot op de cent, voor iPhone en Apple Watch.",
                 "", extra=JSONLD, items=phone_items(), faq=faq("q", "a", 8))
    privacy = page(PRIVACY, "../", "Privacyverklaring | Splitr",
                   "Splitr verzamelt geen persoonsgegevens: geen account, geen server, geen tracking.", "privacy/")
    support = page(SUPPORT, "../", "Support | Splitr",
                   "Hulp bij Splitr: online bonnen toevoegen, Tikkie gebruiken, iCloud-sync en herinneringen.", "support/",
                   faq=faq("sq", "sa", 6, "    "))
    for name, content in [("index.html", index), ("privacy/index.html", privacy), ("support/index.html", support)]:
        left = re.findall(r"\{\{\w+\}\}", content)
        assert not left, (name, left)
        path = os.path.join(OUT, name)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        open(path, "w", encoding="utf-8").write(content)

    used = set()
    for name in ("index.html", "privacy/index.html", "support/index.html"):
        used |= set(re.findall(r'data-i18n(?:-html)?="(\w+)"', open(os.path.join(OUT, name)).read()))
        used |= set(k for k in re.findall(r'data-i18n-attr="[\w-]+:(\w+)"', open(os.path.join(OUT, name)).read()))
    missing = [k for k in used for l in ("fr", "en") if k not in T[l]]
    assert not missing, missing
    data = {l: {k: T[l][k] for k in sorted(used)} for l in ("fr", "en")}
    with open(os.path.join(OUT, "i18n.js"), "w", encoding="utf-8") as f:
        f.write("/* Gegenereerd door tools/website/build_site.py: Frans en Engels (Nederlands staat in de HTML). */\n")
        f.write("window.SPLITR_I18N = " + json.dumps(data, ensure_ascii=False, indent=1) + ";\n")
    print(f"site gebouwd: {len(used)} teksten in nl/fr/en")


if __name__ == "__main__":
    main()
