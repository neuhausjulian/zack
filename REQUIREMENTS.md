# Zack – Requirements

> Open-Source-App im Geist von BeReal, aber ohne soziale Komponente: ein rein privates,
> lokal gespeichertes Tages-Tagebuch aus spontanen Doppelkamera-Aufnahmen.
> Der Name "Zack" steht für den Jetzt-sofort-Moment: zack, und der Augenblick ist festgehalten.

---

## 1. Vision

Eine App, die einen einmal (oder mehrmals) am Tag zu einem zufälligen, "menschlichen"
Zeitpunkt auffordert, sofort ein Foto zu machen, gleichzeitig mit Front- und Rückkamera.
Daraus entsteht über die Zeit ein authentisches, ungestelltes Foto-Tagebuch, das
ausschließlich lokal beim Nutzer liegt. Kein Account, kein Feed, keine Freunde, kein Cloud-Zwang.

Leitprinzipien:

- **Local-first und privat by default.** Daten gehören dem Nutzer, liegen auf seinem Gerät, an einem von ihm gewählten Ort.
- **Authentizität.** Spontane Aufnahme, Erfassung der Pünktlichkeit, keine Beauty-Filter.
- **Schlank.** MVP ohne Cloud, ohne Backend, ohne Login.
- **Offen.** Quelloffen, idealerweise F-Droid-tauglich (keine proprietären Abhängigkeiten).

## 2. Abgrenzung zu BeReal

| Aspekt              | BeReal                          | Dieses Projekt                          |
|---------------------|---------------------------------|-----------------------------------------|
| Zielgruppe          | Freundeskreis / Social          | Nur der Nutzer selbst                   |
| Sharing             | Kern-Feature                    | Optional, manuell, Einzelbild           |
| Speicherung         | Server / Cloud                  | Lokal, nutzergewählter Ort              |
| Account             | Pflicht                         | Keiner                                  |
| Prompt              | 1x täglich, global gleich       | Zufällig, lokal, konfigurierbar         |
| Verspätung          | sichtbar für Freunde            | nur private Metadaten                   |

## 3. Scope

### 3.1 MVP (v1, nur Android)

- Onboarding mit Berechtigungen und Grundeinstellungen
- Doppelkamera-Aufnahme (Front + Rück)
- Zufälliger Tages-Prompt per Notification
- Pünktlichkeits-Erfassung
- "Verpasst"-Einträge für nicht beantwortete Prompts
- Spontane Aufnahme jederzeit möglich
- Zufallsgenerator abschaltbar / Zeitfenster konfigurierbar
- Kalenderansicht mit Thumbnails
- Notizen pro Eintrag
- Einzelbild teilen
- Speicherung an nutzergewähltem Ort (außerhalb des App-Speichers)
- Schalter für Geo-Informationen in den Fotos (Default aus)
- Lokalisierung DE/EN inkl. Datums- und Uhrzeitformat

### 3.2 Spätere Ausbaustufen (out of scope für v1)

- Cloud-Speicher-Anbindung (z.B. eigenes WebDAV, Nextcloud, Drive)
- iOS-Portierung
- Mehrere Prompts pro Tag
- Streak- / Statistik-Auswertungen
- Backup / Export-Format
- Widgets

## 4. Funktionale Anforderungen

### 4.1 Onboarding

- **FR-1** Beim ersten Start führt ein Onboarding den Nutzer durch die nötigen Berechtigungen und Grundeinstellungen.
- **FR-2** Im ersten Schritt wird die Kameraberechtigung angefragt.
- **FR-3** Nach Erteilung wird der Kameramodus einmal als Testaufnahme ausgeführt, damit der Nutzer das Ergebnisformat kennt. Die Testaufnahme wird verworfen und nicht gespeichert.
- **FR-4** Die Vorschau zeigt prominent das Doppelkamera-Layout (Vorne | Hinten), sodass dem Nutzer klar ist, wie ein Eintrag aussieht.
- **FR-5** Im nächsten Schritt werden die Grundeinstellungen gezeigt: standardmäßig 1x täglich zufällig im Zeitfenster 09:00–22:00.
- **FR-6** Dabei wird die Benachrichtigungsberechtigung angefragt.
- **FR-7** Nach Erteilung kann der Nutzer einmalig eine Beispiel-Benachrichtigung auslösen, ausschließlich zum Testen.

