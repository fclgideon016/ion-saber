# Ion Saber — Gesamtspezifikation (Zusammenfassung)

> Verbindliche Quelle: Google-Dokument „Ion Saber – Gesamtspezifikation (Neuaufbau ab Stand 0)“.
> Diese Datei fasst die Spec zusammen und markiert den Umfang je Phase.

## 1. Spielidentität & Grundprinzipien

Sci-Fi-Roguelite-**Auto-Battler**: Ein Raumschiff (kleiner Kreuzer) als Einheit durch
Zonen/Sektoren und Knoten; kein Danmaku-Skill-Test, sondern Build-Loop aus Waffen,
Sockel-Chips, Items mit leichten Trade-offs und regelbrechenden Artefakten.

Verbindliche Abgrenzungen:
- **Auto-Gefechte** statt aktivem Kampf-Mikromanagement; Spieler entscheidet Build,
  Tausch, Käufe, Reparaturen, Knotenwahl zwischen den Kämpfen.
- **Keine taktische Pause:** Echtzeit mit Tempo-Stufen (1× / 2× / 4×).
- **Keine simulierte Crew** (Schiff = geschlossene Einheit; Scars zurückgestellt).
- **Keine linearen Wellen, kein Timer-Druck:** feste Gegnergruppen auf der Sternenkarte;
  höchstens eine Notfall-Sicherung bei extremen Dauerkämpfen.
- **Keine Schiffsbewegung / kein Einfliegen** (eigenes wie gegnerisch).
- **Hitze & Venten** vorerst zurückgestellt.
- **Simulations-Bot & JSONL-Gamelog von Anfang an** (F9, 8×), Log-Hygiene: alte
  Log-Dateien werden vor jeder Messreihe verworfen.
- **Sauberer Run-Reset:** `RunState.reset_run()` setzt lückenlos alles Transiente zurück
  (Knotenfortschritt, Waffenslots, Tiers, Sockel/Chips, Items, Artefakte,
  Schmiede-Nutzungen & Gebührenstufe, Geschwindigkeit, Kampf-Zähler).
- **Atomare Knoten-Übergänge** ohne State-Leak.

## 2. Kernsysteme

### 2.1 Kampfknoten & Gegner
Kampf läuft automatisch bis Sieg (alle Gegner tot) oder Niederlage (Hülle 0).
Ziel: standardmäßig vorderstes/nächstes gültiges Ziel, außer Waffe wählt anders.
Schaden trifft **zuerst Schild, dann Hülle**. Notfall-Limit: nach 90 s eskalierender
Notfall-Schaden.

Gegnertypen (Zone 1): Schrott-Drohne (~22 HP, 5 Schaden, Swarm/Flanke) ·
Korsaren-Fregatte (~48/15, 9 Schaden) · Schild-Korvette (~40/35, 6 Schaden) ·
Artillerie-Kreuzer (~65/10, 16 Schaden, selten aber hart) · **Overlord-Kreuzer**
(Knoten 10, ~180/50, Ring-/Salven-Angriffe + Begleit-Drohnen).

Feste Gegnergruppen (10-Knoten-Testzone):
| Phase | Gruppe | Zusammensetzung |
|---|---|---|
| Früh (1–3) | Patrouille A | 2× Drohne + 1× Fregatte |
| Früh (1–3) | Schwarm-Späher | 4× Drohne |
| Mitte (4–7) | Schild-Konvoi | 1× Korvette + 2× Fregatte |
| Mitte (4–7) | Schwerer Stoßtrupp | 1× Artillerie + 2× Drohne |
| Spät (8–9) | Vanguard-Flottille | 1× Artillerie + 1× Korvette + 2× Fregatte |
| Ende (10) | Overlord-Verband (Boss) | 1× Overlord + 2× Korvette |

### 2.2 Hitze & Venten — zurückgestellt.

### 2.3 Waffen, Tiers, Sockel & Auto-Merging
- Run-Start ohne Chips, **1 Startwaffe aus 7** auf Tier I (1 Chip-Sockel).
- Genau **4 Waffenslots** (Index 0..3).
- Merge erfordert Kopie derselben Tierstufe. Freier Slot → Kauf ablegen. Alle Slots
  belegt + Kopie vorhanden → **Auto-Merge** (Chips bleiben erhalten, neue Sockelplätze
  nutzbar). Keine Kopie → klare **Slot-voll-Meldung**, Kauf abgelehnt.
- Sockel-Progression: Tier I = 1, II = 2, III = 2, IV = 3.

Die 7 Startwaffen (Tier I): Impuls-Repeater (12 · 1,2/s — Rhythmus-Salve) ·
Bogen-Emitter (10 · 0,85/s — Ketten-Übersprung) · Schwerer Rail-Beschleuniger
(36 · 0,4/s — Panzerbrecher-Impuls) · Streusalven-Werfer (4× 4 · 0,9/s — Splitter-Fokus) ·
Phasen-Lanze (9 · 1,0/s — Fokus-Eskalation) · Siphon-Pulsar (9 · 0,95/s —
Energie-Absaugung) · Taktischer Taktgeber (8 · 1,25/s — Impuls-Kaskade).

### 2.4 Chips / Items / Artefakte *(Phase 2)*
8 Chips (+Chip+-Varianten für die Ionenschmiede), 1-aus-3-Chip-Wahl nach jedem
gewonnenen Kampf; 8 Items mit leichten Trade-offs; 5 Regelbrecher-Artefakte
(Überladungs-Relais, Instabiler Resonanzkern, Aegis-Inverter, Schrott-Alchemist,
Kaskaden-Kondensator).

