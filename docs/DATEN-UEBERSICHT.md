# Daten-Übersicht — Waffen, Items, Artefakte, Chips, Crew

> **Automatisch generiert** durch `tools/gen_data_doc.py` aus den
> `.tres`-Ressourcen (`data/`) und `core/crew_db.gd` — Stand: dieses Commit.
> Nach Daten-Änderungen neu generieren: `python3 tools/gen_data_doc.py`.
>
> **Anpassen:** Werte im Godot-Editor ändern (FileSystem-Dock → `data/…` →
> Inspector) oder die `.tres` direkt als Text editieren. Chips: die Werte
> `value_a`/`value_b` sind die EINE Quelle der Wahrheit (Kanon, M7a).
>
> **Mechanik-Registry (M11):** Alle Mechanik-IDs sind gesammelt in
> `systems/mechanics.gd`; dieser Text nutzt den Dump `docs/mechanics.json`
> (generiert via `tools/dump_mechanics.gd`, headless Godot). Fehlt der Dump,
> fällt das Skript auf `.tres`-Parsing zurück.

## Mechanik-Registry (systems/mechanics.gd, M11) — Übersicht

| Kategorie | Einträge | Wirkung |
|---|---:|---|
| Waffen-Mechaniken | 7 | Mechanics.fire_weapon |
| Item-Effekte | 9 | RunState.effect_total; RunState.stats |
| Chip-Effekte | 8 | Mechanics.apply_cascade; Mechanics.chip_damage_mult; battlefield.hit_enemy |
| Crew-Boni | 5 | Mechanics.crew_stat_modifiers; RunState.effect_total |
| Artefakt-Effekte | 5 | Mechanics.splash_radius; RunState.effect_total; RunState.stats; battlefield.hit_enemy |

## Waffen (data/weapons)

Basis-DPS = `base_damage × shots_per_second` (vor Tier-, Stat- und
Chip-Boni). Sockel je Tier: **T1 = 1, T2 = 2, T3 = 2, T4 = 3**
(`weapon_data.gd`, global).

| ID | Name | Schaden | Schüsse/s | Basis-DPS | Preis T1 | Muster | Proj. | Mechanik |
|---|---|---:|---:|---:|---:|---|---:|---|
| `bogen_emitter` | Bogen-Emitter | 10 | 0.85 | 8.5 | 35 | chain | 1 | chain_jump |
| `impuls_repeater` | Impuls-Repeater | 12 | 1.2 | 14.4 | 30 | single | 1 | rhythm_salvo |
| `phasen_lanze` | Phasen-Lanze | 9 | 1 | 9 | 40 | beam | 1 | focus_escalation |
| `rail_beschleuniger` | Schwerer Rail-Beschleuniger | 36 | 0.4 | 14.4 | 45 | single | 1 | armor_piercing |
| `siphon_pulsar` | Siphon-Pulsar | 9 | 0.95 | 8.55 | 35 | single | 1 | siphon |
| `streusalven_werfer` | Streusalven-Werfer | 4 | 0.9 | 3.6 | 40 | random_targets | 4 | splitter_focus |
| `taktischer_taktgeber` | Taktischer Taktgeber | 8 | 1.25 | 10 | 30 | single | 1 | impulse_cascade |

### Waffen-Mechaniken im Detail

- **Bogen-Emitter — Ketten-Übersprung** (`chain_jump`): Ketten-Übersprung: Springt auf bis zu 2 weitere Gegner über (je 65 % Schaden); jeder Übersprung überlädt das Ziel leicht (+15 % Schaden beim nächsten Treffer auf dieses Ziel).
  — Parameter: `jump_mult = 0.65, max_jumps = 2` — wirkt in: Mechanics.fire_weapon → battlefield (Ketten-Treffer)