### 4.2 Foto-Aufnahme (Doppelkamera)

- **FR-8** Beim Auslösen nimmt die App in unmittelbarer Folge ein Foto mit der Rück- und ein Foto mit der Frontkamera auf.
- **FR-9** Standardreihenfolge: erst Rückkamera, dann sofort Umschalten auf Frontkamera (sequenziell). Echtes simultanes Capture ist nur eine geräteabhängige Option.
- **FR-10** Beide Bilder werden einem gemeinsamen Eintrag (gleiche Aufnahme) zugeordnet und als zwei separate Dateien gespeichert.
- **FR-11** Es findet keine nachträgliche Verschönerung / Filterung statt.
- **FR-12** Wird die Kameraberechtigung zum Zeitpunkt des Prompts verweigert, wird der Eintrag als "verpasst" markiert und der Nutzer informiert.

### 4.3 Zufalls-Prompt / Scheduling

- **FR-13** Pro Tag wird genau ein zufälliger Zeitpunkt innerhalb des erlaubten Zeitfensters bestimmt.
- **FR-14** Der erlaubte Standardzeitraum ist eine "menschliche" Zeit (Default 09:00–22:00 Ortszeit), konfigurierbar.
- **FR-15** Zum Zeitpunkt wird eine lokale Notification ausgelöst, die den Nutzer zum sofortigen Foto auffordert.
- **FR-16** Tippt der Nutzer auf die Notification, öffnet die App direkt im Aufnahmemodus.
- **FR-17** Der Zeitpunkt richtet sich nach der aktuellen Zeitzone des Geräts. Bei Zeitzonenwechsel wird die Planung für den laufenden/folgenden Tag neu berechnet.
- **FR-18** Wird der geplante Prompt eines Tages nicht beantwortet (keine Aufnahme bis Tagesende), wird für diesen Tag ein "verpasst"-Eintrag erzeugt.

### 4.4 Pünktlichkeits-Erfassung

- **FR-19** Pro Eintrag werden geplanter Zeitpunkt, tatsächlicher Aufnahmezeitpunkt und Differenz erfasst.
- **FR-20** Eine Aufnahme innerhalb von 2 Minuten nach dem geplanten Zeitpunkt gilt als "pünktlich".
- **FR-21** Spätere Aufnahmen werden mit ihrer Verspätung erfasst und entsprechend markiert.
- **FR-22** Spontane Aufnahmen haben keinen geplanten Zeitpunkt und damit keine Pünktlichkeitswertung.

### 4.5 Auslöse-Modi

- **FR-23** Der Nutzer kann jederzeit eine spontane Doppelkamera-Aufnahme auslösen ("Spontan"), unabhängig von Zeitfenster und Zufallsgenerator.
- **FR-24** Der Zufallsgenerator kann komplett abgeschaltet werden (dann nur noch spontane Aufnahmen).
- **FR-25** Der Nutzer kann ein individuelles Zeitfenster mit Endzeitpunkt ("feste Uhrzeit") festlegen, bis zu dem die geplante Aufnahme erwartet wird. Spontane Aufnahmen bleiben auch danach möglich.

### 4.6 Kalender- / Tagebuch-Ansicht

- **FR-26** Eine Kalenderansicht zeigt pro Tag, ob Aufnahmen existieren, mittels Thumbnail.
- **FR-27** Tage werden unterschieden in: mit Aufnahme, ohne Aufnahme und "verpasst".
- **FR-28** Auswahl eines Tages öffnet die Detailansicht des Eintrags.
- **FR-29** In der Detailansicht werden beide Bilder dargestellt, wahlweise nebeneinander oder als umdrehbare Wendekarte (Vorder-/Rückseite).

### 4.7 Notizen

- **FR-30** Zu jedem Eintrag kann eine freie Textnotiz hinterlegt, bearbeitet und gelöscht werden.

### 4.8 Teilen

- **FR-31** Ein Bild (oder die Kombination beider Bilder) kann über das native Android-Share-Sheet geteilt werden.
- **FR-32** Beim Teilen werden private Metadaten (geplante Zeit, Verspätung) nicht mitexportiert.

