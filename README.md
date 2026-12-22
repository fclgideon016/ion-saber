# Ion Saber

Sci-Fi-Roguelite-**Auto-Battler** in **Godot 4** (GDScript, 2D) — Neuaufbau ab Stand 0.

> Leitsatz: „FTL-Struktur fürs Grobe, Brotato-Builds fürs Feine, schnelle Auto-Gefechte
> mit Fokus auf Build und Risiko."

Kein präzises Bullet-Hell-Ausweichen: Waffen feuern selbstständig, Schiffe stehen fest,
Spannung entsteht aus Build-Wahl, Synergien und Effekt-Dichte. Der Spieler entscheidet
zwischen den Gefechten (Werft-Käufe, Direkt-Upgrades auf die nächste
Tierstufe, Reparatur).

## Aktueller Umfang (Phase 1, Stand M4d)

- **Auto-Kampf ohne Timer:** Sieg = alle Gegner besiegt, Niederlage = Hülle 0;
  Notfall-Sicherung ab 90 s (eskalierender Gegner-Schaden); Todesanimationen für
  Spieler- und Gegnerschiffe; Sieg räumt Projektile (keine nachträglichen Tode)
- **Pixel-Umbau-Layout:** Kampffeld in Seitenansicht 1280×480 (obere 2/3) —
  Spielerschiff links (Bug rechts), Gegner-Staffeln rechts (Bug links);
  unteres 1/3 = HUD dreigeteilt — links „Schiff“ (Hülle/Schild + 9 Stats mit
  Pixel-Symbolen), Mitte „Crew“ (5 feste Plätze), rechts „Waffen“ (4 Slots
  mit Pixel-Icon, Nachlade-Status und Sockel-/Chip-Reihe; Chip-Klick =
  kostenlose Abnahme ins Inventar);
  schlanker Kopf-Streifen (Knoten/Debuff/Tempo/Credits) — alles per Code
  erzeugt. Energie-/Moral-Balken und Drohnen-Slots zurückgestellt (Phase 3)
- **Lebens-/Schildbalken** über regulären Gegnern; großer Art-Deco-**Bossbalken**
  (Name, HP-Zahlen, Schildleiste) beim Overlord-Verband an Knoten 16
- **Rechteck-Hitboxen exakt auf den Sprites**, Sub-Stepping gegen Tunneling bei 2×/4×
- **Lineare 16-Knoten-Testzone** mit 6 festen Gegnergruppen (Spec §2.1);
  Knotenbelohnung +10 Credits pro Sieg; **Gegner-Rampe:** Früh-HP ×0,35
  (Knoten 1–6, für 5–7-s-Eröffnungskämpfe), Spät-HP bis ×1,8 und Spät-Schaden
  0,80 (MR5-Beschlüsse nach Teilstichprobe), **Boss ×4 HP** (Ziel: 17–20 s
  Overlord-Kampf, Validierung offen — 0 Bot-Siege bis Knoten 16)
- **Raumstationen (Werften) an Knoten 3/8/14:** 4 zufällige Karten aus 7 Waffen + 10 Items (17er-Pool),
  Auto-Merging, „SLOT VOLL"-Meldung, Preis-Inflation +10 % pro Knoten,
  Einmal-Reparatur: +120 HP für feste 60 Credits, **1x pro Besuch** (fehlen
  weniger als 120 HP, wird voll geheilt — Nutzerbeschluss nach MR5);
  **Reroll:** Angebot 2x pro Besuch neu mischen, fix 12/25 Credits
  (gekaufte Karten kommen im selben Besuch nicht erneut ins Angebot)
- **Startbildschirm** (Art-Deco) mit 1-aus-7-Waffenwahl inkl. Tooltips,
  **Steuerungs-Ansicht**, **Spielmenü** (Esc + HUD-Button; pausiert zusätzlich
  per `time_scale = 0` — Tooltips bleiben bedienbar), **Vollbild-Standard + F11**
- **Pause-sichere Hover-Tooltips** (Layer 50): Waffen (Tier/Werte/Mechanik) auf
  Startbildschirm/Werft/HUD-Kacheln, Items, Stats, Knoten-Label und **Gegner-Hover**
  mit Live-Werten direkt im Kampffeld