### 2.5 Tags & Synergien *(Platzhalter)*
`# TODO(tags): [...]`-Konvention in WeaponDB, ChipDB, ItemDB, ArtifactDB und
Mechanik-Hooks; finale Tag-Balance folgt separat.

### 2.6 Sternenkarte *(Phase 3)*
10-Knoten-Testzone (skalierbar auf Zonen). Knotentypen: Kampf (⚔), Werft (🔧: Handel +
Reparatur + Reroll), Ionenschmiede (⚡, ab halber Zone), Elite/Boss (💀, Knoten 10).
Jeder Knoten hat genau einen Status: aktuell / erreichbar / besucht / gesperrt.

### 2.7 Ionenschmiede *(Phase 3)*
2–3 Nutzungen pro Run; Chip in den Ofen, steigende Credit-Gebühr; Ergebnis:
8 % Fehlschlag / 86 % Standard-Tausch / 6 % Chip+ (mit Resonanzkern 12 %, dafür
Hüllenkosten statt Credits). Drag-and-Drop mit sauberen Edge-Cases.

### 2.8 Statistiken & Ökonomie
**9 additive Stats:** Schaden, Krit-Chance, Krit-Schaden, Angriffstempo, Hülle,
Schild, Schildregen, Reflektor, Hüllenregen. Formel: `Endwert = (Basis + Flat) *
(1.0 + Prozent)`, Basis-Hülle 100. Credits über Abschüsse und Knotenbelohnungen;
Hüllen-Reparatur in der Werft als EINMALIGES Angebot pro Besuch (Nutzerbeschluss
nach MR4: **90 HP für fixe 45 Credits**, Button 1x klickbar — fehlen weniger als
90 HP, wird voll geheilt; TODO(balancing)); steigende Kosten/Inflation über
Zonen und Werft-Besuche; Reroll-Kosten (sofern erlaubt).

## 3. Präsentation (1280×720)

- **Kampfscreen-Layout (Pixel-Umbau):** Kampffeld in **Seitenansicht 1280×480**
  (obere 2/3): Spielerschiff links (Bug nach rechts), Gegner-Staffeln rechts
  gestaffelt (Bug nach links); unteres 1/3 = **HUD 1280×240** mit zwei Panels
  (links „Schiff & Crew", rechts „Waffen") plus schlanker
  **Kopf-Streifen** (1280×34: Knoten, Debuff-Platzhalter, Tempo, Credits,
  Timer, MENÜ). **Keine Schiffsbewegung** — Dynamik über Projektile, Strahlen,
  Muzzle-Flashes, Einschläge, Schilde, Partikel.
- **Kleine Schiffe als Pixel-Art-Sprites (Seitenansicht):** Basismaße 24×16 bis
  40×24 Pixel, generiert durch die deterministische Pillow-Pipeline
  `tools/gen_sprites.py` → `assets/sprites/*.png` (Spielercruiser 36×22,
  5 Gegnertypen, Projektile, 4-Frame-Explosionen, Drohnen-Icon, Schild-Rand, 7 Waffen-Icons je Waffen-ID);
  klar gestufte Art-Déco-Silhouetten, 1-px-Kontur, Licht oben, Messing-Akzente;
  lesbar bei 1×/2×/4×. Anzeige-Skalen: Spieler ×2 (72×44), Gegner-Basis ×2 mit
  Tier-Staffelung, Projektile ×2, Explosionen ×2 (Nearest-Neighbor).
- **Geometrischer Art-Déco-Stil als Pixel-Art (Nutzerbeschluss):** gestufte
  Kanten/Ziggurat-Absätze, Symmetrie, Sunburst-/Medallion-Motive,
  Flächenschichtung — als scharfe Pixel-Stufen (Nearest-Neighbor,
  `default_texture_filter=0`); kein Blur/Glow, keine verwaschene Skalierung.
  Palette 1:1 aus dem Style-Helper `ui/artdeco.gd`: dunkles Grün #0d1410,
  Gunmetal #232a2e, Schiefer #39424a, Messing #C8A856 / #9E7E38, klare
  Funktionsfarben (Hülle, Schild, Ion, Kinetik, Krit, Credits, Gefahr).
- **Synchronisierte Hitboxen & Schilde:** Hitbox, Schildring und Projektil-
  einschläge sind an die **echten Sprite-Maße** synchronisiert —
  `contains_point()` nutzt `texture.get_size() × scale` (Spieler −(4,4),
  Gegner −(2,2)), der Schildring legt `radius = Sprite-Diagonale × 0,5 × scale
  + 2` um das Schiffszentrum, Gegner-Mündung an der Bugspitze (`(-w/2, 0) ×
  scale`), Spieler-Mündungen an den 4 Slot-Aufnahmen.
- **Schiffs-Statusanzeigen:** Mini-Balken (Hülle/Schild) über regulären
  Gegnern UND über dem Spieler-Schiff (Nutzerbrief „kompakt an den Schiffen“:
  3/4-Sprite-Breite, gleiche Funktionsfarben, keine Zahlen — Live-Werte im
  HUD), Boss-Balken im HUD; kompakte Werte-Übersicht im linken HUD-Panel
  (Hülle/Schild + 5 feste Crew-Plätze + 9 Stats).
- **HUD dreigeteilt (M5, Nutzerbeschluss):** links „Schiff“ (Hülle/Schild +
  9 Stats als 3×3-Tabelle mit Pixel-Symbolen), Mitte „Crew“ (5 feste
  Plätze), rechts „Waffen“ (4 Kacheln mit Waffen-Icon, Nachlade-Balken und
  Sockel-/Chip-Reihe: leere Sockel als Messing-Rauten, belegte als Chip-Icon
  mit Tooltip; Chip-Klick = kostenlose Abnahme).