- **Impuls-Repeater — Rhythmus-Salve** (`rhythm_salvo`): Rhythmus-Salve: Jeder 4. Schuss feuert eine Doppelsalve (2x 80 % Schaden) und erhöht das Angriffstempo dieser Waffe bis Kampfende um +3 % (max. +30 %).
  — Parameter: `every_n = 4, salvo_mult = 0.8, tempo_max = 30.0, tempo_per_proc = 3.0` — wirkt in: Mechanics.fire_weapon (Doppelsalve + tempo_bonus)
- **Phasen-Lanze — Fokus-Eskalation** (`focus_escalation`): Fokus-Eskalation: Jeder ununterbrochene Treffer auf dasselbe Ziel steigert den Schaden um +20 % pro Stapel (max. +100 %); bei Zielwechsel bleibt die Hälfte der Stapel erhalten.
  — Parameter: `keep_on_switch = 0.5, max_stacks = 5, stack_bonus = 20.0` — wirkt in: Mechanics.fire_weapon (fire_beam + focus_stacks)
- **Schwerer Rail-Beschleuniger — Panzerbrecher-Impuls** (`armor_piercing`): Panzerbrecher-Impuls: +40 % Schaden gegen gegnerische Schilde; durchbricht ein Schuss ein Schild oder zerstört einen Gegner, wird die laufende Abklingzeit sofort um 50 % verkürzt.
  — Parameter: `shield_bonus_pct = 40.0` — wirkt in: Mechanics.fire_weapon (opts) + battlefield.hit_enemy (Schildbonus) + battlefield (Cooldown-Rabatt)
- **Siphon-Pulsar — Energie-Absaugung** (`siphon`): Energie-Absaugung: Stellt pro Treffer 2 eigenes Schild wieder her; bei bereits vollem Schild wird der Überschuss als +6 Bonus-Schaden auf denselben Treffer entladen.
  — Parameter: `overflow_bonus_damage = 6.0, siphon_gain = 2.0` — wirkt in: Mechanics.fire_weapon (opts) + battlefield.hit_enemy (Schild-Gewinn/Überschuss)
- **Streusalven-Werfer — Splitter-Fokus** (`splitter_focus`): Splitter-Fokus: Feuert 4 Mikro-Projektile auf zufällige Ziele; treffen mindestens 3 Projektile dasselbe Ziel, löst dort eine Sekundär-Detonation (10 Flächenschaden an allen Gegnern) aus.
  — Parameter: `detonation_damage = 10.0, detonation_min_hits = 3, projectiles = 4` — wirkt in: Mechanics.fire_weapon (Volley) + battlefield._splitter_check (Detonation)
- **Taktischer Taktgeber — Impuls-Kaskade** (`impulse_cascade`): Impuls-Kaskade: Jeder 3. Schuss verkürzt die laufende Abklingzeit der Waffe im nächsten Slot um 25 % (bei Solo-Waffe die eigene nächste Abklingzeit um 25 %).
  — Parameter: `cooldown_cut_pct = 25.0, every_n = 3` — wirkt in: Mechanics.fire_weapon → Mechanics.next_runtime (Cooldown-Kürzung)

### Tier-Staffelung (global, `core/weapon_data.gd`)

| Tier | Schaden × | Schüsse/s × | Preis × | Sockel |
|---|---:|---:|---:|---:|
| T1 | 1.0 | 1.0 | 1.0 | 1 |
| T2 | 1.6 | 1.12 | 1.8 | 2 |
| T3 | 2.4 | 1.25 | 3.2 | 2 |
| T4 | 3.4 | 1.4 | 5.6 | 3 |

## Chips (data/chips) — Sockel an Waffen, 8 Stück

`value_a` / `value_b` sind die EINE Quelle der Wahrheit (Kanon M7a) —
der Kampfcode liest ausschließlich diese Werte (`_chip_value`).

