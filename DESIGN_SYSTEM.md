# Zack – Design System (Grundlage)

> Grundlagendokument für die visuelle Sprache von Zack und für die Pflege aller
> Design-Elemente als zentrale, mit Metadaten versehene Tokens in Flutter.
> Designrichtung: "Bloom" – warme Neutralbasis mit lebensfroher grüner Akzentfarbe.
> Dieses Dokument beschreibt Werte und Struktur. Es enthält bewusst keinen Code,
> sondern dient als Vorlage für die spätere Umsetzung.

---

## 1. Token-Prinzipien

Alle Design-Elemente werden als **Tokens** verwaltet, nicht direkt in einzelnen
Widgets hartkodiert. Ein Token ist ein benannter, dokumentierter Design-Wert.

Es gibt zwei Ebenen:

- **Primitive Tokens** sind die Rohwerte (ein konkretes Grün, eine konkrete Zahl). Sie tragen keine Bedeutung, nur einen Wert.
- **Semantische Tokens** beschreiben eine Rolle (z.B. "Akzent für Aktionen", "Text primär") und verweisen auf ein primitives Token. In der App werden möglichst nur semantische Tokens verwendet, weil sich so Hell-/Dunkelmodus und spätere Anpassungen an einer Stelle steuern lassen.

Namenskonvention: Punkt-Notation, klein geschrieben, von allgemein nach speziell.
Beispiele: `color.accent.action`, `type.body.m`, `space.4`, `radius.l`, `icon.calendar`.

Jeder Token trägt Metadaten (siehe Abschnitt 11): mindestens `id`, `name`, `typ`,
`gruppe`, `wert` (hell), bei Farben zusätzlich `wert.dunkel`, sowie `beschreibung`
und optional `referenz` (auf welches Primitive ein semantischer Token zeigt) und `status`.

## 2. Farben

### 2.1 Farbphilosophie

Die Basis ist bewusst warm und zurückhaltend, damit die Fotos im Vordergrund stehen.
Grün ist der einzige tragende Akzent und steht für Lebensfreude, Wachstum und Frische.
Ein sparsamer Sonnen-Ton wird nur für kleine Freudenmomente eingesetzt (z.B. die
Bestätigung "pünktlich"). Verpasste Tage werden neutral und nicht in Alarmrot
dargestellt, passend zur Entscheidung gegen Streak-Druck.

Faustregel: viel Neutral, ein Akzent, Grün niemals als Fläche überdosieren.

### 2.2 Primitive Farben (Beispielwerte)

| id | name | Beispiel-Hex |
|----|------|--------------|
| color.base.cream | Creme | #F7F4EA |
| color.base.white | Weiß | #FFFFFF |
| color.base.ink | Tinte (warmes Grünschwarz) | #1E2A1E |
| color.base.olive | Olivgrau | #6E7468 |
| color.base.greenHero | Hero-Grün | #2FA75A |
| color.base.greenFresh | Frischgrün | #38C46B |
| color.base.greenBright | Helles Grün (Dark Mode) | #5CD587 |
| color.base.greenDeep | Tiefgrün (Text auf Grün) | #0F3D22 |
| color.base.sun | Sonnen-Ton (Apricot) | #F4A93B |
| color.base.clay | Warmes Rotbraun (Fehler) | #CE4B2E |
| color.base.darkBg | Dunkler Grund | #13160F |
| color.base.darkSurface | Dunkle Fläche | #1C2016 |
| color.base.darkText | Heller Text | #EEF1E6 |
| color.base.darkMuted | Gedämpft (Dark Mode) | #9AA08C |

### 2.3 Semantische Farben (Rollen, hell / dunkel)

| id | name | hell | dunkel | Verwendung |
|----|------|------|--------|------------|
| color.bg.canvas | App-Hintergrund | #F7F4EA | #13160F | Grundfläche aller Screens |
| color.bg.surface | Fläche | #FFFFFF | #1C2016 | Karten, Sheets, erhöhte Elemente |
| color.bg.surfaceAlt | Fläche dezent | #F1ECDF | #232818 | abgesetzte Bereiche, Hintergrund von Chips |
| color.text.primary | Text primär | #1E2A1E | #EEF1E6 | Überschriften, Haupttext |
| color.text.secondary | Text sekundär | #6E7468 | #9AA08C | Beschreibungen, Labels |
| color.text.tertiary | Text dezent | #9A9E90 | #6E7464 | Hinweise, Platzhalter |
| color.accent.primary | Akzent | #2FA75A | #38C46B | Marke, aktive Zustände, Flächenakzent |
| color.accent.action | Aktionsakzent | #38C46B | #5CD587 | Auslöser, primäre Buttons |
| color.accent.celebrate | Freuden-Akzent | #F4A93B | #F4A93B | "pünktlich"-Moment, kleine Belohnungen |
| color.on.accent | Text/Icon auf Akzent | #0F3D22 | #0F3D22 | Beschriftung auf grünen Flächen |
| color.border.subtle | Rahmen dezent | #E7E1D2 | #2A2E22 | Standardrahmen, Trennlinien |
| color.border.strong | Rahmen betont | #D8D0BE | #353A2B | Hover, Fokus, Hervorhebung |
| color.state.success | Erfolg | #2FA75A | #38C46B | bestätigte Aktionen |
| color.state.warning | Warnung | #E8932A | #F4A93B | Hinweise, fehlende Berechtigungen |
| color.state.error | Fehler | #CE4B2E | #E2674A | Fehlermeldungen, Löschen |
| color.state.missed | Verpasst | #B9B3A4 | #4A4F3F | verpasste Tage (neutral, nicht alarmierend) |

