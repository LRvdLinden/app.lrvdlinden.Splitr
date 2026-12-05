# Splitr: Bon delen — App Store-pakket

Versie 1.0.0 (build 4), gemaakt op 5 december 2026.

## Taal
Alles alleen in **nl-NL**, op verzoek van Léon ("enkel in NL"). De app zelf ondersteunt ook Engels en Frans; er zijn bewust geen en-US-teksten of -afbeeldingen. Zonder en-US-pagina toont de App Store de Nederlandse pagina. De review-notities zijn in het Engels (voor Apple), met een Nederlandse kopie.

## Inhoud
- `screenshots/nl-NL/` — 8 per toestel: iPhone 6,3" (1206×2622), iPhone 6,1" (1179×2556), iPad 13" (2064×2752), iPad 12,9" (2048×2732). Nr. 08 (`08_apple-watch_*`) toont de iPhone naast een Apple Watch Ultra 3 ("Ook op je Apple Watch").
- `screenshots/nl-NL/watch/` — Apple Watch, 5 schermen zonder rand in 422×514, 416×496 en 410×502: 01 nog te ontvangen, 02 bon openen, 03 afvinken, 04 alles betaald, 05 lege staat ("Iedereen heeft betaald").
  1. Dashboard, 2. Bon scannen, 3. Wie had wat, 4. Tikkie per persoon, 5. Per persoon met herinnering, 6. Betaalapp kiezen, 7. Bonnen verwijderen.
- `marketing/nl-NL/` — header 5244×2950 en 3840×1646; zoekresultaten 5244×2950, 3840×2560 en 1920×1280.
- `metadata/` — naam, ondertitel, promotietekst, beschrijving, trefwoorden, Wat is nieuw, URL's, categorie, copyright, privacyverklaring, review-notities.
- `app-info.md` — categorie, leeftijd, privacylabel, toegankelijkheid.
- `bron/` (alleen in de zip) — de generator: `screens.py` (nagebouwde schermen), `compose.py`, `render.py`, `write_texts.py`.

## Let op
- De schermen zijn **nagebouwd in HTML** op basis van de SwiftUI-code en de Nederlandse teksten uit de String Catalog, geen simulatoropnames. Namen en bedragen zijn fictief.
- Alle PNG's zijn RGB zonder alfakanaal.

## Upload-checklist
1. Teksten uit `metadata/nl-NL/` in App Store Connect plakken (Nederlands).
2. Screenshots per toestelmaat uploaden (iPhone 6,9"/6,5" mag Apple afleiden van 6,3"/6,1").
3. Privacylabel: "Data Not Collected".
4. Review-notities uit `notes.txt`; contactgegevens invullen (TODO).