| ID | Name | effect_id | value_a | value_b | Wirkung (Tooltip) |
|---|---|---|---:|---:|---|
| `brecher_chip` | Brecher-Chip | `shield_pierce` | 35 | 0 | Diese Waffe ignoriert 35 % des Gegner-Schilds. |
| `kaskaden_chip` | Kaskaden-Chip | `cascade` | 4 | 20 | Jeder 4. Schuss dieser Waffe verkürzt die laufende Abklingzeit ALLER anderen Waffen um 20 %. |
| `krit_chip` | Krit-Chip | `crit` | 10 | 25 | +10 Krit-Chance und +25 Krit-Schaden für diese Waffe. |
| `kryo_chip` | Kryo-Chip | `slow` | 12 | 2 | Treffer dieser Waffe verlangsamen das Angriffstempo des Ziels um 12 % für 2 s (Cap: ein Slow pro Ziel). |
| `resonanz_chip` | Resonanz-Chip | `resonance` | 5 | 10 | Jeder Treffer erhöht den Schaden dieser Waffe bis Kampfende um +5 % (max. 10 Stapel, Reset bei Kampfstart). |
| `saug_chip` | Saug-Chip | `lifesteal` | 8 | 40 | 8 % des Schadens dieser Waffe heilen die Hülle (max. 40 HP pro Kampf). |
| `splitter_chip` | Splitter-Chip | `splash` | 25 | 0 | Treffer dieser Waffe verursachen zusätzlich 25 % ihres Schadens als Splash an angrenzenden Gegnern. |
| `turbo_chip` | Turbo-Chip | `tempo` | 15 | 10 | +15 % Angriffstempo für diese Waffe, aber −10 % Schaden. |

### Chip-Wirkung je effect_id (Code-Zuordnung, M7a/M11)

| effect_id | Parameter | wirkt in |
|---|---|---|
| `shield_pierce` | pierce_pct = 35.0 | battlefield.hit_enemy (Schild-Absorption) |
| `cascade` | cut_pct = 20.0, every_n = 4 | Mechanics.apply_cascade (nach dem Schuss, kein Selbst-Trigger) |
| `crit` | chance_bonus = 10.0, dmg_bonus = 25.0 | battlefield.hit_enemy (globaler Krit-Roll + Bonus aus opts) |
| `slow` | dauer_s = 2.0, slow_pct = 12.0 | battlefield.hit_enemy → EnemyShip.apply_chip_slow |
| `resonance` | max_stapel = 10.0, pro_stapel_pct = 5.0 | Mechanics.chip_damage_mult (Multiplikator) + battlefield.hit_enemy (Stapel +1) |
| `lifesteal` | cap_pro_kampf = 40.0, heil_pct = 8.0 | battlefield.hit_enemy (Heilung mit Kampf-Cap) |
| `splash` | splash_pct = 25.0 | battlefield.hit_enemy → _chip_splash (Basis-Radius 120 px) |
| `tempo` | schaden_malus_pct = 10.0, tempo_pct = 15.0 | Mechanics.chip_damage_mult (Schadens-Malus) + Abklingzeit-Tick (Mechanics.chip_tempo_pct) |

## Items (data/items) — Werft-Kauf, stapelbar

Preise sind FINAL (0,85-Preisfaktor eingerechnet); Werft-Inflation
+10 % pro erreichtem Knoten kommt obendrauf.

