# Splitr: Bon delen — app-informatie (App Store Connect)

Versie 1.0.0 (build 4). Pakket alleen in het Nederlands (nl-NL), op verzoek van Léon.

## General Information
- **Bundle ID:** app.lrvdlinden.splitr
- **SKU:** app.lrvdlinden.splitr
- **Apple ID:** TODO (staat in App Store Connect)
- **Primary Language:** Dutch
- **Talen in de app:** Nederlands, Engels, Frans (store-pagina alleen nl-NL)
- **Category:** Finance (primair), Food & Drink (secundair). Reden: de app verdeelt rekeningen en houdt betalingen bij; de context is uit eten.
- **Content Rights:** de app toont geen inhoud van derden. Tikkie en de bankapps worden alleen bij naam genoemd en geopend; er is geen koppeling.
- **License Agreement:** Apple Standard EULA
- **Platforms:** iPhone, iPad, Apple Watch (met widget en delen-extensie)

## Age Rating
Alle vragen "None" / "No": geen geweld, seks, grof taalgebruik, gokken, medische informatie, onbeperkte webtoegang of gebruikerscontent die met anderen gedeeld wordt binnen de app. Resultaat: **4+**.

## App Privacy
**Data Not Collected.**
- Geen account, geen eigen server, geen analyse- of crash-SDK, geen reclame, geen tracking (geen ATT).
- Bonnen, namen en betaalstatus staan in de privé-CloudKit-database van de gebruiker (iCloud); de ontwikkelaar kan er niet bij. Volgens Apple telt dit niet als verzamelen.
- Tekstherkenning van bonnen gebeurt op het toestel (Vision).
- Klembord: na "Maak Tikkie" alleen controle óf er een link staat (detectPatterns, zonder vraag); lezen pas na de systeem-Plakknop.
- Required-reason API's in `PrivacyInfo.xcprivacy`: UserDefaults (CA92.1; widget/extensie 1C8F.1).

## App Accessibility (per toestel: iPhone, iPad, Apple Watch)
| Functie | Claim |
|---|---|
| VoiceOver | Ja (labels op knoppen en afvinkrondjes) |
| Larger Text | Ja (systeemlettertypen met Dynamic Type) |
| Dark Interface | Ja (Automatisch/Licht/Donker) |
| Differentiate Without Color Alone | Ja (status staat ook als tekst: "Heeft betaald", "Moet jou nog betalen") |
| Sufficient Contrast | Niet geclaimd (niet gemeten) |
| Reduced Motion | Niet geclaimd |
| Voice Control | Niet geclaimd (niet getest) |
| Captions / Audio Descriptions | Niet van toepassing |

## URL's
- Support: https://splitr.lrvdlinden.app/support
- Marketing: https://splitr.lrvdlinden.app
- Privacy: https://splitr.lrvdlinden.app/privacy

## App Review
Zie `metadata/review_information/notes.txt` (Engels, voor App Store Connect) en `notes-nl.txt` (Nederlandse kopie, niet uploaden). Geen demo-account nodig. Contactgegevens: TODO.
