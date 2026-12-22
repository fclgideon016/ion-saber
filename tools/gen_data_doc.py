#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Erzeugt docs/DATEN-UEBERSICHT.md aus den .tres-Ressourcen (data/) und
crew_db.gd — garantiert synchron zum Ist-Stand.

Aufruf:  python3 tools/gen_data_doc.py   (aus dem Repo-Root)
Nutzung: Nach jeder Daten-Aenderung neu generieren und committen.
"""
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA = os.path.join(ROOT, "data")
OUT = os.path.join(ROOT, "docs", "DATEN-UEBERSICHT.md")
MECH_JSON = os.path.join(ROOT, "docs", "mechanics.json")


def load_mechanics():
    """Laedt docs/mechanics.json (M11-Dump aus systems/mechanics.gd).

    Liefert (kategorien, eintraege) oder (None, None), wenn der Dump
    fehlt — dann faellt das Skript auf .tres-Parsing zurueck.
    """
    import json
    if not os.path.exists(MECH_JSON):
        return None, None
    with open(MECH_JSON, encoding="utf-8") as f:
        doc = json.load(f)
    return doc.get("kategorien", []), doc.get("eintraege", [])


def mech_by_category(eintraege, kat):
    return [e for e in eintraege or [] if e.get("kategorie") == kat]


def fmt_params(params):
    if not params:
        return "—"
    return ", ".join("%s = %s" % (k, v) for k, v in params.items())

STAT_NAMES = [
    "Schaden", "Krit-Chance", "Krit-Schaden", "Angriffstempo", "Hülle",
    "Schild", "Schildregen", "Reflektor", "Hüllenregen",
]


def parse_resource(path):
    """Parst eine .tres: Top-Level-Keys + SubResources (Liste von Dicts)."""
    top, subs, cur = {}, [], None
    for line in open(path, encoding="utf-8"):
        line = line.strip()
        m = re.match(r"\[sub_resource", line)
        if m:
            cur = {}
            subs.append(cur)
            continue
        if line.startswith("[resource]"):
            cur = top
            continue
        m = re.match(r'(\w+)\s*=\s*(.+)', line)
        if m and cur is not None:
            key, val = m.group(1), m.group(2)
            if key == "script":
                continue
            cur[key] = val.strip()
    return top, subs


def fmt_dict(s):
    """Formatiert einen Godot-Dict-String ({"k": v, ...}) als `k = v`-Liste."""
    s = s.strip()
    if s.startswith("{"):
        s = s[1:]
    if s.endswith("}"):
        s = s[:-1]
    out = []
    for part in s.split(", "):
        part = part.strip()
        if not part:
            continue
        if ": " in part:
            k, v = part.split(": ", 1)
            out.append("%s = %s" % (k.strip().strip('&"'), v))
        else:
            out.append(part.strip('&"'))
    return ", ".join(out)


def unquote(v, default=""):
    m = re.match(r'^&?"(.*)"$', v.strip())
    return m.group(1) if m else (v.strip() if v else default)


def num(v):
    return float(v)


def fmt_mods(mods):
    if not mods:
        return "—"
    parts = []
    for m in mods:
        stat = STAT_NAMES[int(m.get("stat", "0"))] if m.get("stat") is not None else "?"
        bits = []
        flat = num(m.get("flat", "0"))
        pct = num(m.get("percent", "0"))
        if flat:
            bits.append("%+g" % flat)
        if pct:
            bits.append("%+g %%" % pct)
        parts.append("%s: %s" % (stat, ", ".join(bits) if bits else "+0"))
    return "; ".join(parts)


def collect(folder):
    out = []
    for name in sorted(os.listdir(os.path.join(DATA, folder))):
        if name.endswith(".tres"):
            top, subs = parse_resource(os.path.join(DATA, folder, name))
            out.append((top, subs))
    return out


def main():
    lines = []
    a = lines.append
    a("# Daten-Übersicht — Waffen, Items, Artefakte, Chips, Crew")
    a("")
    a("> **Automatisch generiert** durch `tools/gen_data_doc.py` aus den")
    a("> `.tres`-Ressourcen (`data/`) und `core/crew_db.gd` — Stand: dieses Commit.")
    a("> Nach Daten-Änderungen neu generieren: `python3 tools/gen_data_doc.py`.")
    a(">")
    a("> **Anpassen:** Werte im Godot-Editor ändern (FileSystem-Dock → `data/…` →")
    a("> Inspector) oder die `.tres` direkt als Text editieren. Chips: die Werte")
    a("> `value_a`/`value_b` sind die EINE Quelle der Wahrheit (Kanon, M7a).")
    a(">")
    a("> **Mechanik-Registry (M11):** Alle Mechanik-IDs sind gesammelt in")
    a("> `systems/mechanics.gd`; dieser Text nutzt den Dump `docs/mechanics.json`")
    a("> (generiert via `tools/dump_mechanics.gd`, headless Godot). Fehlt der Dump,")
    a("> fällt das Skript auf `.tres`-Parsing zurück.")
    a("")

    kat_labels, eintraege = load_mechanics()
    if eintraege is not None:
        a("## Mechanik-Registry (systems/mechanics.gd, M11) — Übersicht")
        a("")
        a("| Kategorie | Einträge | Wirkung |")
        a("|---|---:|---|")
        for kat in kat_labels:
            grp = mech_by_category(eintraege, kat["id"])
            orte = sorted({e["wirkort"].split(" (")[0].split(" →")[0] for e in grp})
            a("| %s | %d | %s |" % (kat["label"], len(grp), "; ".join(orte)))
        a("")

    # ---- Waffen ------------------------------------------------------------
    a("## Waffen (data/weapons)")
    a("")
    a("Basis-DPS = `base_damage × shots_per_second` (vor Tier-, Stat- und")
    a("Chip-Boni). Sockel je Tier: **T1 = 1, T2 = 2, T3 = 2, T4 = 3**")
    a("(`weapon_data.gd`, global).")
    a("")
    a("| ID | Name | Schaden | Schüsse/s | Basis-DPS | Preis T1 | Muster | Proj. | Mechanik |")
    a("|---|---|---:|---:|---:|---:|---|---:|---|")
    for top, _ in collect("weapons"):
        dmg = num(top.get("base_damage", "0"))
        sps = num(top.get("shots_per_second", "0"))
        a("| `%s` | %s | %g | %g | %g | %s | %s | %s | %s |" % (
            unquote(top.get("id")), unquote(top.get("display_name")),
            dmg, sps, dmg * sps, top.get("price", "?"),
            unquote(top.get("pattern", "—")), top.get("projectiles", "1"),
            unquote(top.get("mechanic_id", "—"))))
    a("")
    a("### Waffen-Mechaniken im Detail")
    a("")
    waffen_mech = mech_by_category(eintraege, "waffen") if eintraege is not None else None
    if waffen_mech:
        for e in waffen_mech:
            a("- **%s** (`%s`): %s" % (e["name"], e["id"], e["text"]))
            a("  — Parameter: `%s` — wirkt in: %s" % (fmt_params(e["params"]), e["wirkort"]))
    else:
        for top, _ in collect("weapons"):
            mid = top.get("mechanic_id", "")
            if mid and mid != '&""':
                params = fmt_dict(top.get("mechanic_params", ""))
                a("- **%s** (%s): %s — Parameter: `%s`" % (
                    unquote(top.get("display_name")), unquote(mid),
                    unquote(top.get("mechanic_text")), params))
    a("")
    a("### Tier-Staffelung (global, `core/weapon_data.gd`)")
    a("")
    a("| Tier | Schaden × | Schüsse/s × | Preis × | Sockel |")
    a("|---|---:|---:|---:|---:|")
    for i, (d, s, p, sock) in enumerate(zip(
            ["1.0", "1.6", "2.4", "3.4"], ["1.0", "1.12", "1.25", "1.4"],
            ["1.0", "1.8", "3.2", "5.6"], [1, 2, 2, 3]), 1):
        a("| T%d | %s | %s | %s | %d |" % (i, d, s, p, sock))
    a("")

    # ---- Chips -------------------------------------------------------------
    a("## Chips (data/chips) — Sockel an Waffen, 8 Stück")
    a("")
    a("`value_a` / `value_b` sind die EINE Quelle der Wahrheit (Kanon M7a) —")
    a("der Kampfcode liest ausschließlich diese Werte (`_chip_value`).")
    a("")
    a("| ID | Name | effect_id | value_a | value_b | Wirkung (Tooltip) |")
    a("|---|---|---|---:|---:|---|")
    for top, _ in collect("chips"):
        a("| `%s` | %s | `%s` | %g | %g | %s |" % (
            unquote(top.get("id")), unquote(top.get("display_name")),
            unquote(top.get("effect_id")), num(top.get("value_a", "0")),
            num(top.get("value_b", "0")), unquote(top.get("description", ""))))
    a("")
    a("### Chip-Wirkung je effect_id (Code-Zuordnung, M7a/M11)")
    a("")
    chip_mech = mech_by_category(eintraege, "chips") if eintraege is not None else None
    if chip_mech:
        a("| effect_id | Parameter | wirkt in |")
        a("|---|---|---|")
        for e in chip_mech:
            a("| `%s` | %s | %s |" % (e["id"], fmt_params(e["params"]), e["wirkort"]))
    else:
        a("| effect_id | value_a | value_b | wirkt in |")
        a("|---|---|---|---|")
        a("| `crit` | +Krit-Chance (Punkte) | +Krit-Schaden (Punkte) | `battlefield.hit_enemy` |")
        a("| `slow` | Gegner-Tempo −% | Dauer (s) | `battlefield.hit_enemy` |")
        a("| `splash` | +% Schaden als Splash | — | `battlefield.hit_enemy` |")
        a("| `shield_pierce` | ignoriert % des Schilds | — | `battlefield.hit_enemy` |")
        a("| `lifesteal` | % des Schadens heilt | Heil-Cap pro Kampf | `battlefield.hit_enemy` |")
        a("| `tempo` | +% Angriffstempo (Waffe) | −% Schaden (Trade-off) | `player_ship._try_fire` |")
        a("| `cascade` | jeder N-te Schuss | −% Fremd-Abklingzeit | `player_ship._try_fire` |")
        a("| `resonance` | +% Schaden je Treffer | max. Stapel je Kampf | `player_ship`/`battlefield` |")
    a("")

    # ---- Items -------------------------------------------------------------
    a("## Items (data/items) — Werft-Kauf, stapelbar")
    a("")
    a("Preise sind FINAL (0,85-Preisfaktor eingerechnet); Werft-Inflation")
    a("+10 % pro erreichtem Knoten kommt obendrauf.")
    a("")
    a("| ID | Name | Preis | Max-Stapel | Modifier (flat / %) | Effekt |")
    a("|---|---|---:|---:|---|---|")
    for top, subs in collect("items"):
        eff = unquote(top.get("effect_id", ""))
        eff_s = "`%s` (%s)" % (eff, top.get("effect_value", "?")) if eff and eff != '""' else "—"
        a("| `%s` | %s | %s | %s | %s | %s |" % (
            unquote(top.get("id")), unquote(top.get("display_name")),
            top.get("price", "?"), top.get("max_stacks", "?"),
            fmt_mods(subs), eff_s))
    a("")

    # ---- Artefakte ---------------------------------------------------------
    a("## Artefakte (data/artifacts) — einmalig pro Run, starker Trade-off")
    a("")
    a("| ID | Name | Modifier | Verhaltens-Effekte (`effects`) |")
    a("|---|---|---|---|")
    for top, subs in collect("artifacts"):
        fx = top.get("effects", "")
        fx = ("`%s`" % fmt_dict(fx)) if fx and fx != "{}" else "—"
        a("| `%s` | %s | %s | %s |" % (
            unquote(top.get("id")), unquote(top.get("display_name")),
            fmt_mods(subs), fx))
    a("")
    a("Beschreibungen der Artefakte:")
    a("")
    for top, _ in collect("artifacts"):
        a("- **%s**: %s" % (unquote(top.get("display_name")),
                            unquote(top.get("description", ""))))
    a("")

    # ---- Crew (M8b: .tres, M9a: Mechanik-Anbindung) --------------------------
    a("## Crew (data/crew) — 5 feste Plätze")
    a("")
    a("Seit M9a ist die Crew-Mechanik angebunden (Nutzerbeschluss: **beide Kanäle**).")
    a("Jeder Platz hat einen **Stat-Kanal** (`bonus_stat` = StatType-Index, wirkt als")
    a("StatModifier — flat oder Prozent je `bonus_percent`) und einen")
    a("**Wirtschaftskanal** (`bonus_effect_id` wie bei Items, wirkt über")
    a("`RunState.effect_total`). Alle Werte sind aktuell +0 (neutral, Balancing")
    a("geparkt) — im Inspector hochsetzen und sie wirken sofort.")
    a("")
    a("| Platz | ID | Name | Rolle | Bonus-Text | Stat-Kanal | Art | Effekt | Wert |")
    a("|---|---|---|---|---|---|---|---|---:|")
    stat_names = {"0": "Schaden", "1": "Krit-Chance", "2": "Krit-Schaden",
                  "3": "Angriffstempo", "4": "Hülle", "5": "Schild",
                  "6": "Schildregen", "7": "Reflektor", "8": "Hüllenregen"}
    crew = collect("crew")
    crew.sort(key=lambda cr: cr[0].get("id", ""))
    for i, (top, _) in enumerate(crew, 1):
        bs = str(top.get("bonus_stat", "-1")).strip()
        bp = str(top.get("bonus_percent", "true")).strip().lower() == "true"
        eff = unquote(top.get("bonus_effect_id", ""))
        a("| %d | `%s` | %s | %s | %s | %s | %s | %s | %+g |" % (
            i, unquote(top.get("id")), unquote(top.get("display_name")),
            unquote(top.get("role")), unquote(top.get("bonus_text")),
            stat_names.get(bs, "—"),
            ("+X %" if bp else "+X flat") if bs != "-1" else "—",
            ("`%s`" % eff) if eff else "—",
            num(top.get("bonus_value", "0"))))
    a("")

    # ---- RunConfig (M8a) ------------------------------------------------------
    a("## Run-Konfiguration (data/run_config.tres) — globale Balancing-Werte")
    a("")
    top, _ = parse_resource(os.path.join(ROOT, "data", "run_config.tres"))
    a("| Feld | Wert | Bedeutung |")
    a("|---|---:|---|")
    meaning = {
        "starting_credits": "Start-Credits", "nodes_per_zone": "Knoten pro Zone",
        "node_credit_reward": "Knotenbelohnung (Basis)", "chip_credits_fallback": "Credits-Fallback bei vollen Sockeln",
        "enemy_damage_start": "Gegner-Schaden Knoten 1", "enemy_damage_end": "Gegner-Schaden bis ramp_late_from",
        "enemy_damage_late_end": "Gegner-Schaden Zonen-Ende", "ramp_late_from": "Beginn der steilen Rampe",
        "enemy_hp_early_mult": "Gegner-HP Knoten 1", "ramp_early_to": "Ende des Früh-HP-Anlaufs",
        "enemy_hp_late_mult": "Gegner-HP Zonen-Ende", "boss_hp_mult": "Boss-HP-Zusatzmultiplikator",
        "emergency_time": "Notfall-Sicherung ab (s)", "emergency_step": "Notfall-Stufe (s)",
        "emergency_bonus": "Notfall-Bonus je Stufe", "repair_amount": "Werft: Reparatur-Chunk (HP)",
        "repair_cost": "Werft: Reparatur-Preis", "price_growth": "Werft-Inflation je Knoten",
        "card_count": "Werft-Karten je Angebot",
    }
    for k in sorted(top.keys()):
        v = unquote(top[k])
        a("| `%s` | %s | %s |" % (k, v, meaning.get(k, "—")))
    a("| `reroll_costs` | %s | Werft: Reroll-Staffel |" % top.get("reroll_costs", "—"))
    a("| `tier_damage_mult` | %s | Waffen: Schaden je Tier |" % top.get("tier_damage_mult", "—"))
    a("| `tier_sps_mult` | %s | Waffen: Schüsse/s je Tier |" % top.get("tier_sps_mult", "—"))
    a("| `tier_price_mult` | %s | Waffen: Preis je Tier |" % top.get("tier_price_mult", "—"))
    a("| `tier_sockets` | %s | Waffen: Sockel je Tier |" % top.get("tier_sockets", "—"))
    a("")

    # ---- Sternenkarte (M10) ----------------------------------------------------
    a("## Sternenkarte (data/maps) — 15 Knoten je Sektor, freie Bewegung")
    a("")
    a("Nachbarschafts-Graph pro Sektor; Bewegung nur auf verbundene Knoten.")
    a("STATION/REPAIR_YARD sind erst ab BFS-Distanz <= 2 identifiziert (Fog-of-War,")
    a("Debug-Abschaltung im F1-Overlay). Boss an Knoten 15 mit FESTEN Werten")
    a("(nur boss_hp_mult, keine Kampf-Rampe — Nutzerbeschluss M10).")
    a("")
    type_de = {"battle": "Kampf", "station": "Werft (Station)",
               "repair_yard": "Reparaturhof", "wreck": "Wrack"}
    for map_file in sorted(os.listdir(os.path.join(ROOT, "data", "maps"))):
        if not map_file.endswith(".tres"):
            continue
        top, subs = parse_resource(os.path.join(ROOT, "data", "maps", map_file))
        a("### Sektor %s (%s)" % (top.get("sector_index", "?"), map_file))
        a("")
        a("| Knoten | Typ | Chip-Picker | Artefakt-Picker | Boss | WRECK Loot/Kampf | Nachbarn |")
        a("|---:|---|---|---|---|---|---|")
        for nd in subs:
            loot = nd.get("wreck_loot_weight", "")
            combat = nd.get("wreck_combat_weight", "")
            wreck = "%s / %s" % (loot, combat) if "wreck" in nd.get("type", "") else "—"
            nbs = nd.get("neighbors", "—")
            m = re.match(r"Array\[int\]\(\[([^\]]*)\]\)", nbs)
            if m:
                nbs = m.group(1)
            a("| %s | %s | %s | %s | %s | %s | %s |" % (
                nd.get("node_index", "?"),
                type_de.get(nd.get("type", "battle").strip('&"'), nd.get("type", "?")),
                "ja" if nd.get("chip_after") == "true" else "—",
                "ja" if nd.get("artifact_after") == "true" else "—",
                "ja" if nd.get("boss") == "true" else "—",
                wreck,
                nbs))
        a("")

    # ---- Anpassungs-Orte ---------------------------------------------------
    a("## Schnell-Referenz: Was passe ich WO an?")
    a("")
    a("| Was | Ort |")
    a("|---|---|")
    a("| Waffen-Basiswerte, Muster, Mechanik | `data/weapons/*.tres` (Inspector) |")
    a("| Tier-Staffelung, Kampf-Rampe, Start-Credits, Zone | `data/run_config.tres` (Inspector, M8a) |")
    a("| Item-Preise, -Modifier, Stapel | `data/items/*.tres` (Inspector) |")
    a("| Chip-Werte + Tooltips | `data/chips/*.tres` (Inspector) — EINE Quelle |")
    a("| Artefakt-Boni/-Effekte | `data/artifacts/*.tres` (Inspector) |")
    a("| Crew (Namen, Rollen, künftige Boni) | `data/crew/*.tres` (Inspector, M8b) |")
    a("| Gegner-Profile / Gegnergruppen | `data/enemies/*.tres` / `data/groups/*.tres` |")
    a("| Sektor-Graph (Typen, Folgen, WRECK-Gewichte) | `data/maps/sector_*.tres` (Inspector, M10) — Presets via `tools/gen_sector_map.py` |")
    a("| Kampf-/Wirtschafts-Formeln (nur Logik, keine Werte) | `systems/*.gd` (M8d) |")
    a("| Chip-Inventar (6 Slots) | `autoload/run_state.gd` → `CHIP_INVENTORY_MAX` |")
    a("")
    a("Nach Änderungen: `python3 tools/gen_data_doc.py` laufen lassen und die")
    a("Aktualisierung mitscommitten — so bleibt diese Datei die verlässliche Referenz.")

    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w", encoding="utf-8") as f:
        f.write("\n".join(lines) + "\n")
    print("geschrieben:", OUT)


if __name__ == "__main__":
    main()
