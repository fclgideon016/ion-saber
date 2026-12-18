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
    a("### Chip-Wirkung je effect_id (Code-Zuordnung, M7a)")
    a("")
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

    # ---- Crew --------------------------------------------------------------
    a("## Crew (core/crew_db.gd) — 5 feste Plätze")
    a("")
    a("Nutzerbeschluss (Pixel-Umbau): **Struktur + UI ohne Effekt** — alle Boni")
    a("sind Neutral-Werte (+0 %), Mechanik-Anbindung folgt in Phase 3. Die Crew")
    a("liegt im Gegensatz zum Rest noch als Konstante in `core/crew_db.gd`")
    a("(kein .tres) — dort direkt editieren.")
    a("")
    a("| Platz | ID | Name | Rolle | Bonus-Text | Wert |")
    a("|---|---|---|---|---|---:|")
    src = open(os.path.join(ROOT, "core", "crew_db.gd"), encoding="utf-8").read()
    for i, m in enumerate(re.finditer(
            r'\{"id": &"([^"]+)", "name": "([^"]+)", "role": "([^"]+)",\s*'
            r'"bonus_text": "([^"]*)", "bonus_value": ([0-9.]+)\}', src), 1):
        a("| %d | `%s` | %s | %s | %s | %+g |" % (
            i, m.group(1), m.group(2), m.group(3), m.group(4), float(m.group(5))))
    a("")

    # ---- Anpassungs-Orte ---------------------------------------------------
    a("## Schnell-Referenz: Was passe ich WO an?")
    a("")
    a("| Was | Ort |")
    a("|---|---|")
    a("| Waffen-Basiswerte, Muster, Mechanik | `data/weapons/*.tres` (Inspector) |")
    a("| Tier-Staffelung (alle Waffen) | `core/weapon_data.gd` → `TIER_*` |")
    a("| Item-Preise, -Modifier, Stapel | `data/items/*.tres` (Inspector) |")
    a("| Chip-Werte + Tooltips | `data/chips/*.tres` (Inspector) — EINE Quelle |")
    a("| Artefakt-Boni/-Effekte | `data/artifacts/*.tres` (Inspector) |")
    a("| Crew (Namen, Rollen, künftige Boni) | `core/crew_db.gd` → `CREW` |")
    a("| Gegner-Profile / Gegnergruppen | `data/enemies/*.tres` / `data/groups/*.tres` |")
    a("| Globale Kampf-Staffeln (Früh-/Spät-HP, Boss ×4) | `battle/battlefield.gd` (Konstanten) |")
    a("| Werft: Reparatur 120 HP/60 CR, Reroll 12/25, Inflation +10 % | `ui/shipyard.gd` (Konstanten) |")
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