Hinweis: Rahmenfarben dürfen alternativ als halbtransparente Tinte definiert werden
(z.B. Tinte mit 10 bis 15 Prozent Deckkraft), die obigen Hex-Werte sind die solide Entsprechung.

## 3. Typografie

### 3.1 Schriftfamilien

| id | name | Schrift | Lizenz | Verwendung |
|----|------|---------|--------|------------|
| font.display | Display-Schrift | Fraunces | OFL (frei) | Überschriften, Datum, große Momente |
| font.text | Text-Schrift | Nunito Sans | OFL (frei) | Fließtext, UI, Labels |
| font.numeric | Ziffern | Nunito Sans, Tabellenziffern | OFL (frei) | Uhrzeiten, Pünktlichkeit, Zahlen |

Fraunces bringt Wärme und Charakter (statt technischer Nüchternheit), Nunito Sans ist
rund, freundlich und sehr gut lesbar. Auf eine separate Monospace wird bewusst
verzichtet, weil sie zu sehr nach Terminal aussieht. Zeitstempel nutzen stattdessen
Nunito Sans mit Tabellenziffern, damit Zahlen sauber untereinander stehen.

### 3.2 Schriftschnitte

| id | name | Gewicht |
|----|------|---------|
| weight.regular | Regular | 400 |
| weight.medium | Medium | 500 |
| weight.semibold | Semibold | 600 |

Sparsam einsetzen: in der Regel Regular für Text, Medium/Semibold für Hervorhebungen
und Überschriften. Keine schwereren Schnitte.

### 3.3 Typo-Skala

| id | name | Schrift | Größe | Gewicht | Zeilenhöhe | Verwendung |
|----|------|---------|-------|---------|------------|------------|
| type.display.l | Display groß | Fraunces | 40 | 500 | 44 | Datum auf Detailseite, Hero |
| type.display.m | Display mittel | Fraunces | 30 | 500 | 36 | große Titel |
| type.title.l | Titel groß | Fraunces | 22 | 500 | 28 | Screen-Titel |
| type.title.m | Titel mittel | Nunito Sans | 18 | 600 | 24 | Abschnittsüberschriften |
| type.body.l | Fließtext groß | Nunito Sans | 16 | 400 | 26 | Notizen, längerer Text |
| type.body.m | Fließtext mittel | Nunito Sans | 14 | 400 | 22 | Standardtext, Beschreibungen |
| type.label | Label | Nunito Sans | 13 | 600 | 18 | Buttons, Tabs, Chips |
| type.caption | Bildunterschrift | Nunito Sans | 12 | 500 | 16 | Metadaten, Hilfetexte |
| type.timestamp | Zeitstempel | Nunito Sans (tabular) | 13 | 500 | 18 | Uhrzeit, Verspätung |

## 4. Abstände (Spacing)

Basis ist ein 4-Punkt-Raster. Alle Abstände sind Vielfache davon.

| id | name | Wert | Verwendung |
|----|------|------|------------|
| space.0 | kein Abstand | 0 | aneinanderliegende Elemente |
| space.1 | winzig | 4 | feine Trennung, Icon-zu-Text |
| space.2 | klein | 8 | innerhalb kompakter Komponenten |
| space.3 | mittel | 12 | Listenabstände, Standardlücke |
| space.4 | standard | 16 | Standard-Innenabstand, Bildschirmrand |
| space.5 | groß | 24 | Abstand zwischen Abschnitten |
| space.6 | sehr groß | 32 | luftige Trennung |
| space.7 | xl | 48 | große Leerräume, Onboarding |
| space.8 | xxl | 64 | Hero-Bereiche |

## 5. Standard-Margins und Paddings

Abgeleitet aus der Spacing-Skala, als benannte Layout-Defaults.

