# Ion Saber

Sci-Fi-Roguelike-Shoot'em'up als spielbarer Prototyp, gebaut mit **Godot 4** (Ziel: 4.7.2).

Ein Raumschiff, Gegner von oben — der Fokus liegt nicht auf präzisem Ausweichen, sondern auf **Kombinationen und Synergien** von Stats, Items und Waffen (Brotato-artig): 3 Waffen-Slots mit Tier-Merging, ein Shop zwischen den Wellen, 9 skalierbare Stats mit Hülle/Schild/Reflektor-System.

## Spielen

1. Projekt in Godot 4.x öffnen (`project.godot`)
2. Starten (F5)
3. Steuerung: **WASD / Pfeiltasten** — alles feuert automatisch

## Architektur (Kurzform)

- `scripts/core/` — Stat-System, Daten-Resourcen und DB-Klassen für Items, Waffen, Gegner
- `scripts/autoload/` — Event-Bus (`Events`) und Run-State (`RunState`)
- `scenes/` — Main, Player, Enemy, Projektile, HUD, Shop
- `assets/` — SVG-Platzhalter-Sprites (frei austauschbar)

Details und Erweiterungsleitfaden: [DESIGN.md](DESIGN.md)
