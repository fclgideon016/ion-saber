# Ion Saber — Design-Dokument

Sci-Fi-Roguelike-Shoot'em'up in Godot 4 (Ziel-Engine: 4.7.2).
Fokus: Build-Synergien durch Stats, Items und Waffen-Kombinationen (Brotato-artig) statt präzisem Bullet-Hell-Ausweichen.

## 1. Kern-Spielablauf

- **Wellen + Shop (Brotato-Loop):**
  1. Kampfphase mit Timer (Gegner kommen von oben)
  2. Shop: 6 Artikel kaufen oder weiter
  3. Nächste Welle — Schwierigkeit steigt
- **Run-Ende:** nach Welle 15 (Sieg, sobald der Boss tot ist) oder Tod (Game Over), danach Neustart mit frischem Run
- **Wellen-Länge:** 15 Wellen à ca. 25 Sekunden (Boss-Welle ohne Timer, bis der Overlord fällt) → Run ~10–12 Minuten inkl. Shops
- **Wellen-Modifikatoren nur auf Artefakt-Wellen:** normale Wellen laufen ohne Zusatzregeln; nur die Artefakt-Wellen (4/8/12) ziehen zufällig einen Mutator, angezeigt im Wellen-Banner:
  - Schwarm (doppelter Spawn-Strom, −30 % Credits) · Elite-Expedition (weniger Gegner, +50 % HP) · Turbulenzen (+25 % Gegnertempo) · Glückskasse (+50 % Credits, +15 % HP)