- Tempo-Stufen 1× / 2× / 4×, Screenshake (bei 2×/4× gedämpft), geometrische VFX
- **Geometrischer Art-Déco-Stil (Stil-Umbau):** scharfe Vektor-/Polygon-Formen
  statt Pixel-Art — Schiffe/Gegner als gestufte Deco-Silhouetten mit klarer
  Anatomie (Bug/Rumpf/Flügel/Heck), Flächenschichtung (Schattenkante, Basis,
  Deck, Kern), harten Licht-/Schattenkanten, Messing-Zierleisten, Türmen mit
  Rohren, Triebwerksdüsen und Sunburst-Motiven (per `_draw()` in `ui/artdeco.gd`);
  der Spielerkreuzer zeigt seine 4 Waffen-Aufnahmen (besetzt = ION-leuchtend),
  sternförmige Muzzle-Flashes,
  sechseckige Schild-Ringe, dreieckige Trümmer, dunkle Sternkarte mit Radar-
  Zirkeln und Messing-Doppelrahmen als Kampffeld-Hintergrund; **UI-Rahmenwerk:**
  gestufte Deco-Doppelrahmen (Ziggurat-Ecken, Eck-Rauten, helleres Rahmenband)
  auf allen Panels/Karten/Buttons/Tooltips + Ornament-Trenner (Medallion,
  Strahlen, Dreiecks-Abschlüsse) — alles zentral in `ui/artdeco.gd`; zentrale Palette
  + Rahmen-/Button-Styles im Style-Helper `ui/artdeco.gd`

- **Phase 2 — Chips & Sockel:** 8 Chips (Splitter/Kryo/Brecher/Saug/Krit/Turbo/
  Kaskaden/Resonanz), Sockel-Progression je Waffentier (1/2/2/3), **1-aus-3-Chip-
  Wahl nach den Knoten 2/5/8/11/14** — sind alle Sockel voll, gibt es stattdessen
  +30 Credits; Equipping per Klick auf die HUD-Waffen-Kacheln, Rechtsklick bricht
  ab; Chip-Effekte wirken im Kampf (nur Primärtreffer)
- **Phase 2 — Artefakte:** 5 Artefakte mit Trade-offs (Überladungs-Relais,
  Instabiler Resonanzkern, Aegis-Inverter, Schrott-Alchemist, Kaskaden-
  Kondensator), **1 aus 3 nach den Knoten 5 und 11** — verkettet nach dem
  Chip-Picker; gilt für den gesamten Run

- **Simulations-Bot (F9 oder MENÜ-Button, 8× Tempo)**: 8 Strategien in Blöcken
  à 5 Runs (3 Strategie + 2 Zufall = 40 Runs/Messreihe) — TEMPO-KAUF / SUSTAIN /
  SPAR plus 4 Synergie-Builds (KRIT-DURCHSCHLAG, FLÄCHEN-SCHROTT,
  SCHILD-SPIEGEL, TEMPO-KASKADE) mit gezielten Waffen-/Item-/Chip-/Artefakt-
  Präferenzen; läuft über dieselben UI-Pfade wie ein menschlicher Spieler, mit
  Watchdog gegen Hänger
- **JSONL-Gamelog** (`user://playtest_log.jsonl`): eine Zeile pro Run mit
  Startkonfiguration, Waffen/Items, `node_type`-Snapshots vor/nach
  Knotenwechseln und Werft-Aktionen, Kampfdaten, Dauern, Diagnosen und
  `reset_run()`-Leak-Audit; beim Einschalten des Bots wird das Log frisch
  angelegt (Log-Hygiene). Auswertung: `python3 tools/analyze_playtest.py
  <pfad>/playtest_log.jsonl` (Sieg-Raten je Strategie/Filler, Kredit-Kurve,
  Chip-Verteilung auf Kernwaffen, Artefakte, Diagnosen)

**Noch offen in Phase 1/2:** Messreihe 3 (8 Strategien × 5 Runs über 16 Knoten)
& Auswertung.

Phase 3 (geplant): Ionenschmiede, Sternenkarte mit Knotenwahl.

## Steuerung

Reine **Maussteuerung als Standard** — jeder Spielschritt ist per Klick/Hover erreichbar.