- **Chip-Umsockeln (M5, Nutzerbeschlüsse: 6 Inventar-Slots, kostenlos,
  Menü pausiert):** Spielmenü oben (Dim nur bis 62 % Höhe) — das HUD bleibt
  sichtbar/bedienbar inkl. Tooltips; Inventar-Slots im Menü, Klick startet
  den Chip-Modus zum Umsockeln; der Knoten-Flow wird dabei nicht
  weitergeschaltet (kein Picker-Resume). `RunState.chip_inventory` (max. 6),
  `Events.chip_unsocketed`, Gamelog-Buchung; Bots sockeln nie um —
  Bot-Messreihen bleiben vergleichbar.
- **Crew (Struktur+UI ohne Effekt, Nutzerbeschluss):** 5 feste Crew-Positionen
  ohne Drag & Drop (`core/crew_db.gd`, Neutral-Boni +0 %, Mechanik Phase 3),
  Knoten-Debuffs (z. B. Ionensturm) als Label-Platzhalter im Kopf-Streifen.
- **Zurückgestellt nach Screenshot-Feedback (Nutzerbeschluss):** Energie-/
  Moral-Balken und Drohnen-Slots im HUD ENTFERNT (Platzersparnis, Stats- bzw.
  Waffen-Bereich bekam die Fläche) — Rückkehr in Phase 3 zusammen mit der
  Mechanik.
- Code-erzeugtes UI mit gemeinsamem Art-Deco-Fundament; pause-sichere Tooltips.
- **UI-Rahmenwerk (MR5):** Panels, Karten, Buttons und Tooltips tragen echte
  gestufte Deco-Rahmen — Treppenstufen-Ecken (Ziggurat, 2 Stufen), Doppellinien
  mit klarem Abstand (außen dunkles Messing, innen feines Gold), Rauten-
  Medallions auf den Ecken, helleres Rahmenband über dunklem Innenfeld,
  Ornament-Trenner (Medallion + Strahlen + Dreiecks-Abschlüsse) unter Titeln
  und zwischen Blöcken; Buttons mit zustandsabhängiger Stufenkontur
  (normal/hover/pressed/disabled). Alles zentral in `ui/artdeco.gd`, gezeichnet
  per `draw`-Signal auf dem Panel (immer unter dem Content, resize-sicher).
  Editor-editierbare Deco-Klassen (Phase B): `DecoDivider`, `DecoButton`,
  `DecoPanel`. Offen (Phase 3): Sternenkarte/Run-Navigation mit
  Knoten-Medaillons, Ionenschmiede.
- **Sound:** schwerer, rauher Industrial-Art-Deco-Sound; Rate-Limiting auf häufige
  Trigger; akustische Priorisierung (Schildbruch, Kill, Boss-Salve, Schmiede, Sieg);
  Audio-Schicht über Events-Signale + Player-Pool + Bus-Routing.
- **VFX & Screenshake:** Pixel-Projektile (Ion/Kinetik), gezackte Kettenblitze,
  Fokus-Strahlen, Schild-Impacts/-Bruch (Sechseck-Ringe), Sekundär-Detonationen,
  4-Frame-Pixel-Explosionen — scharf gestuft, kein Blur. Screenshake bei
  wuchtigen Ereignissen; bei 2×/4× proportional gedämpft und zeitlich gerafft.

## 4. Gameplay-Loop

1. Run-Start: ohne Chips → 1 aus 7 Startwaffen (Tier I).
2. Sternenkarte: erreichbaren Knoten wählen (Kampf / Werft / Ionenschmiede ab halber
   Zone / Boss an Knoten 10).
3. Knoten ausführen: Auto-Kampf (Belohnung: 1 aus 3 Chips + Credits) oder Werft oder
   Ionenschmiede.
4. Zum nächsten Knoten bzw. nach Knoten 10 in die nächste Zone; bei Hülle 0 Run-Ende
   mit Endscreen-Statistik und Neustart.

## 5. Technische Architektur, Bot & Gamelog

- Autoloads `Events` + `RunState`; DB-Klassen mit `static var` + `_build()`;
  konsequent „setup() vor add_child()“.
- Simulations-Bot (F9, 8× — Bot-Tempo unabhängig von den Spiel-Stufen 1×/2×/4×;
  `max_physics_steps_per_frame` 16 statt 8, damit Godot bei 8× nicht drosselt):
  strukturierte JSONL-Logs; **Log-Hygiene:** vor jeder Messreihe alte Log-Dateien
  verwerfen.
- Vollständige Durchlauf- & Build-Daten: Startkonfiguration, alle Waffen (inkl. Tier
  und Sockel-Chips inkl. Chip+), Items, Artefakte, Credits/Wirtschaft, alle Statistiken
  (Run- und Kampfdauern), zurückgelegter Weg (Knoten-IDs, node_type, Status-Übergänge,
  Zonenwechsel), besiegte Gegner, Kampfausgänge.
- Diagnose: `node_type`-Snapshots (Zustand unmittelbar vor/nach Knotenwechseln,
  Werft-Käufen/Merges, Schmiede-Aktionen, Kampfende) gegen Softlocks, Slot-Sackgassen,
  reset-Leaks, Endlosschleifen und Laufzeitfehler.

## 6. Phasenplan

1. **Phase 1:** Auto-Kampf ohne Timer, perspektivisches Kampffeld, 4 Waffenslots +
   Startauswahl + Kauf/Auto-Merging/Slot-voll, erste Bot-Messreihe (4×) & Log-Auswertung.