| id | name | Wert | Verwendung |
|----|------|------|------------|
| layout.screenPaddingX | Bildschirmrand horizontal | 16 | linker/rechter Rand aller Screens |
| layout.screenPaddingTop | Bildschirmrand oben | 12 | oberer Inhaltsabstand |
| layout.cardPadding | Karten-Innenabstand | 16 | Standard in Karten |
| layout.cardPaddingCompact | Karten-Innenabstand kompakt | 12 | dichte Karten, Chips |
| layout.listGap | Listenabstand | 12 | Abstand zwischen Listeneinträgen |
| layout.sectionGap | Abschnittsabstand | 24 | Abstand zwischen Abschnitten |
| layout.calendarCellGap | Kalender-Kachelabstand | 6 | Lücke zwischen Kalender-Thumbnails |
| layout.inlineGap | Inline-Abstand | 8 | Icon-zu-Label, Chip-Inhalte |

## 6. Radien und Formensprache

### 6.1 Formensprache (welche Formen zu bevorzugen sind)

Die Formensprache ist weich, rund und organisch, passend zur Lebensfreude-Richtung.
Leitlinien:

- Großzügige, abgerundete Ecken als Grundton. Keine scharfen 0-Grad-Ecken in der UI.
- Fotoelemente bekommen einen mittleren Radius, damit das Bild ruhig wirkt und nicht zu verspielt beschnitten ist.
- Chips, Tags und der Pünktlichkeits-Indikator sind vollständig abgerundet (Pillenform).
- Der Auslöser und Avatare sind echte Kreise.
- Bottom-Sheets und Onboarding-Flächen nutzen den größten Radius oben, damit sie freundlich "auftauchen".
- Einheitlichkeit ist wichtiger als Vielfalt: lieber wenige Radien konsequent verwenden.

### 6.2 Radius-Skala

| id | name | Wert | Verwendung |
|----|------|------|------------|
| radius.xs | sehr klein | 6 | kleine Marker, innere Elemente |
| radius.s | klein | 10 | Eingabefelder, kleine Buttons |
| radius.m | mittel | 14 | Fotokarten, Thumbnails |
| radius.l | groß | 20 | Karten, Dialoge |
| radius.xl | sehr groß | 28 | Bottom-Sheets, Onboarding-Flächen |
| radius.pill | Pille | 999 | Chips, Tags, Indikatoren |
| radius.round | Kreis | voll | Auslöser, Avatare |

## 7. Tiefe und Elevation

Der Stil ist flach. Trennung entsteht primär über Flächen und dezente Rahmen, nicht
über Schatten. Ausnahme ist der schwebende Auslöser.

| id | name | Beschreibung | Verwendung |
|----|------|--------------|------------|
| elevation.0 | flach | kein Schatten, nur Rahmen `color.border.subtle` | Standard für Karten und Flächen |
| elevation.1 | schwebend | sehr weicher, grünlich getönter Schatten, kurzer Versatz, weiche Streuung | nur der schwebende Auslöser / primäre Aktion |

## 8. Motion

Bewegung trägt die Lebensfreude. Schnell und reaktiv, mit leicht federndem Abschluss
beim Auslösen und Speichern. Nicht verspielt-langsam.

| id | name | Wert / Beschreibung | Verwendung |
|----|------|---------------------|------------|
| motion.duration.quick | schnell | 120 ms | Tipp-Feedback, kleine Zustandswechsel |
| motion.duration.base | standard | 200 ms | die meisten Übergänge |
| motion.duration.gentle | sanft | 320 ms | Sheets, größere Flächenwechsel |
| motion.easing.standard | Standard | abbremsend (ease-out) | normale Übergänge |
| motion.easing.spring | Feder | leichtes Überschwingen | Auslöser, Aufblüh-Moment beim Speichern |
| motion.easing.emphasized | betont | langsam-rein, schnell-raus | Sheets, Navigation |

## 9. Icons

Standard-Set: gerundete Outline-Icons mit einheitlicher Strichstärke (z.B. Material
Symbols Rounded oder ein vergleichbarer freier, gerundeter Outline-Satz). Outline statt
gefüllt, damit es zur weichen, leichten Formensprache passt.

### 9.1 Icon-Größen

| id | name | Wert | Verwendung |
|----|------|------|------------|
| icon.size.s | klein | 18 | Inline neben Text, Indikatoren |
| icon.size.m | mittel | 24 | Standard, Navigation, Aktionen |
| icon.size.shutter | Auslöser | 28 | Symbol im Auslöser |
| icon.size.l | groß | 32 | leere Zustände, Onboarding |

### 9.2 Standard-Icon-Katalog

Jedes Icon-Token verweist auf einen Glyphen aus dem gewählten Set. `glyph` ist hier
beispielhaft benannt und beim Umsetzen final festzulegen.