| Eingabe | Wirkung |
|---|---|
| Maus | Run starten, Waffe wählen, Werft-Käufe/Direkt-Upgrades, Reparatur, Menü-Buttons |
| Hover | Pause-sichere Tooltips (Waffen, Items, Stats, Gegner, Knoten) |
| 1 / 2 / 4 | Tempo 1× / 2× / 4× (optional) |
| Esc | Spielmenü öffnen/schließen — pausiert den Kampf (time_scale 0), HUD unten bleibt klickbar |
| F11 | Vollbild an/aus (Standard: Vollbild) |
| F9 | Simulations-Bot an/aus (auch im Spielmenü als BOT-Button) |

## Technik

- Logisch 1280×720, `canvas_items`-Stretch + `keep`-Aspect, **Nearest-Neighbor-
  Filter** (`default_texture_filter=0`, scharfe Pixel-Art auch skaliert),
  Pixel-Sprites aus der deterministischen Pillow-Pipeline `tools/gen_sprites.py`
  (→ `assets/sprites/`, Art-Déco-Palette, austauschbar), komplett code-erzeugtes
  UI, Vollbild als Fenster-Standard
- Autoloads: `Events` (Signal-Bus), `RunState` (zentraler Run-Zustand, atomarer
  `reset_run()`)
- Daten in `data/` als `.tres`-Ressourcen (Editor-Umbau MR7: Gegner, Gruppen,
  Waffen, Items, Chips, Artefakte im Inspektor editierbar); Datenbanken
  (`core/*_db.gd`) sind Loader mit Cache, API unverändert; strikt `setup()` vor `add_child()`
- Screens in `scenes/ui/` als `.tscn` (Editor-Umbau M6: HUD, Werft, Tooltip,
  Steuerung, Spielmenü, Picker, Startbildschirm) — Layout/StyleBoxes direkt im
  Godot-Editor anpassbar; Art-Déco-Komponenten (`DecoPanel`, `DecoButton`,
  `DecoDivider`) sind @tool und zeichnen bereits im Editor
- **Chip-Umsockeln (M5):** Chip-Klick an der Waffen-Kachel nimmt ihn kostenlos
  ins 6-Slot-Inventar im Spielmenü; Inventar-Klick startet den Chip-Modus
  (Menü pausiert den Kampf, HUD bleibt bedienbar) — Klick auf eine Kachel
  mit freiem Sockel setzt ihn ein. Buchung im Gamelog (`chips_unsockets`,
  `chip_inventory_final`); Bots sockeln nie um — Messreihen vergleichbar
- Tag-Platzhalter-Konvention: `# TODO(tags): [...]` in allen Datenklassen (Spec §2.5)
- Stat-System additiv: `(Basis + Flat) × (1 + Prozent ÷ 100)` (Spec §2.8)

## Struktur

```
autoload/   Events, RunState (inkl. config: data/run_config.tres, M8a)
core/       Datenklassen, Datenbank-Loader, Stat-System
data/       .tres-Daten: enemies/ groups/ weapons/ items/ chips/ artifacts/
            crew/ (M8b) maps/ (M10: Sektor-Graphen) + run_config.tres (M8a)
systems/    M8d: combat_system, economy_system, map_system (real) +
            morale_system, reputation_system, meta_base_system (Phase-3-Stubs)
            mechanics.gd (M11): Mechanik-Registry — ALLE Waffen-/Item-/Chip-/
            Crew-/Artefakt-Mechaniken mit Name/Beschreibung/Parametern/Wirkort
assets/     Pixel-Art-Sprites (Art-Déco-Palette, aus tools/gen_sprites.py)
tools/      gen_sprites.py — Pixel-Sprite-Pipeline (Pillow) · gen_data_doc.py —
            Daten-Übersicht-Generator · dump_mechanics.gd — Mechanik-Registry als
            docs/mechanics.json (headless Godot, M11)
battle/     Kampffeld, Schiffe, Projektile, VFX, Hauptszenen-Logik
ui/         Art-Déco-Theme-Helper + Ansichts-Logik + @tool-Deco-Klassen
scenes/ui/  M6/M8: Ansichten als .tscn (siehe Tabelle unten)
docs/       Zusammenfassung der Gesamtspezifikation + Daten-Übersicht
```

## Szenen-Übersicht (M6/M8 — welche .tscn ist welches Fenster?)