2. **Phase 2:** Sockel-Progression (1/2/2/3), 1-aus-3-Chip-Belohnung, 8 Chips + Chip+,
   8 Items mit Trade-offs, 5 Regelbrecher-Artefakte, TODO(tags)-Platzhalter,
   Bot-Validierung.
3. **Phase 3:** Ionenschmiede (2–3 Nutzungen, Drag-and-Drop, 8/86/6 %),
   10-Knoten-Karte + Skalierung/Boss, umfassende Bot- & Wirtschafts-Verifikation.

## 7. Zurückgestellt

Hitze & Venten · Anomalie-Knoten · Scars · Zonen-Regeln · Meta-Progression · Gamepad.

## 8. Implementierungsstand (Phase 1, Stand M6/M7)

**Umgesetzt (Commits bis `M4d`):**
- M1 Projektgerüst · M2 Datenbanken (7 Waffen, 5 Gegnertypen/6 Gruppen, 8 Items) ·
  M3 Kampfsystem (statisch, ballistische Projektile, Schild-vor-Hülle)
- M4a Tooltipschicht + Items + `RunState.owned_items` · M4b Werft (Knoten 3/6/9,
  15er-Pool, Inflation +10 %/Knoten, Voll-Reparatur), TEMP-Ablösung, Bergungs-Scanner,
  Knotenbelohnung +10 Credits · M4c Startbildschirm/Steuerungs-Ansicht/Spielmenü
  (Esc pausiert zusätzlich per `time_scale`), Vollbild-Standard + F11
- M4d Tooltips an HUD-Waffen-Kacheln, Stats-Zeilen, Knoten-Label und Gegner-Hover
  (Live-Werte über Probe-Callable)
- M6 Simulations-Bot (`debug/autopilot.gd`): F9 oder MENÜ-Button, 4× Tempo,
  8 Strategien in Blöcken à 5 Runs (3 Strategie-Runs + 2 Zufall-Runs als
  Varianz-Baseline = 40 Runs pro Messreihe): TEMPO-KAUF / SUSTAIN / SPAR /
  **KRIT-DURCHSCHLAG / FLÄCHEN-SCHROTT / SCHILD-SPIEGEL / TEMPO-KASKADE** /
  ZUFALL (Zufalls-Käufe mit 30 % Kauf-Verweigerung pro Karte und
  Zufalls-Reparatur-Schwelle). Die 4 Build-Archetypen spielen Synergie-Profile
  (`BUILDS`: Waffen-/Item-Scores — nicht profilierende IDs werden nicht gekauft,
  Chip-/Artefakt-Präferenzen, Reparatur-Schwelle in `REPAIR_THRESHOLDS`),
  idempotente Zustandssteuerung über dieselben UI-Pfade wie ein menschlicher
  Spieler (Startwaffen-Wahl, Werft-Käufe/Auto-Merge/SLOT VOLL/Chunk-Reparatur/
  Weiter), Watchdog gegen stille Kettenenden (Tempo-Korridor, verpasste
  Schritte, Stuck-Erkennung), Diagnose-Array als M7-Hook
- M7 JSONL-Gamelog (`debug/gamelog.gd`): `user://playtest_log.jsonl`, eine
  JSON-Zeile pro Run mit Startkonfiguration, Waffen (inkl. Tier)/Items,
  `node_type`-Snapshots vor/nach Knotenwechseln und Werft-Aktionen,
  Kampfdaten (Dauer, Sieg/Niederlage, Kills, Notfall-Trigger), Dauern,
  Endstand, AutoPilot-Diagnosen und `reset_run()`-Leak-Audit; Log-Hygiene:
  Datei wird beim Einschalten des Bots frisch angelegt
- Balancing-Stand nach Messreihe 1 (100 Bot-Runs, alles TODO(balancing)):
  Hülle 200, Schildregen 4,0/s, Hüllenregen 0 (nur Werft/Items);
  Gegner-Schaden-Rampe 0,30 → 0,48 (Anfang leicht angehoben, Ende gleich);
  Overlord-DPS −20 % (11,2 statt 14); Item-Preise global −15 %
- Messreihe-1-Befunde: Sieg-Raten TEMPO-KAUF/SPAR 91 % vs. SUSTAIN 30 %;
  Hüllenverlust konzentriert auf Knoten 8–10 (vorher 1–7 ≈ 0); Notfall-
  Sicherung 0 Trigger in 100 Runs; Leak-Audit 100 % sauber; 0 Softlocks
- Messreihe 2 (50 Runs, nach Balancing): SUSTAIN 66,7 % (Ziel 60–70 %
  getroffen), TEMPO-KAUF 94 %, SPAR 80 %; Item-Käufe/Run 2,4 → 2,9;
  Boss-Niederlagen halbiert; Hüllenverlust jetzt über alle Knoten verteilt.
  Offen (bewusst auf Phase 2 verschoben): Credit-Hortung bei SPAR (⌀ 212)
  und Zins-/Kauf-Senken entstehen mit Chips/Artefakten neu.
- Messreihe-2-Beschluss: höhere Tierstufen DIREKT kaufbar — Werft-Karte
  zeigt Tier+1 einer besessenen Waffe zum Aufpreis (volle Preisstaffelung);
  Kauf wertet die vorhandene Kopie in place auf (Events.weapon_merged);
  Waffen auf Max-Tier werden nicht mehr angeboten. Ersetzt den MR1-
  Merge-Rabatt (−40 %), der nur selten griff.
