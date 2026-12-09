# Ion Saber

Sci-Fi-Roguelite-Auto-Battler in **Godot 4** (GDScript, 2D) — Neuaufbau ab Stand 0.

> Leitsatz: „FTL-Struktur fürs Grobe, Brotato-Builds fürs Feine, schnelle Auto-Gefechte
> mit Fokus auf Build und Risiko.“

Kein präzises Bullet-Hell-Ausweichen: Waffen feuern selbstständig, Schiffe stehen fest,
Spannung entsteht aus Build-Wahl, Synergien und Effekt-Dichte. Der Spieler entscheidet
zwischen den Gefechten (Knotenwahl, Käufe, Sockel, Schmiede).

## Phase 1 (aktueller Umfang)

- Auto-Kampf ohne Timer: Sieg = alle Gegner besiegt, Niederlage = Hülle 0;
  Notfall-Sicherung ab 90 s (eskalierender Gegner-Schaden)
- Perspektivisches Kampffeld: eigenes Schiff links unten (4 sichtbare Waffenslots),
  Gegner rechts oben gestaffelt — keine Schiffsbewegung
- Startauswahl 1 aus 7 Waffen (Tier I), 4 Waffenslots, Kauf + Auto-Merging + Slot-voll-Regel
- Lineare 10-Knoten-Testzone mit 6 festen Gegnergruppen inkl. Overlord-Verband (Knoten 10)
- Tempo-Stufen 1× / 2× / 4×, Screenshake (bei 2×/4× gedämpft), Pixel-VFX
- Simulations-Bot (F9, 4×) + JSONL-Gamelog mit `node_type`-Snapshots und Log-Hygiene

Phase 2 (geplant): Chips & Sockel-Progression, Items mit Trade-offs, Regelbrecher-Artefakte.
Phase 3 (geplant): Ionenschmiede, Sternenkarte mit Knotenwahl, Wirtschafts-Verifikation.

## Steuerung

| Taste | Wirkung |
|---|---|
| F5 | Spiel starten (Godot-Editor) |
| 1 / 2 / 4 | Tempo 1× / 2× / 4× |
| F9 | Simulations-Bot an/aus (4×) |

## Technik

- Logisch 1280×720, `canvas_items`-Stretch (Fenster 2560×1440), Nearest-Neighbor, code-erzeugtes UI
- Autoloads: `Events` (Signal-Bus), `RunState` (zentraler Run-Zustand, atomarer `reset_run()`)
- Datenbanken als `static var` + `_build()` (`core/`), strikt `setup()` vor `add_child()`
- Tag-Platzhalter-Konvention: `# TODO(tags): [...]` in allen Datenklassen (Spec §2.5)

## Struktur

```
autoload/   Events, RunState
core/       Stat-/Waffen-/Gegner-Datenbanken und Datenklassen
battle/     Kampffeld, Schiffe, Projektile, VFX
ui/         Code-erzeugte Ansichten (Start, Werft, HUD, Endscreen)
bot/        Simulations-Bot
gamelog/    JSONL-Gamelog
docs/       Zusammenfassung der Gesamtspezifikation
```

Die verbindliche Spec liegt als Google-Dokument vor („Ion Saber – Gesamtspezifikation
(Neuaufbau ab Stand 0)“); `docs/SPEZIFIKATION.md` fasst sie zusammen.