| ID | Name | Preis | Max-Stapel | Modifier (flat / %) | Effekt |
|---|---|---:|---:|---|---|
| `bergungs_scanner` | Bergungs-Scanner | 20 | 5 | Hülle: -5 | `credits_mult` (0.1) |
| `fokus_linse` | Fokus-Linse | 27 | 5 | Krit-Schaden: +18 %; Schaden: +5 %; Angriffstempo: -4 % | — |
| `fracht_gondel` | Fracht-Gondel | 22 | 5 | Schild: -4 | `credits_mult` (0.15) |
| `knoten_manifest` | Knoten-Manifest | 26 | 5 | Hülle: -6 | `node_reward_mult` (0.2) |
| `kondensator_bank` | Kondensator-Bank | 24 | 5 | Schild: +10; Schildregen: +1; Hülle: -5 | — |
| `notfall_reparaturdrohne` | Notfall-Reparaturdrohne | 24 | 5 | Hüllenregen: +1.2; Hülle: +8; Schildregen: -0.8 | — |
| `reaktiv_panzerung` | Reaktiv-Panzerung | 26 | 5 | Hülle: +12; Hüllenregen: +0.8; Angriffstempo: -3 % | — |
| `reflektor_spiegelplatte` | Reflektor-Spiegelplatte | 22 | 5 | Reflektor: +12; Schild: +6; Schaden: -3 % | — |
| `turbinen_injektor` | Turbinen-Injektor | 26 | 5 | Angriffstempo: +10 %; Krit-Schaden: -4 % | — |
| `uebertaktete_zieloptik` | Übertaktete Zieloptik | 27 | 5 | Schaden: +8 %; Krit-Chance: +5; Schild: -4 | — |

## Artefakte (data/artifacts) — einmalig pro Run, starker Trade-off

| ID | Name | Modifier | Verhaltens-Effekte (`effects`) |
|---|---|---|---|
| `aegis_inverter` | Aegis-Inverter | Reflektor: +100 %; Schildregen: -100 | — |
| `instabiler_resonanzkern` | Instabiler Resonanzkern | Schaden: +100 % | `self_damage_chance = 10.0, self_damage = 3.0` |
| `kaskaden_kondensator` | Kaskaden-Kondensator | Angriffstempo: -10 % | `splash_radius = 0.8` |
| `schrott_alchemist` | Schrott-Alchemist | — | `kill_credits = 0.5, node_reward = -0.5` |
| `ueberladungs_relais` | Überladungs-Relais | Angriffstempo: +40 %; Hülle: -25 % | — |

Beschreibungen der Artefakte:

- **Aegis-Inverter**: Reflektor +100 % — erlittener Schaden wird zur Hälfte zurückgespiegelt; dafür fällt der Schildregen auf 0.
- **Instabiler Resonanzkern**: +100 % Schaden; jeder eigene Treffer hat 10 % Chance, 3 Hülle Selbstschaden zu verursachen (Build für kräftige Kanonen mit geringer Feuerrate).
- **Kaskaden-Kondensator**: Splitter-Splash-Radius +80 %, aber Angriffstempo −10 %.
- **Schrott-Alchemist**: +50 % Credits je Abschuss, aber −50 % Knotenbelohnung.
- **Überladungs-Relais**: +40 % Angriffstempo, aber −25 % maximale Hülle.

## Crew (data/crew) — 5 feste Plätze

Seit M9a ist die Crew-Mechanik angebunden (Nutzerbeschluss: **beide Kanäle**).
Jeder Platz hat einen **Stat-Kanal** (`bonus_stat` = StatType-Index, wirkt als
StatModifier — flat oder Prozent je `bonus_percent`) und einen
**Wirtschaftskanal** (`bonus_effect_id` wie bei Items, wirkt über
`RunState.effect_total`). Alle Werte sind aktuell +0 (neutral, Balancing
geparkt) — im Inspector hochsetzen und sie wirken sofort.

| Platz | ID | Name | Rolle | Bonus-Text | Stat-Kanal | Art | Effekt | Wert |
|---|---|---|---|---|---|---|---|---:|
| 1 | `funker` | T. Idris | Funker | +0 % Credits | — | — | `credits_mult` | +0 |
| 2 | `ingenieur` | R. Okonkwo | Ingenieur | +0 % Hüllenregen | Hüllenregen | +X % | — | +0 |
| 3 | `kapitaen` | B. Vega | Kapitän | +0 % Schaden | Schaden | +X % | — | +0 |
| 4 | `navigator` | J. Ara | Navigator | +0 % Schildregen | Schildregen | +X % | — | +0 |
| 5 | `waffenoffizier` | S. Marlowe | Waffenoffizier | +0 % Angriffstempo | Angriffstempo | +X % | — | +0 |