- Messreihe-2-Follow-up (Nutzerbeschluss): **16 Knoten** statt 10 für
  umfassendere Testserien — Werften nach Knoten 3/6/9/12/15, Overlord-
  Verband an Knoten 16; Gegner-Eskalation in `LINEAR_ZONE` mit leichteren
  Zwischen-Knoten. TODO(balancing): Rampe 0,30 → 0,48 erstreckt sich jetzt
  über 16 Knoten — Gesamteinkommen steigt (5 Werft-Besuche),
  Preis-Inflation wirkt länger; in der nächsten Messreihe prüfen.
- Messreihe-3-Beschlüsse (Nutzer): **Zweiphasige Rampe** — Damage linear
  0,30 → 0,48 bis Knoten 10, dann steiler 0,48 → 0,72 bis Knoten 16; **Gegner-HP**
  ab Knoten 10 linear ×1,0 → ×1,5 am Zonen-Ende (Boss inklusive). Preis-
  wachstum bleibt +10 %/Knoten. **Einheitliche Credit-Skalierung:**
  `RunState.effect_total()` addiert Item- und Artefakt-Effekte in einem
  Accessor (Kill-Credits, Knotenbelohnung). **2 neue Ökonomie-Items mit
  Trade-off:** Fracht-Gondel (+15 % Kampf-Credits/Stapel, −4 max. Schild),
  Knoten-Manifest (+20 % Knotenbelohnung/Stapel, −6 max. Hülle) — Pool
  15 → 17 Karten. **SPAR-Bot** kauft gezielt Ökonomie-Items (Bergungs-Scanner,
  Fracht-Gondel, Knoten-Manifest; SPAR_RESERVE 40 gilt weiter). **KRIT-
  DURCHSCHLAG** repariert dynamisch: Schwelle 0,45 bis Knoten 8, 0,70 ab
  Knoten 9 (2× Tod an Knoten 15 mit ungenutzten Credits in MR3).
- Nutzerbeschlüsse nach MR3 (Umsetzung vor MR4): **Raumstationen (Werften)**
  nur noch nach den Knoten **3, 8 und 14** (statt 3/6/9/12/15) — an den
  Chip-Knoten 8/14 öffnet sich die Werft erst NACH dem Chip-Picker, an
  Knoten 3 direkt. **Chunk-Reparatur:** pro Klick 30 Hülle für fixe
  15 Credits (TODO(balancing)), wiederholbar solange Hülle fehlt und
  bezahlbar; fehlen weniger als 30 HP, wird voll geheilt — ersetzt die
  skalierte 1-Credit/2-HP-Reparatur (gleicher Satz 0,5 Credits/HP, aber
  planbare Fixkosten statt Kleinstbeträgen). **SUSTAIN leicht stärken**
  (Vergleichsbaseline ohne Build-Strategie): Waffen-Kauf-Score 4,0 → 5,5
  (MR3: Kollaps auf 11 % Sieg-Rate). Der Bot repariert in Chunks bis zur
  Policy-Schwelle; die KRIT-Dynamik (0,45/0,70) greift an den Stationen
  3/8/14 unverändert — die späte Schwelle gilt erstmals an der Station
  nach Knoten 8.
- Nutzerbeschluss nach MR4 (157 Runs ausgewertet): **Reparatur nur EINMALIG
  pro Werft-Besuch** (Button 1x klickbar), dafür **Heilwert 30 → 90 HP** zum
  weiter fixen **45 Credits** (gleicher Satz 0,5 Credits/HP; TODO(balancing)).
  Datenbasis: Gegenfaktisch auf 30 HP/Station gedeckelt würden 9 von 24
  siegenden Runs sterben (SUSTAIN verlöre alle Siege), auf 90 HP nur 6;
  Ø Reparatur-Bedarf 85 HP an Station 2 (nach Knoten 8) bzw. 122 HP an
  Station 3 (nach Knoten 14). 90 HP deckt Station 2 vollständig und Station 3
  zu ~74 %. Der Bot repariert genau 1x (bot_repair_cost() liefert nach der
  Nutzung 0 — die Kauf-Schleife bricht automatisch ab).
- Nutzerbeschluss MR5: **Reroll in der Werft** — das Karten-Angebot kann
  pro Besuch **2x neu gemischt** werden, fixe Preisstaffel **12/25 Credits**
  (kein Inflations-Aufschlag — Fixpreis-Angebot wie die Reparatur;
  TODO(balancing)). Das neue Angebot enthält Karten, die im selben Besuch
  schon gekauft wurden, **nicht erneut** (kein Doppel-Angebot). Event
  `shipyard_rerolled` + Gamelog-Aktion `reroll` (Kosten/Nummer) für die
  MR5-Auswertung. Die Bot-Strategien nutzen den Reroll bewusst NICHT
  (Vergleichbarkeit der Messreihen); Bot-Hooks `bot_reroll_cost()`/
  `bot_reroll()` stehen bereit.
