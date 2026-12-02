# Kachel

Kostenlose Widgets für iPhone und iPhone Duo. SwiftUI + WidgetKit, iOS 17+.

## Projekt

Das Xcode-Projekt wird mit [XcodeGen](https://github.com/yonaskolb/XcodeGen) aus `project.yml` erzeugt:

```sh
xcodegen generate
open Kachel.xcodeproj
```

| Ordner | Inhalt |
| --- | --- |
| `App/` | Die App: Widget-Galerie mit Live-Vorschau, Wallpapers, Einrichten (Zugriffe, Lizenzen) |
| `Widgets/` | Widget-Extension: Konfiguration (Stil/Ort), Timelines, Widget-Bundle |
| `Shared/` | Von App und Extension gemeinsam genutzt: Themes, Schriften, Zeittexte, Datenquellen, alle Widget-Views |
| `Resources/Wallpapers/` | 7 Motive × iPhone (1320×2868) + Duo (2853×2853), plus Thumbnails |

Die Wallpapers werden mit `../design/wallpapers.js` generiert (`../design/export.py`).

## Widgets

| Widget | Größen | Daten |
| --- | --- | --- |
| Tall Clock | S, M, L, XL, XL hoch | Uhrzeit (Timeline pro Minute) |
| Flip | S, M, L, XL, XL hoch | Uhrzeit, Ziffern animiert (`numericText`) |
| Dot Matrix | S, M, L, XL, XL hoch | Uhrzeit, Punkte = Minuten der Stunde |
| Wortuhr | S, M, L, XL, XL hoch | „Es ist kurz nach halb drei.“ |
| Bauhaus Analog | S, L, Sperrbildschirm | Uhrzeit |
| Monat | S, M, L | EventKit (Termine) |
| Wetter | S, M | Open-Meteo, Ort pro Widget |
| Erinnerungen | S, M, L | EventKit, abhaken per App Intent |
| Fortschritt | S, M, Sperrbildschirm (rund + rechteckig) | Tag/Woche/Monat/Jahr |

### Neue Varianten

| Gruppe | Widgets | Einstellung |
| --- | --- | --- |
| Transparent | Schwebend, Glas, Schablone, Kontur, Band | Wallpaper dahinter wählbar |
| Charaktere | Nixie, LCD, Orbit, Poster, Binär, Mond, Himmel, Zählwerk, Weltzeit, Lineal, Sanduhr | – |
| Mit Daten | Sonnenbogen (Ort), Countdown (Titel + Datum), Abfahrt (Kalender) | pro Widget |

Duo („Extragroß hoch“): Schwebend, Nixie, Sonnenbogen, Orbit, Poster, Abfahrt.

### Transparenz

Jedes Widget hat „Hintergrund: Standard / Transparent / Milchglas“ (die transparenten Varianten starten auf „Transparent“).
Technik: `Widgets/DescriptorHook.swift` setzt beim Melden der Widget-Beschreibungen an iOS den nicht öffentlichen
`preferredBackgroundStyle` (Wert 3) für alle Kachel-Widgets. iOS zeichnet dann statt der Standardfläche das Wallpaper
(Liquid Glass). **Nicht öffentliche API** – App-Review-Risiko. Abschaltbar in der App (Einrichten → System-Transparenz),
bei Fehlern fällt alles automatisch auf den eigenen Look zurück.

### Klar-Modus (iOS 26+)

Stellt der Nutzer den Homescreen auf „Klar“ (oder „Getönt“), entfernt iOS die Widget-Hintergründe und färbt alle Inhalte
einheitlich ein. Alle Widgets reagieren darauf über `kachelClear` (`Shared/ClearMode.swift`): deckende Flächen werden
durchscheinend, Schatten entfallen, Akzente sind `widgetAccentable`. `./render.sh` erzeugt dafür nachgeahmte Prüfbögen
(`sheet-clear-*.png`).

## Sprachen

Deutsch (Quelle) und Englisch. Texte: `tools/translations_en.json` → `python3 tools/build_strings.py` erzeugt
`Shared/Localizable.xcstrings` und listet fehlende Übersetzungen. Datum, Wochenbeginn und 12/24 h folgen den Systemeinstellungen.
Englisch testen: `LANG_ARGS="-AppleLanguages (en) -AppleLocale en_US" ./render.sh out`.

Jedes klassische Widget hat 5 Stile (Dusk, Aurora, Paper, Bauhaus, Phosphor), auswählbar über „Widget bearbeiten“.
XL und XL hoch (`systemExtraLargePortrait`, ab iOS 27) sind für den Widget-Screen des iPhone Duo gedacht.

## Prüfen ohne Homescreen

```sh
./render.sh snapshots   # baut, startet im Duo-Simulator und rendert alle Widgets je Stil als PNG
```

## Vor dem App-Store-Upload

- [x] Bundle-ID: `dev.sandbox-studios.kachel` (Widgets: `dev.sandbox-studios.kachel.widgets`)
- [x] `DEVELOPMENT_TEAM` eingetragen (5QAM4Z73EV)
- [ ] Open-Meteo: kostenlos für nicht-kommerzielle Nutzung. Eine Gratis-App ohne Werbung/Käufe sollte passen, kurz mit deren Bedingungen abgleichen. Attribution (CC BY 4.0) steht in „Einrichten“. Alternative: WeatherKit.
- [x] App-Store-Datenschutzangaben: „Keine Daten erfasst“ (kein Server, kein Tracking)
- [x] Screenshots für iPhone, iPad und iPhone Duo
- [x] Englische Lokalisierung
- [x] App Group `group.dev.sandbox-studios.kachel` (angelegt)
- [x] System-Transparenz (private API): in 1.0 standardmäßig aus, ab 1.1 standardmäßig an (in „Einrichten“ abschaltbar)

## TestFlight

Jeder Push auf `main` baut die App per GitHub Actions (`.github/workflows/testflight.yml`, Runner `xcode-27`) und lädt sie zu
TestFlight hoch. Signiert wird per Cloud Signing mit dem App Store Connect API-Schlüssel „Kachel GitHub Actions“
(Secrets `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8`). Die Build-Nummer ist die Laufnummer des Workflows.
Zur Prüfung einreichen bleibt ein manueller Schritt in App Store Connect.

## Lizenzen

Schriften: Big Shoulders Display, Doto, Instrument Serif, JetBrains Mono, Space Grotesk, alle SIL Open Font License 1.1 (Lizenztexte in `Shared/Fonts/`, in der App unter „Einrichten → Schriften & Lizenzen“).