| id | name | glyph (Beispiel) | Standardgröße | Verwendung |
|----|------|------------------|---------------|------------|
| icon.capture | Auslöser | photo_camera | icon.size.shutter | Foto aufnehmen |
| icon.cameraSwitch | Kamera wechseln | cameraswitch | icon.size.m | Front/Rück tauschen |
| icon.flip | Umdrehen | flip | icon.size.m | Wendekarte drehen |
| icon.calendar | Kalender | calendar_month | icon.size.m | Tagebuch-Ansicht |
| icon.settings | Einstellungen | settings | icon.size.m | Einstellungen |
| icon.share | Teilen | ios_share | icon.size.m | Eintrag teilen |
| icon.note | Notiz | edit_note | icon.size.m | Notiz bearbeiten |
| icon.notification | Benachrichtigung | notifications | icon.size.m | Prompt / Erinnerung |
| icon.onTime | Pünktlich | check_circle | icon.size.s | Status pünktlich |
| icon.late | Verspätet | schedule | icon.size.s | Status verspätet |
| icon.missed | Verpasst | circle | icon.size.s | Status verpasst (neutral) |
| icon.geo | Standort | location_on | icon.size.s | Geo-Information |
| icon.storage | Speicherort | folder | icon.size.m | Ablageort wählen |
| icon.brand | Markenzeichen | eco / spa (Blatt) | icon.size.m | Markenakzent, Spross-Motiv |

Metadaten je Icon: `id`, `name`, `glyph` (Quellname im Set), `size` (Größen-Token),
`beschreibung`, `status`.

## 10. Bilder (zukünftig)

Bildtypen werden ebenfalls als benannte Einträge geführt, damit Seitenverhältnisse,
Platzhalter und Benennung einheitlich bleiben. Status meist "geplant", da das MVP
keine festen Illustrationen voraussetzt.

| id | name | Kategorie | Seitenverhältnis | Verwendung | Status |
|----|------|-----------|------------------|------------|--------|
| image.appIcon | App-Icon | Marke | 1:1 | Launcher-Icon | geplant |
| image.logo | Wortmarke | Marke | frei | Onboarding, Kopfbereich | geplant |
| image.entryPhoto | Eintragsfoto | Inhalt | 3:4 (Hochformat) | aufgenommene Bilder | aktiv |
| image.thumbnail | Thumbnail | Inhalt | 1:1 | Kalenderkacheln | aktiv |
| image.placeholderLoading | Ladeplatzhalter | Platzhalter | passt sich an | beim Laden von Bildern | geplant |
| image.placeholderEmpty | Leerer Tag | Platzhalter | passt sich an | Tag ohne Aufnahme | geplant |
| image.placeholderMissed | Verpasst-Motiv | Platzhalter | passt sich an | verpasster Tag (freundlich, neutral) | geplant |

Konvention: Seitenverhältnis und Zuschnitt sind pro Bildtyp festgelegt. Eintragsfotos
3:4, Kalender-Thumbnails quadratisch (mittiger Zuschnitt). Platzhalter sind warm und
nicht wertend.

## 11. Token-Metadaten-Schema

Jedes Token im System trägt folgende Felder. So lässt sich der gesamte Bestand
einheitlich pflegen, dokumentieren und später automatisiert verarbeiten.

| Feld | Beschreibung | Beispiel |
|------|--------------|----------|
| id | stabiler, maschinenlesbarer Schlüssel | color.accent.action |
| name | menschenlesbarer Name | Aktionsakzent |
| typ | Art des Tokens | color, dimension, fontFamily, fontSize, duration, asset |
| gruppe | thematische Einordnung | farbe, typografie, abstand, radius, motion, icon, bild |
| wert | Wert im Hellmodus bzw. genereller Wert | #38C46B |
| wert.dunkel | Wert im Dunkelmodus (nur bei Farben) | #5CD587 |
| beschreibung | Verwendungszweck, kurze Notiz | Auslöser und primäre Buttons |
| referenz | bei semantischen Tokens: Ziel-Primitive | color.base.greenFresh |
| status | Reifegrad | stabil, geplant, veraltet |

## 12. Namens- und Ordnungskonvention (Zusammenfassung)

- Punkt-Notation, klein, allgemein nach speziell: `gruppe.untergruppe.rolle`.
- In der App möglichst nur semantische Tokens verwenden, nicht die Primitive direkt.
- Farben immer mit Hell- und Dunkelwert pflegen.
- Neue Werte zuerst als Primitive anlegen, dann über einen semantischen Token mit Rolle referenzieren.
- Einheitlichkeit vor Vielfalt: wenige, konsequent genutzte Tokens.