- Nutzerbeschluss nach MR4 (Nutzer-Feedback „deutlich zu einfach“,
  Kampf-Dauer-Ziele: Knoten 1–3 ca. 5–7 s, Boss ca. 17–20 s; MR4-Ist:
  Knoten 1–3 Ø 12,0 s, Boss Ø 4,7 s): **Pacing-/Schwierigkeits-Umbau** mit
  drei Bausteinen — (1) **Moderat angezogene Spät-Werte:** Gegner-Schaden
  im Spät-Abschnitt 0,72 → **0,85**, Gegner-HP-Spät-Multiplikator 1,5 →
  **1,8**; (2) **Boss-Attrition:** Overlord-HP zusätzlich ×**4**
  (`BOSS_HP_MULT` in `battlefield.gd`, angewendet in `EnemyShip.setup()`
  oben auf die Spät-Skalierung — Prognose Boss-Dauer ≈ 22–23 s, liegt
  knapp über dem Zielband 17–20 s, MR5 validiert); (3) **Früh-Rampe:**
  Gegner-HP an Knoten 1–3 ×**0,5**, weicher Anlauf (lerp 0,5 → 1,0)
  bis Knoten 6 (`ENEMY_HP_EARLY_MULT` / `RAMP_EARLY_TO 6` in
  `enemy_hp_scale()`), damit die ersten Kämpfe in 5–7 s durch sind.
  Prognose Knoten 1–3: Ø ≈ 6–7 s (MR4: 12,0 s × ~0,55 HP-Faktor).
  Alle Knobs mit TODO(balancing) MR5. Bot-Sieg-Raten sinken dadurch
  weiter — der Relativ-Vergleich der 8 Strategien bleibt gültig.
- MR5-Beschlüsse (Nutzer, nach Teilstichprobe: 18 Runs — 0 Siege, Todes-
  Spitzen Knoten 13 (8×), 11 (3×), Boss nie erreicht; Knoten 1–3 Ø 8,6 s
  statt 5–7 s; Reparatur-Einmaligkeit funktionsfähig, Reroll: 0 Bot-Nutzung):
  **(1) Spät-Schaden 0,85 → 0,80** (HP-Multiplikator 1,8 BLEIBT),
  **(2) Früh-HP 0,5 → 0,35** (Anlauf bis Knoten 6 bleibt), **(3) Boss ×4
  bleibt, Validierung aufgeschoben** (Boss-Dauer ist mit Bot-Läufen
  unvalidierbar, solange kein Run Knoten 16 besiegt — gemessene 6,3–6,9 s
  sind Spielertode, nicht Boss-HP-Dauern), **(4) Reparatur-Heilwert
  90 → 120 HP** zum satztreuen Preis 60 Credits (0,5 CR/HP) — Station 3
  (Ø 110 HP fehlend) wird damit voll gedeckt; Struktur 3/8/14 bleibt
  unverändert. TODO(balancing) MR6.

### Phase 2 — Chips & Sockel (P2a–P2b3, Commits `3546874`, `5bb798c`, `a2f105e`, `000618d`)

**Umgesetzt:**
- P2a Chip-Datenbasis: `ChipData`/`ChipsDB` (8 Chips mit `TODO(balancing)`-Werten),
  `RunState.socketed_chips` (Slot 0..3 → `Array[StringName]`), lückenlos in
  `reset_run()`, Sockel-Anzeige in den Waffen-Tooltips
- P2b1 Chip-Picker (`ui/chip_picker.gd`): 1 aus 3 zufälligen Chips; Klick-
  Equipping über die HUD-Waffen-Kacheln (freie Sockel markiert, „SOCKEL VOLL“/
  „leerer Slot“-Feedback mit bleibender Auswahl), Rechtsklick bricht verlustfrei
  ab (Picker erneut mit denselben Angeboten)
- P2b2 Mechanik-Hooks aller 8 Effekte im Schadenspfad (`player_ship`/
  `battlefield`/`enemy_ship`): Splash, Slow, Schild-Durchdringung, Lifesteal
  (Cap pro Kampf), Waffen-lokaler Krit-Bonus, Tempo-Trade-off, Kaskaden-CD-
  Kürzung, Resonanz-Stapel (Reset bei Kampfstart). Chip-Effekte gelten nur für
  Primärtreffer (Ketten-/Splash-Treffer ohne `chip_*`-Optionen)
- P2b3 Bot: `CHIP_PREFS` je Strategie (Präferenz-Rangfolge, sonst Zufall);
  Socketing bevorzugt die Kern-Waffen des Builds (Score-Rangfolge in
  `weapon_socket_prefs()`), sonst erster freier Sockel; Gamelog: Angebot +
  Auflösung je Knoten, `chips_final`, Leak-Audit umfasst `socketed_chips`

**Bewusste Abweichungen (Nutzerwunsch, fixiert per Fragen-Runde):**
- **Gedrosselte Chip-Picks:** Spec §2.4 sieht die Chip-Wahl „nach jedem Kampf“
  vor — umgesetzt nach den Knoten 2/5/8/11/14 (~5 Picks/Run), damit die
  Sockel-Progression (Tier I = 1 … Tier IV = 3) überhaupt relevant wird.
- **„Credits statt Chip“:** Keine freien Sockel im Picker — sind ALLE Sockel
  voll, wird die dritte Karte zur Credits-Ausweichoption (fest 30 Credits,
  TODO(balancing)).
- **Abbruch per Rechtsklick** im Klick-Equipping (Auswahl bleibt bis zur
  gültigen Kachel bestehen).

### Phase 2 — Artefakte (P2c)

**Umgesetzt:**
- `ArtifactData`/`ArtifactsDB` (5 Artefakte mit Trade-offs, alles TODO(balancing)):
  Überladungs-Relais (+40 % Tempo/−25 % max. Hülle), Instabiler Resonanzkern
  (+100 % Schaden/10 % Chance auf 3 Hülle Selbstschaden je eigenem Treffer —
  Nutzerbeschluss: „vielleicht ist 10 % zu viel, die Testruns zeigen es“;
  Build für kräftige Kanonen mit geringer Feuerrate), Aegis-Inverter (Reflektor
  +100 %/Schildregen 0 — negativer Regenerator wird an der Nutzung geklemmt),
  Schrott-Alchemist (+50 % Kill-Credits/−50 % Knotenbelohnung), Kaskaden-
  Kondensator (Splash-Radius +80 %/−10 % Tempo)