## Run-Konfiguration (data/run_config.tres) — globale Balancing-Werte

| Feld | Wert | Bedeutung |
|---|---:|---|
| `boss_hp_mult` | 4.0 | Boss-HP-Zusatzmultiplikator |
| `card_count` | 4 | Werft-Karten je Angebot |
| `chip_credits_fallback` | 30 | Credits-Fallback bei vollen Sockeln |
| `emergency_bonus` | 0.4 | Notfall-Bonus je Stufe |
| `emergency_step` | 15.0 | Notfall-Stufe (s) |
| `emergency_time` | 90.0 | Notfall-Sicherung ab (s) |
| `enemy_damage_end` | 0.48 | Gegner-Schaden bis ramp_late_from |
| `enemy_damage_late_end` | 0.80 | Gegner-Schaden Zonen-Ende |
| `enemy_damage_start` | 0.30 | Gegner-Schaden Knoten 1 |
| `enemy_hp_early_mult` | 0.35 | Gegner-HP Knoten 1 |
| `enemy_hp_late_mult` | 1.8 | Gegner-HP Zonen-Ende |
| `node_credit_reward` | 10 | Knotenbelohnung (Basis) |
| `nodes_per_zone` | 16 | Knoten pro Zone |
| `price_growth` | 0.1 | Werft-Inflation je Knoten |
| `ramp_early_to` | 6 | Ende des Früh-HP-Anlaufs |
| `ramp_late_from` | 10 | Beginn der steilen Rampe |
| `repair_amount` | 120.0 | Werft: Reparatur-Chunk (HP) |
| `repair_cost` | 60 | Werft: Reparatur-Preis |
| `reroll_costs` | Array[int]([12, 25]) | — |
| `starting_credits` | 40 | Start-Credits |
| `tier_damage_mult` | Array[float]([1.0, 1.6, 2.4, 3.4]) | — |
| `tier_price_mult` | Array[float]([1.0, 1.8, 3.2, 5.6]) | — |
| `tier_sockets` | Array[int]([1, 2, 2, 3]) | — |
| `tier_sps_mult` | Array[float]([1.0, 1.12, 1.25, 1.4]) | — |
| `wreck_loot_mult` | 4.0 | — |
| `reroll_costs` | Array[int]([12, 25]) | Werft: Reroll-Staffel |
| `tier_damage_mult` | Array[float]([1.0, 1.6, 2.4, 3.4]) | Waffen: Schaden je Tier |
| `tier_sps_mult` | Array[float]([1.0, 1.12, 1.25, 1.4]) | Waffen: Schüsse/s je Tier |
| `tier_price_mult` | Array[float]([1.0, 1.8, 3.2, 5.6]) | Waffen: Preis je Tier |
| `tier_sockets` | Array[int]([1, 2, 2, 3]) | Waffen: Sockel je Tier |

## Sternenkarte (data/maps) — 15 Knoten je Sektor, freie Bewegung

Nachbarschafts-Graph pro Sektor; Bewegung nur auf verbundene Knoten.
STATION/REPAIR_YARD sind erst ab BFS-Distanz <= 2 identifiziert (Fog-of-War,
Debug-Abschaltung im F1-Overlay). Boss an Knoten 15 mit FESTEN Werten
(nur boss_hp_mult, keine Kampf-Rampe — Nutzerbeschluss M10).

### Sektor 1 (sector_1.tres)