| .tscn (`scenes/ui/`) | Fenster/Ansicht |
|---|---|
| `main.tscn` (`scenes/main/`) | Hauptszene: Kampfscreen + alle Overlays |
| `hud.tscn` | Kampf-HUD (unten: Schiffs-Stats, Crew, Waffen; Kopf-Streifen, Boss-Balken) |
| `start_screen.tscn` | Startbildschirm (Waffenwahl) |
| `game_menu.tscn` | Spielmenü (Esc, pausiert) + 6-Slot-Chip-Inventar |
| `shipyard.tscn` | Werft/Raumstation (Karten-Kauf, Reparatur, Reroll) |
| `chip_picker.tscn` | Chip-Picker nach Kampf (P2b1) |
| `artifact_picker.tscn` | Artefakt-Picker (P2c) |
| `controls_view.tscn` | Steuerungs-Ansicht (Tasten-Übersicht) |
| `tooltip.tscn` | Tooltip-Layer (.hover auf HUD/Picker) |
| `star_map.tscn` | **Sternenkarte (M10)**: 15-Knoten-Sektor, freie Bewegung, Fog-of-War |
| `repair_yard.tscn` | Reparaturhof-Knoten (Hülle gegen Credits, M10) |
| `wreck_event.tscn` | Wrack-Knoten (würfelt Loot vs. Hinterhalt, M10) |
| `debug_overlay.tscn` | **F1-Debug-Overlay (M8e)**: Ansichten laden, Credits/Hülle setzen, Karte aufdecken/Sektor würfeln (M10) |

## Editor-Anpassung (M8 — alles im Inspector)

- **Balancing/Zahlen:** `data/run_config.tres` — Start-Credits, Knotenzahl, Kampf-Rampe, Notfall-Sicherung, Werft-Preise, Tier-Staffelung (M8a)
- **Waffen:** `data/weapons/*.tres` (Werte + `mechanic_params` der Waffen-Mechanik)
- **Crew:** `data/crew/*.tres` — Name, Rolle, Bonus-Text; M9-Mechanik: `bonus_stat` (StatType-Index, −1 = aus), `bonus_percent` (Prozent/Flat), `bonus_effect_id` (Wirtschaftseffekt wie bei Items), `bonus_value` (Wert für beide Kanäle, aktuell +0) (M8b/M9a)
- **Sternenkarte:** `data/maps/sector_*.tres` — 15 Knoten je Sektor: Typ (Kampf/Werft/Reparatur/Wrack), Nachbarn, Position, Chip-/Artefakt-Folgen, WRECK-Gewichte, Boss an 15 (M10; Presets via `python3 tools/gen_sector_map.py`)
- **Chips/Items/Artefakte/Gegner:** jeweilige Ordner unter `data/`
- **Formeln (nur Logik):** `systems/*.gd` — Kampf-Rampen, Knotenbelohnung, Inflation (M8d)
- **Debug (F1):** jede .tscn-Ansicht direkt laden (main.tscn + Overlay-Szene selbst ausgeschlossen — keine Rekursion), Credits/Hülle setzen; Vorschau erscheint ÜBER dem Overlay (Overlay-UI ausgeblendet, F1 zurück zum Panel); "Overlay schließen"-Button (M8e/M9b/M9c)

Die verbindliche Spec liegt als Google-Dokument vor („Ion Saber – Gesamtspezifikation
(Neuaufbau ab Stand 0)"); `docs/SPEZIFIKATION.md` fasst sie zusammen.

Alle anpassbaren Werte (Waffen, Items, Artefakte, Chips, Crew) sind tabellarisch in
`docs/DATEN-UEBERSICHT.md` dokumentiert — auto-generiert durch
`python3 tools/gen_data_doc.py`, nach Daten-Änderungen neu generieren und mitscommitten.

**Mechanik-Registry (M11):** Alle Mechanik-IDs (Waffen/Items/Chips/Crew/Artefakte)
sind gesammelt in `systems/mechanics.gd` (Name, Beschreibung, Parameter, Wirkort).
Neue Mechanik: Eintrag ergänzen + Dump neu laufen lassen
(`GodotBinary --headless --path . --script res://tools/dump_mechanics.gd` →
`docs/mechanics.json`) + `python3 tools/gen_data_doc.py`.
