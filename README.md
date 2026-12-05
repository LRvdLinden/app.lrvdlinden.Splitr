# Splitr

**Eerlijk delen, zonder gedoe.** Scan of upload een kassabon, tik aan wie wat had en deel een kant-en-klaar bericht met je Tikkie- of betaallink. Voor Nederland en België.

- App Store-naam: **Splitr: Bon delen** (onder het icoon: Splitr)
- Versie **1.0.0 (build 4)**
- Bundle ID `app.lrvdlinden.splitr` · Team `EU3UY476T6`
- iPhone en iPad (iOS 17+), Apple Watch (watchOS 10+), widget en delen-extensie
- Talen: Nederlands, Engels en Frans
- Website: https://splitr.lrvdlinden.app

## Functies

- **Bon toevoegen**: scannen met de camera (VisionKit), uit Foto's, als bestand of PDF (online bonnen), of handmatig. Alles wordt op het toestel gelezen (Vision-OCR en de tekstlaag van een PDF); er gaat niets naar een server.
- **Controleren**: herkende regels aanpassen, toevoegen of verwijderen, met een controle op het totaal van de bon.
- **Personen**: jezelf plus de rest van de groep, met namen van eerdere bonnen als snelle keuze.
- **Wie had wat**: per regel de initialen aantikken; gedeelde regels worden gelijk verdeeld. Fooi: geen, 5–20% of het afgerekende totaal, verdeeld naar verhouding. Alles in hele centen, de som klopt altijd.
- **Delen**: groepsbericht met bedragen per persoon en je betaallink; kopiëren, WhatsApp of het deelmenu; "Open Tikkie" kopieert de bedragen.
- **Bijhouden**: per persoon afvinken wie betaald heeft, lokale herinneringen, geschiedenis met zoeken.
- **Apple Watch**: openstaande bedragen zien en afvinken.
- **Widget**: "Nog te ontvangen" met wie nog moet betalen.
- **Delen-extensie**: een PDF of foto van een bon vanuit Mail, Safari of Bestanden naar Splitr sturen.
- **iCloud-sync** (SwiftData + CloudKit), geen account. Optioneel vergrendelen met Face ID.

### Over Tikkie

De officiële Tikkie-API is alleen voor zakelijke klanten met een Tikkie Business-contract; gebruik tussen consumenten en betaalverzoeken namens anderen zijn uitgesloten. Splitr maakt daarom zelf geen Tikkies: je plakt je eigen Tikkie- of betaalverzoeklink, die in het bericht komt.

## Projectopbouw

| Map | Target |
|---|---|
| `Splitr/` | iPhone/iPad-app |
| `Shared/` | gedeeld: datamodel, rekenwerk, opslag, kleuren, String Catalog |
| `SplitrWatch/` | Apple Watch-app (`.watchkitapp`) |
| `SplitrWidget/` | widget (`.widget`) |
| `SplitrShare/` | delen-extensie (`.share`) |
| `Config/` | Info.plist-aanvullingen en entitlements |
| `Design/` | bron-SVG's van de iconen |
| `website/` | website splitr.lrvdlinden.app (statisch: HTML, CSS, JS; NL/FR/EN) |
| `tools/` | scripts om project, assets en vertalingen te genereren |

Capabilities: iCloud (CloudKit, container `iCloud.app.lrvdlinden.splitr`), Push Notifications (voor CloudKit-sync), App Group `group.app.lrvdlinden.splitr`.

### Scripts

```sh
python3 tools/generate_xcodeproj.py   # Splitr.xcodeproj opnieuw opbouwen
python3 tools/render_assets.py        # iconen, launch-logo en kleuren (rsvg-convert + Pillow)
python3 tools/build_strings.py        # String Catalogs (en/nl/fr) + controle op ontbrekende vertalingen
```

Het project gebruikt gesynchroniseerde mappen (Xcode 16+): nieuwe bestanden in een map horen automatisch bij het juiste target.

---

## Website

`website/` is de complete site voor https://splitr.lrvdlinden.app: home, `privacy/` en `support/` (waar de app naar linkt), in het Nederlands, Frans en Engels. De site opent altijd in de taal van het toestel; een eigen keuze geldt alleen voor dat bezoek. Cookiebanner zonder tracking; lettertypen (Inter, IBM Plex Mono, OFL) staan in `website/fonts/`. Teksten en pagina's worden gebouwd met `python3 tools/website/build_site.py` (teksten in `tools/website/strings.py`). Upload de inhoud van `website/` naar de webroot van het subdomein.

Gemaakt door [LRvdLinden](https://lrvdlinden.app).