### 4.9 Speicherung

- **FR-33** Fotos werden an einem vom Nutzer gewählten Speicherort abgelegt, ausdrücklich **nicht** im privaten App-Speicher.
- **FR-34** Der Nutzer wählt diesen Ort einmalig aus (Ordnerauswahl über das System).
- **FR-35** Für die Sicherung / Backup dieses Ortes ist allein der Nutzer verantwortlich; die App garantiert keine Wiederherstellung.

### 4.10 Geo-Informationen / Privacy

- **FR-36** Der Nutzer kann einstellen, ob Standortinformationen (Geo-Tags) in den Fotos gespeichert werden.
- **FR-37** Standardmäßig werden keine Geo-Informationen gespeichert.

### 4.11 Lokalisierung / Darstellung

- **FR-38** Die App ist in Deutsch und Englisch verfügbar; die Sprache folgt dem System und ist in den Einstellungen umstellbar.
- **FR-39** Datums- und Uhrzeitanzeige sind lokalisiert (u.a. 24-Stunden vs. AM/PM).
- **FR-40** In den Einstellungen können Datumsformat und Uhrzeitformat gewählt werden; beide sind mit den Systemwerten vorbelegt.

## 5. Nicht-funktionale Anforderungen

- **NFR-1 (Privacy)** Keine Datenübertragung an Dritte, keine Telemetrie, kein Account, keine Netzwerkpflicht im MVP.
- **NFR-2 (Plattform)** Android, Mindestversion Android 11 (API 30).
- **NFR-3 (Offline)** Voll funktionsfähig ohne Internetverbindung.
- **NFR-4 (Performance)** Kalenderansicht bleibt auch bei hunderten Einträgen flüssig (Thumbnail-Caching).
- **NFR-5 (Lizenz)** Apache-2.0.
- **NFR-6 (F-Droid)** Keine proprietären Abhängigkeiten (kein FCM, keine Google Play Services), damit F-Droid-Veröffentlichung möglich ist.
- **NFR-7 (Lokalisierung)** UI sowie Datums-/Uhrzeitformate in DE und EN.
- **NFR-8 (Code-Qualität)** Statische Analyse / Linting verbindlich über die Konfiguration; durchgesetzt im Projekt.
- **NFR-9 (Entwicklungsmethodik)** Test-driven entwickelt: Tests werden vor der Implementierung geschrieben. Kernlogik (Scheduling, Zufallszeitpunkt, Pünktlichkeitsbewertung, Datums-/Uhrzeitformatierung) ist durch Tests abgedeckt.

## 6. Grobe Framework-Vorgaben

- **TR-1** Umsetzung mit Flutter.
- **TR-2** Zielplattform zunächst ausschließlich Android, Mindestversion Android 11.
- **TR-3** Speicherort wird vom Nutzer über den System-Ordnerauswahldialog gewählt; die App schreibt die Bilder dorthin statt in den App-eigenen Speicher.
- **TR-4** Gleichzeitige Front-/Rück-Aufnahme ist geräteabhängig; Baseline ist sequenzielles Auslösen beider Kameras.
- **TR-5** Prompts laufen über lokale Benachrichtigungen mit zeitgesteuerter Planung; die Zuverlässigkeit hängt vom Energiesparverhalten des Geräts ab.
- **TR-6** Linting über `very_good_analysis`.
- **TR-7** Flutter-Version wird projektweit über FVM festgelegt und versioniert.
- **TR-8** Teststufen mit Flutter-Bordmitteln: Unit-, Widget- und Integrationstests. Tests und Linting laufen in der CI.
- **TR-9** Android Application-ID: `de.bitstrange.zack`.

## 7. Entscheidungen

- Projektname: **Zack**
- Android Application-ID: **`de.bitstrange.zack`**
- Lizenz: **Apache-2.0**
- Begriff für die manuelle Aufnahme: **Spontan**
- Mindestplattform: **Android 11 (API 30)**
- Verpasste Prompts erzeugen einen "verpasst"-Eintrag
- Front-/Rückbild als zwei Dateien, Anzeige nebeneinander oder als Wendekarte

Aktuell keine offenen Punkte.