- **Elite-Gegner ab Welle 4:** ~12 % Chance pro Spawn — goldener Ring, ×1,25 Größe, 3× HP, +50 % Credits
- **Boss (Welle 15):** Overlord — 150 Basis-HP (× Wellen-Skalierung), Ring-Salven mit 12 Projektilen, 150–200 Credits, ohne Zeitlimit; schwebt nach dem Einflug bei y=240 und patrouilliert smooth über die Arena (±300 px um Zentrum); Sieg erst mit seinem Tod. Der Playtest-Bot positioniert sich in der Boss-Welle aktiv unter den Boss, um ihn mit den aufwärts feuernden Waffen zu treffen
- **Endscreen:** Spielzeit, Abschüsse, Credits, alle 9 Stats und die komplette Item-Liste
- **Playtest-Logging:** Am Run-Ende wird eine JSON-Zeile an `user://playtest_log.jsonl` angehängt (unter Windows `%APPDATA%\Godot\app_userdata\Ion Saber\`) mit: Zeit, Sieg, Endwelle, Spielzeit, Kills, Credits, Modifikator, finale Stats, Items, Artefakte, Waffen (mit Schaden/Cooldown/Projektilen/Durchschlag) und **Wellen-Snapshots** — pro Welle: alle 9 Stats (inkl. dynamischer Boni), Kills, Einkommen, erlittener Schaden, Spawn-Zusammensetzung, Elite-Anzahl, Gegner-HP-Skalierung, Rest-Hülle/Schild, Credits, Item-Bestände, Waffen-Tiers, FPS min/Ø und `purchases` — die Shop-Entscheidungen des Bots (alle Angebote mit Score, Käufe inkl. Fehlschläge, Artefakt-Wahl). Differenzen der Item-Bestände zwischen zwei Wellen zeigen zusätzlich die Käufe der dazwischenliegenden Shop-Phase
- **Startbildschirm:** Spiel starten oder beenden, plus Steuerungs-Hinweis
- **Playtest-Bot (F9):** Autopilot für AFK-Messreihen — F9 im Spiel schaltet ihn an/aus (4× Zeit, 240 Physik-Ticks/s gegen Kollisions-Tunneling). Steuerung ernte-orientiert: Bot positioniert sich unter den nächsten Gegner (240 px Abstand, im Feuerkegel) für maximale Abschüsse/Credits, weicht Projektilen tangentiales (seitlich) statt fliehend aus, Kontakt-Gefahr nur unter 120 px, Shop-Käufe strikt nach Build-Archetyp (kauft nur strategiepassende Karten), Artefakt-Wahl strategie-basiert, automatischer Run-Neustart. Ketten-Watchdog: Wenn der Bot weder Shop noch Artefakt-Auswahl vorfindet oder die Artefakt-Wahl fehlschlägt, wird die Wellen-Ende-Behandlung erneut angesetzt (statt still stehen zu bleiben); Fehlversuche landen mit `ok: false` im Log. Rotation in Blöcken zu 5 Runs pro Strategie (davon 3 strikt, 2 mit Füllkäufen — bestes neutrales Item bei 30 % Nebenscore) durch 7 Archetypen: TEMPO-KRIT, GLAS-KANONE, PROJEKTIL-FLUT, EXPLOSION, FROST-KONTROLLE, SCHILD-TANK, OEKONOMIE — jeweils mit eigenen Stat-Gewichten, Waffen-Präferenzen und Artefakt-Präferenzen. Log-Zeilen enthalten `bot`, `policy` und `time_scale` zur Filterung

## 2. Steuerung

- Nur Tastatur: WASD + Pfeiltasten
- **Leertaste: Pause** während der Kampfphase (dimmt das Bild, zentriertes „PAUSE"-Label)
- Alles feuert automatisch — der Spieler steuert nur die Position
- Keine Maus, kein Gamepad im ersten Prototyp

## 3. Arena & Layout (16:9)

- **Fenster:** 2560×1440 px (16:9) — intern logisch 1280×720 mit 2× Canvas-Stretch, dadurch bleibt das HUD proportional groß und scharf gerendert
- **Spielausschnitt:** zentrierte 4:3-Arena `960×720` px (x = 160…1120), heller hinterlegt
- **Linke Seitenleiste (0–160):** Hüllen-/Schild-Balken + alle aktuellen Stats
- **Rechte Seitenleiste (1120–1280):** Credits, Welle, Timer, Items (3-Spalten-Grid mit individuellen Icons, fester Farbe pro Stat-Typ, Stapelzahl in der Ecke), Waffen-Slots
- Gegner spawnen oben in der Arena, Spieler startet unten
- Bewegung frei in der Arena, Ränder begrenzen (beide Seitenleisten sind spielfrei)

## 4. Stats (Start-Set, 9 Werte)

Alle Werte sind im Stat-System **additiv** berechnet: `Basiswert + Flat-Modifier + Prozentpunkte` — Prozent-Items wirken also immer exakt so viel, wie auf der Karte steht, und jeder Wert ist direkt in der HUD-Stats-Leiste ablesbar.

| Stat | Wirkung |
|---|---|
| **Schaden** | Prozentpunkte Bonus auf Waffenschaden (Basis 10) |
| **Krit-Chance** | Trefferchance in %, **gewürfelt pro Projektil** (Basis 5, Limit 99 %) |
| **Krit-Schaden** | Bonus-Multiplikator bei Krit in % (Basis 50) |
| **Angriffsgeschwindigkeit** | Verkürzt Feuer-Cooldowns: `Cooldown ÷ (1 + Wert/100)`, ohne Obergrenze |
| **Hülle** | Max-HP des Spielers, ganzzahlig — Shop-Käufe für Hülle/Schild werden stets aufgerundet gewertet |
| **Schild** | Zusätzliche Trefferpunkte, werden **vor** der Hülle abgezogen — Startwert 20, ganzzahlig |
| **Schildregeneration** | Kontinuierliche Punkte/Sekunde (läuft immer, auch im Kampf), Limit 10/s |
| **Reflektor** | Prozentsatz erlittenen Schadens, der an den Angreifer zurückgeht |
| **Hüllenregeneration** | HP/Punkte pro Sekunde für die Hülle |

Bewegungstempo ist ein fester Basiswert (kein Stat).

### Schadens-Fluss

1. Treffer trifft zuerst den **Schild** (Rest wandert in die Hülle)
2. **Reflektor:** Prozentsatz des erlittenen Schadens geht an den Angreifer
   - Kontakt-Gegner schädigen sich direkt selbst
   - Geschossene Schüsse werden als **echte Projektile** zum Schützen zurückgeworfen und können jeden Gegner treffen (Synergie-Potenzial)
3. Hüllenregeneration läuft parallel kontinuierlich

## 5. Waffen

- **3 Waffen-Slots**
- **Auto-Feuer** mit Richtungs-Muster pro Waffentyp:
  - **Gerade** — feuert nach oben (Standard-Shmup)
  - **Bogen** — fächert in einem kleinen Bogen vor dem Spieler
  - **Kreis** — feuert ringförmig um den Spieler
- **Progression: Kaufen + Verschmelzen (Tier I–IV)**
  - Waffen sind Shop-Artikel
  - Zwei identische Waffen derselben Stufe verschmelzen zur nächsten Stufe (mehr Schaden, ggf. mehr Projektile)
- Start-Ausrüstung: 1× Basis-Waffe „Ion Saber Tier I" (Muster: gerade)
- Erste Version: 3–4 Waffen, alle drei Feuer-Muster vertreten

## 6. Items

- **Mehrheit Stat-Items** (ändern die 9 Stats)
- **Plus Spezial-Effekt-Items** mit einzigartigen Mechaniken, z. B.:
  - Heilung/effekte pro Abschuss
  - Explosionen beim Gegnertod
  - Kettenreaktionen
- Effekt-Items stapeln über ein Registry-System (Stacks) und koppeln sich über den Event-Bus
- Erste Version: **31 Items** (Mix aus beiden Kategorien, jeder Stat mehrfach abgedeckt)
- **Trade-off-Prinzip:** rund die Hälfte aller Items hat einen klaren Nachteil (Negative Modifier wie −5 % Angriffstempo oder −2 Hülle, bzw. implizite Kosten) — Nachteile erscheinen als normale Zeilen in Tooltip und Shop-Karte
- **Credits-skalierte Items (dynamisch):** Bonus wächst mit dem aktuellen Credit-Stand, live während der Welle — Credits ausgeben schwächt den Effekt (eingebauter Trade-off), Stufen-Cap 8:
  - Kreditlinie: +2 % Schaden pro volle 20 Credits (pro Stack)
  - Kriegsanleihen: +3 % Angriffstempo pro volle 30 Credits (pro Stack)
- **Zufalls-Start-Item:** Jeder Run beginnt mit 1 zufälligen Item aus dem Pool — unterschiedliche Ausgangslagen pro Durchlauf
- **Artefakt-Wellen (fix):** Welle 4, 8 und 12 sind besondere Wellen — zufälliger Modifikator, dichterer Spawn (−15 % Spawn-Intervall), 30 % Elite-Chance; nach der Welle wählt man 1 von 3 zufälligen Artefakten aus einem Pool von 12 (einmalig pro Run, keine Wiederholung; sind weniger als 3 unvergebene übrig, wird der Pool notfalls mit bereits genommenen Artefakten aufgefüllt, damit es nie zu einem leeren Auswahlbildschirm kommt). Artefakte sind starke Build-Definierer mit echten Trade-offs, teils kombinierbar (Zwillingsspulen+Multischuss, Kryo-Ampulle+Frostkern, Goldrausch+Kredit-Items, Kettenreaktor+Fusionssprengkopf, Präzisionsmatrix+Krit-Kaskade, Spiegelschild+Schildklinge):
  - **Zwillingsspulen** — zweite Salve pro Schuss, −30 % Schaden
  - **Blutpakt** — +100 % Schaden, −10 Hülle, Hüllenregen stoppt
  - **Spiegelschild** — +100 % Reflektor, +5 Schild, −25 % Angriffstempo
  - **Overdrive-Kern** — +60 % Angriffstempo, Gegner +25 % Tempo
  - **Goldrausch** — +60 % Credits, −15 % Schaden
  - **Zeitsplitter** — +15 s Wellenzeit, +20 % Gegner-HP
  - **Phantom-Protokoll** — 3 s Unverwundbarkeit bei Wellenstart, −15 % Schaden
  - **Kettenreaktor** — Explosionen +2 Stacks, +80 % Radius, −10 % Angriffstempo
  - **Kryo-Ampulle** — Verlangsamung 65 % statt 40 %, −10 % Schaden
  - **Präzisionsmatrix** — +15 % Krit-Chance, +50 % Krit-Schaden, −15 % Angriffstempo
  - **Leviathan-Rumpf** — +15 Hülle, +3/s Hüllenregen, −25 % Angriffstempo
  - **Vampir-Syphon** — +3 Hülle pro Abschuss, −2/s Schildregen
- **Dynamische Stats:** Alle konditionalen Boni (Kredit-Boni, Wut, Schildklinge, Krit-Tempo) fließen zentral in `RunState.get_stat()` — HUD, Endscreen und Waffen rechnen identisch und live
- **SPEZIAL-Sektion im HUD:** Aktive Effekt-Boni (Projektile, Durchschlag, Heilung, Artefakt-Effekte …) werden links unter den Stats aufgelistet
- **Build-Achsen über Spezial-Items:**
  - Frost/Control: Frostkern (Treffer verlangsamen, −5 % Schaden)
  - Agressiv/Wut: Berserker-Platte (Schaden steigt mit fehlender Hülle)
  - Krit-Synergie: Krit-Kaskade (Krits geben kurz Angriffstempo)
  - Schild-Offensiv: Schildklinge (+15 % Schaden pro Stack, solange der Schild hält — binär)
  - Durchschlag: Panzerbrecher (erster Stack +2 Durchschlag, weitere +1)
  - Multischuss: Multischuss-Kern (+Projektil alle Waffen, −15 % Schaden)
  - Greed: Kreditlinie/Kriegsanleihen (Schaden bzw. Tempo pro gehaltenen Credits)
- **Offensiv-Staffelung:** häufige Items moderate Werte, epische Items als Jackpots; Regeneration-Items ×1,5; alle Stat-Modifier final um 50 % abgeschwächt (Balancing-Anpassung)

## 7. Ökonomie & Shop

- **Währung: Credits** — Direktgutschrift pro Abschuss (keine Pickups), keine Zinsen; ab Welle 5 gedämpftes Einkommen (Divisor 1 + 0,30 pro zusätzlicher Welle, Minimum 1 Credit), damit späte Wellen nicht ausufern
- **Shop:** 6 zufällige Karten (Items + Waffen, ~30 % Waffen-Chance), Preise auf ~36 % der Ursprungswerte, pro Runde +20 % des Startpreises; jeder Kauf im selben Shop verteuert die restlichen Karten um +15 % (Kauf-Inflation) — mehrere Käufe pro Shop werden zur Priorisierungs-Entscheidung
- **Waffen-Angebote:** immer die höchste besessene Kopie einer Waffe (Merge zur nächsten Tier) und nur kaufbare Angebote; nicht mögliche Käufe werden am Button angezeigt
- **Item-Limit:** Max. 5 Stacks pro Item-Typ; ausgereizte Items werden im Shop nicht mehr angeboten, keine Item-Doppelkarten pro Runde
- **Vollheilung:** Jeder Shop-Betritt heilt Hülle und Schild vollständig auf das Maximum
- **Reroll:** kostenpflichtig, Kosten steigen pro Nutzung und mit der Wellenzahl: (4 + 2·n) × (1 + 0,25 × Welle)
- Kein Locken im ersten Prototyp
- Artikel-Rarität skaliert mit der Wellenzahl (kein Glück-Stat im Start-Set)

## 8. Gegner (3 Basistypen)

Alle Gegner feuern — wie der Spieler — nur in **festen Mustern** (geradeaus, Bogen/Fächer, Ring). Es wird **nie auf den Spieler gezielt**.

| Typ | Verhalten | Feuermuster |
|---|---|---|
| **Drohne** | Rast auf den Spieler zu, moderater Kontaktschaden, schnell | schießt nicht |
| **Schütze** | Bleibt weiter oben, langsame Projektile | Bogen/Fächer nach unten (3 Schüsse) |
| **Kreuzer** | Langsam, viel HP, hoher Kontaktschaden | Ring um sich selbst (8 Schüsse) |

Muster, Projektil-Anzahl und Streuung sind Daten-Felder pro Gegnertyp und leicht erweiterbar.

## 9. Skalierung

Pro Welle steigen:
- **Gegner-HP** (+20 % pro Welle)
- **Spawn-Rate** (mehr Gegner gleichzeitig)

Gegner-Schaden bleibt im Prototyp konstant. Basis-HP und Bewegungstempo der Gegner sind bewusst moderat getuned, damit der Einstieg freundlich ist; Feinjustierung erfolgt zentral in `EnemiesDB`.

## 10. Präsentation

- Einfache Sprites (minimalistische Sci-Fi-Platzhalter als SVG — Godot importiert SVG nativ)
- Klar unterscheidbar durch Silhouette + Farbe
- Austauschbar gegen eigene Assets, ohne Gameplay-Code anzufassen
- Farbwelt: kaltes Cyan-Weiß (Plasma) auf Tiefblau-Schwarz (Vakuum)
- **Gegner-Farbcodes:** Drohne = Neongelb, Schütze = Violett, Kreuzer = Rot-Orange — konsistent in Sprite, Akzenten und Projektilen-Erkennbarkeit

## 11. Technische Grundgerüst-Prinzipien (Godot 4, GDScript)

- **Stat-System:** Enum + Basiswerte + Flat/Percent-Modifier — neue Stats sind minimal invasiv
- **Datengetrieben:** Items, Waffen und Gegner als Daten-Resourcen in DB-Klassen — neuer Inhalt ohne Gameplay-Code
- **Event-Bus (Autoload):** Systeme koppeln sich über Signale, nicht hart — neue Mechaniken abonnieren bestehende Events
- **Item-Effekte:** Stack-Registry + Event-Abos als Erweiterungsmuster
- **Run-State (Autoload):** hält Credits, Wellen-Index, besessene Items, berechnete Stats
- Alles ist bewusst klein gehalten: spielbarer Prototyp mit klaren Anknüpfungspunkten

## 12. Bewusst für später aufgespart

- Boss-Gegner, Elite-Varianten, Splitter-Verhalten
- Item-Tags / Set-Boni
- Gamepad, Maus-Zielen
- Charakter-Auswahl / Start-Builds
- Meta-Progression zwischen Runs
- Sound/Musik