| Knoten | Typ | Chip-Picker | Artefakt-Picker | Boss | WRECK Loot/Kampf | Nachbarn |
|---:|---|---|---|---|---|---|
| 1 | Kampf | — | — | — | — | 2, 3 |
| 2 | Wrack | — | — | — | 0.6 / 0.4 | 1, 4, 5 |
| 3 | Kampf | ja | — | — | — | 1, 5, 6 |
| 4 | Werft (Station) | — | — | — | — | 2, 7 |
| 5 | Kampf | — | — | — | — | 2, 3, 7, 8 |
| 6 | Wrack | — | — | — | 0.5 / 0.5 | 3, 8 |
| 7 | Kampf | ja | — | — | — | 4, 5, 9, 10 |
| 8 | Kampf | — | — | — | — | 5, 6, 9 |
| 9 | Reparaturhof | — | — | — | — | 7, 8, 10, 11, 12 |
| 10 | Werft (Station) | — | — | — | — | 7, 9, 12 |
| 11 | Wrack | — | — | — | 0.7 / 0.3 | 9, 12, 13 |
| 12 | Kampf | ja | ja | — | — | 9, 10, 11, 14 |
| 13 | Reparaturhof | — | — | — | — | 11, 14, 15 |
| 14 | Kampf | — | — | — | — | 12, 13, 15 |
| 15 | Kampf | — | — | ja | — | 13, 14 |

### Sektor 2 (sector_2.tres)

| Knoten | Typ | Chip-Picker | Artefakt-Picker | Boss | WRECK Loot/Kampf | Nachbarn |
|---:|---|---|---|---|---|---|
| 1 | Kampf | — | — | — | — | 2, 3 |
| 2 | Wrack | — | — | — | 0.4 / 0.6 | 1, 4, 5 |
| 3 | Kampf | ja | — | — | — | 1, 5, 6 |
| 4 | Werft (Station) | — | — | — | — | 2, 7 |
| 5 | Kampf | — | — | — | — | 2, 3, 7, 8 |
| 6 | Wrack | — | — | — | 0.5 / 0.5 | 3, 8 |
| 7 | Kampf | — | — | — | — | 4, 5, 9, 10 |
| 8 | Kampf | ja | ja | — | — | 5, 6, 9 |
| 9 | Reparaturhof | — | — | — | — | 7, 8, 10, 11, 12 |
| 10 | Werft (Station) | — | — | — | — | 7, 9, 12 |
| 11 | Wrack | — | — | — | 0.3 / 0.7 | 9, 12, 13 |
| 12 | Kampf | ja | — | — | — | 9, 10, 11, 14 |
| 13 | Reparaturhof | — | — | — | — | 11, 14, 15 |
| 14 | Kampf | ja | ja | — | — | 12, 13, 15 |
| 15 | Kampf | — | — | ja | — | 13, 14 |

## Schnell-Referenz: Was passe ich WO an?

| Was | Ort |
|---|---|
| Waffen-Basiswerte, Muster, Mechanik | `data/weapons/*.tres` (Inspector) |
| Tier-Staffelung, Kampf-Rampe, Start-Credits, Zone | `data/run_config.tres` (Inspector, M8a) |
| Item-Preise, -Modifier, Stapel | `data/items/*.tres` (Inspector) |
| Chip-Werte + Tooltips | `data/chips/*.tres` (Inspector) — EINE Quelle |
| Artefakt-Boni/-Effekte | `data/artifacts/*.tres` (Inspector) |
| Crew (Namen, Rollen, künftige Boni) | `data/crew/*.tres` (Inspector, M8b) |
| Gegner-Profile / Gegnergruppen | `data/enemies/*.tres` / `data/groups/*.tres` |
| Sektor-Graph (Typen, Folgen, WRECK-Gewichte) | `data/maps/sector_*.tres` (Inspector, M10) — Presets via `tools/gen_sector_map.py` |
| Kampf-/Wirtschafts-Formeln (nur Logik, keine Werte) | `systems/*.gd` (M8d) |
| Chip-Inventar (6 Slots) | `autoload/run_state.gd` → `CHIP_INVENTORY_MAX` |

Nach Änderungen: `python3 tools/gen_data_doc.py` laufen lassen und die
Aktualisierung mitscommitten — so bleibt diese Datei die verlässliche Referenz.