- `RunState.owned_artifacts` mit `add_artifact`/`has_artifact`/`artifact_effect`,
  lückenlos in `reset_run()`, Leak-Audit erweitert
- Vergabe: 1 aus 3 noch nicht besessener Artefakte, **verkettete Picker nach
  den Knoten 5 und 11** (erst Chip-Picker, dann Artefakt-Picker) — Nutzer-
  beschluss 5 + 11 ersetzt die ursprünglichen 5 + 9 (Kollision mit Werft-Knoten 9);
  keine Credits-Ausweichoption im Artefakt-Picker
- Bot: `ARTIFACT_PREFS` je Strategie (Präferenz, sonst Zufall); Gamelog:
  Angebot + Erwerb je Knoten, `artifacts_final`

**Offen in Phase 2:** P2d Messreihe 3 (8 Strategien × 5 Runs über 16 Knoten,
davon je Block 2 Zufall-Runs; Gamelog-Meta mit `filler`-Flag).

**Bewusste Abweichung:** Esc/Spielmenü pausiert (Spec §3 verbietet taktische Pause) —
auf expliziten Nutzerwunsch, umgesetzt als `Engine.time_scale = 0` (UI bleibt bedienbar).

**Bewusste Abweichung (Stil-Umbau):** Spec §3 beschreibt einen düster-dreckigen
Art-Deco-**Pixel**-Stil (Nearest-Neighbor, Dithering, Ruß/Abrieb) — Nutzerwunsch
ersetzt ihn durch einen **geometrischen Art-Déco-Vektorstil** (scharfe Polygon-
formen, Messing-Doppellinien, Sunburst-Motive, kein Blur/Glow). Mechaniken,
Balancing, Datenstrukturen und Architektur unverändert; Hitboxen bleiben durch
transparente Platzhalter-Texturen in den früheren Texturmaßen exakt identisch.
Zentrale Kapselung: `ui/artdeco.gd` (Palette, Rahmen-/Button-Styles, Zeichenhelfer).
Offen in Phase 3: Sternenkarte/Run-Navigation (Knoten-Medaillons), Ionenschmiede.

**Offen in Phase 1:** erste Bot-Messreihe (9 Runs) & gemeinsame Auswertung
(Ökonomie, Softlocks, Balancing-Stellschrauben als TODO(balancing)).

## §8b Editor-Freundlichkeits-Umbau (MR7, laufend)

**Ziel:** Daten → `.tres`, Screens → `.tscn` — Layout/Daten direkt im Godot-Editor
anpassbar, ohne GDScript. Grundsatz: **APIs und Spielverhalten unverändert**,
gdparse 0 Fehler pro Commit, visuelle Abnahme per Screenshot.

**Phase A — Daten → `.tres` (abgeschlossen):**
- `data/enemies/` (5 Gegnerprofile), `data/groups/` (6 Gruppen mit
  `EnemyGroupEntry`-Unterressourcen), `data/weapons/` (7), `data/items/` (10),
  `data/chips/` (8), `data/artifacts/` (5) — 41 `.tres` gesamt
- Neu: `EnemyGroupData`/`EnemyGroupEntry` (nur `@export`); `ChipData`/`ArtifactData`
  von RefCounted auf `Resource` + `@export` umgestellt
- DB-Skripte = Loader mit Cache (`DataLoader.load_dir`, export-sicher mit
  `.remap`-Toleranz, alphabetisch sortiert); APIs identisch
- Preise der Items sind final in den `.tres` (Preisfaktor 0,85 eingerechnet)
- **Chip-Kanon (TODO(mr7) ERLEDIGT):** Die Mechanik liest ALLE Chip-Werte aus
  den `.tres` (`value_a`/`value_b` je `effect_id`, via `_chip_value`/
  `_apply_chip_opts`); die ehemaligen `ChipsDB`-Konstanten sind entfernt —
  ein Wert, eine Stelle (Inspector)
- **Hitbox-Invariante (Pixel-Umbau, M2):** keine transparenten Platzhalter mehr —
  Hitboxen/Schilde/Mündungen sind an die **echten Sprite-Maße** synchronisiert
  (`texture.get_size()` × Anzeige-Scale, siehe §3). Die Texturmaße-Kette bleibt
  die Invariante: IDs und Werte der Daten sind identisch geblieben

**Phase B — Screens → `.tscn` (ABGESCHLOSSEN, M6):** start_screen, game_menu,
chip_picker, artifact_picker, **tooltip, controls_view, hud, shipyard** als
`.tscn` mit @tool-Deco-Klassen (`DecoDivider`, `DecoButton`, `DecoPanel` —
zeichnen bereits im Editor; `DecoPanel` mit `bg_color`/`frame_inset`/
`content_margin`/`border_width` im Inspector konfigurierbar). HUD (M6b):
komplette Struktur als Szenen-Knoten (Kopf-Streifen, drei Panels, Boss-Balken,
Chip-Banner) mit StyleBox-SubResources im Inspector; `hud.gd` hält nur Logik +
dynamische Befüllung (Stats/Crew/Kacheln aus der Szene einsammeln, Crew-Texte
weiterhin aus `CrewDB`). Werft (M6c): statischer Rahmen als Szene,
Angebots-Karten weiterhin dynamisch per Code (pro Besuch neu aufgebaut).
battle/main bleibt Logik-Skript. Strikte Regel Spec §5 bleibt: `setup()` vor
`add_child()`. Gezeichnete Ornamente (`artdeco.gd`) bleiben Skript, hängen aber
an editor-editierbaren Knoten.
**Verifikations-Pflicht (M6):** neben gdparse (0 Fehler) zusätzlich headless
Godot (`--import --editor` + Laufzeit) — gdparse findet keine Scope-Fehler
(Beispiel: undeclared `i` in `get_slot_info`) und keine Laufzeit-Fehler
(Beispiel: `chip.mechanic_text` → `chip.description` nach dem .tres-Umbau,
gefunden per Bot-Smoke-Run über Kampf + Werft + Chips).

**Phase C — Daten & Systeme (ABGESCHLOSSEN, M8, Nutzerbeschluss „alles nach .tres"):**
- **M8a RunConfigData:** ALLE Balancing-Zahlen in `data/run_config.tres`
  (Start-Credits, Knotenzahl, Knotenbelohnung, Credits-Fallback, Kampf-Rampe
  ENEMY_*/Rampen, Notfall-Sicherung, Werft: Reparatur/Reroll/Inflation/Karten,
  Tier-Staffelung). `RunState.config` lädt sie; die Konstanten in
  `run_state`/`battlefield`/`weapon_data`/`main`/`shipyard` sind entfernt.
- **M8b CrewRoleData:** Crew in `data/crew/*.tres` (5 Plätze);
  `CrewDB` ist Loader.
- **M9a Crew-Anbindung (Nutzerbeschluss „beide Kanäle“):** `CrewRoleData`
  um `bonus_stat`/`bonus_percent` (Kanal 1 — StatModifier in
  `RunState.reset_run`, flat oder Prozent) und `bonus_effect_id` (Kanal 2 —
  Wirtschaftseffekt über neuen `RunState.crew_effect`-Accessor;
  `effect_total` summiert Items + Artefakte + Crew). Alle `bonus_value`
  bleiben +0 (neutral, Balancing geparkt) — Bot-Messreihen unberührt.
- **M8c NodeEventData:** 16 Knoten in `data/nodes/*.tres` (Typ kampf/boss,
  chip_after/artifact_after/shipyard_after); `NodeEventsDB`-Loader;
  `main.SHIPYARD_AFTER_NODES`/`CHIP_NODES`/`ARTIFACT_NODES` entfernt.
- **M8d systems/:** `combat_system` (Zonen-Rampen), `economy_system`
  (Knotenbelohnung, Inflation), `map_system` (Knoten-Auskünfte) als reale,
  zustandslose Module; `morale_system`/`reputation_system`/`meta_base_system`
  als dokumentierte Phase-3-Stubs (neutral — Messreihen vergleichbar).
  Bewusst KEINE Autoloads: Run-Zustand bleibt in RunState.
- **M8e/M9b Debug-Overlay:** F1 öffnet `scenes/ui/debug_overlay.tscn` —
  jede .tscn-Ansicht direkt laden, Credits/Hülle setzen (Entwicklungswerkzeug).
  M9b-Fix: `main/main.tscn` ist aus der Ansichtenliste ausgeschlossen (laden
  erzeugte ein Spiel-im-Spiel, dessen Main F1 fraß — Overlay schloss nicht);
  neuer Button "Overlay schließen (F1)" neben "Vorschau schließen".
  M9c-Fix: Vorschau-CanvasLayers werden ÜBER das Overlay gehoben (Layer + 61)
  und das Overlay-UI ausgeblendet, solange eine Vorschau offen ist — Vorschau
  frei sichtbar; F1-Zyklus: offen+Vorschau → Panel, offen → zu. Auch
  `debug_overlay.tscn` selbst ist aus der Liste ausgeschlossen.
- **M10 Sternenkarte (Nutzerbeschluss: ersetzt die lineare Knotenfolge):**
  `SectorMapData`/`NodeMapData` (data/maps/sector_1+2.tres, Presets via
  `tools/gen_sector_map.py`) — 15 Knoten je Sektor als Nachbarschafts-Graph.
  Bewegung frei auf Nachbarn (Schrittdistanz 1), abgeschlossene Knoten lösen
  nichts erneut aus. Sichtbarkeit: STATION/REPAIR_YARD erst ab BFS-Distanz <= 2
  (sonst "?"-Marker), Debug-Umschalter im F1-Overlay + "Neuen 15-Knoten-Sektor
  würfeln" (MapSystem.generate_sector). Kampf-Rampe über Fortschritt
  (abgeschlossene Knoten + 1); Boss am Sektor-Ende mit FESTEN Werten (nur
  boss_hp_mult, keine Rampe). STATION = bestehende Werft; REPAIR_YARD und
  WRECK (Loot vs. Hinterhalt nach Gewichten) als neue Szenen. Die linearen
  Knotendaten (data/nodes/, NodeEventData/NodeEventsDB) sind entfernt.
- **M11 Mechanik-Registry (Nutzerbeschluss „Registry + Logik, Artefakte mit
  dabei“):** `systems/mechanics.gd` (class_name Mechanics) sammelt ALLE
  Mechanik-IDs an EINEM Ort — Kategorien waffen/items/chips/crew/artefakte,
  je Eintrag id/name/text/params/wirkort; die WERTE bleiben in den .tres
  (Kanon M7a/M8a). Dump: `tools/dump_mechanics.tscn` (headless Godot,
  als Szene — der --script-Modus lädt keine Autoloads) schreibt
  `docs/mechanics.json` (committed); `tools/gen_data_doc.py` liest das JSON
  (Fallback: .tres-Parsing). M11b zieht die Logik (Waffen-match, Chip-opts,
  Effekt-Kanäle) nach — player_ship/battlefield/run_state rufen dann nur
  noch `Mechanics.*` auf.
