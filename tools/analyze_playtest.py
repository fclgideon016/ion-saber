#!/usr/bin/env python3
"""Auswertung für playtest_log.jsonl (Messreihe 3, Spec §5/§8).

Nutzung:
    python3 tools/analyze_playtest.py <pfad>/playtest_log.jsonl [weitere.jsonl ...]

Nur Python-Stdlib. Gibt je Strategie aus:
  - Sieg-Raten (Strategie-Runs vs. Filler/Zufall-Runs getrennt)
  - Endstand: Ø Endknoten, Ø Credits, Ø Kills, Ø Rest-Hülle
  - Kredit-Kurve: Ø Credits bei Werft-Eintritt/Austritt, Ø un ausgegeben
  - Chip-Verteilung: Anteil der Chips auf Build-Kernwaffen
  - Artefakt-Verteilung je Strategie
  - Diagnosen (Watchdog/Stuck/SLOT VOLL) und Niederlage-Profile

Die Kernwaffen-Mengen spiegeln AutoPilot.BUILDS (debug/autopilot.gd) —
bei Änderungen dort bitte hier mitziehen (bewusst dupliziert, damit das
Skript ohne Godot läuft).
"""
import json
import sys
from collections import Counter, defaultdict

# Kernwaffen je Build (Sync mit AutoPilot.BUILDS &"weapons").
CORE_WEAPONS = {
    "krit_durchschlag": {"rail_beschleuniger", "phasen_lanze"},
    "flaeche_schrott": {"streusalven_werfer", "impuls_repeater"},
    "schild_spiegel": {"siphon_pulsar", "bogen_emitter"},
    "tempo_kaskade": {"taktischer_taktgeber", "impuls_repeater"},
}
BUILD_POLICIES = list(CORE_WEAPONS.keys())
POLICY_LABELS = {
    "tempo_kauf": "TEMPO-KAUF",
    "sustain": "SUSTAIN",
    "spar": "SPAR",
    "krit_durchschlag": "KRIT-DURCHSCHLAG",
    "flaeche_schrott": "FLÄCHEN-SCHROTT",
    "schild_spiegel": "SCHILD-SPIEGEL",
    "tempo_kaskade": "TEMPO-KASKADE",
    "zufall": "ZUFALL",
}


def load_runs(paths):
    runs = []
    for path in paths:
        with open(path, encoding="utf-8") as fh:
            for line in fh:
                line = line.strip()
                if line:
                    try:
                        runs.append(json.loads(line))
                    except json.JSONDecodeError as exc:
                        print(f"  ! Zeile übersprungen ({path}): {exc}")
    return runs


def fmt_pct(part, whole):
    return f"{100.0 * part / whole:5.1f} %" if whole else "    —  "


def avg(values):
    return sum(values) / len(values) if values else 0.0


def main():
    if len(sys.argv) < 2:
        print(__doc__)
        sys.exit(1)
    runs = load_runs(sys.argv[1:])
    bot_runs = [r for r in runs if r.get("meta", {}).get("bot")]
    print(f"Runs gesamt: {len(runs)}  (Bot: {len(bot_runs)}, manuell: {len(runs) - len(bot_runs)})")
    if not bot_runs:
        return

    # --- 1) Sieg-Raten je Strategie (Strategie-Runs vs. Filler getrennt) ---
    print("\n== Sieg-Raten je Strategie ==")
    groups = defaultdict(lambda: {"strat": [0, 0], "filler": [0, 0]})
    for r in bot_runs:
        meta = r.get("meta", {})
        pol = meta.get("policy", "?")
        key = "filler" if meta.get("filler") else "strat"
        groups[pol][key][1] += 1
        if r.get("end", {}).get("victory"):
            groups[pol][key][0] += 1
    for pol, label in POLICY_LABELS.items():
        if pol not in groups:
            continue
        s, f = groups[pol]["strat"], groups[pol]["filler"]
        print(f"  {label:18s} Strategie: {s[0]:2d}/{s[1]:2d} ({fmt_pct(s[0], s[1])})"
              f"   Filler/Zufall: {f[0]:2d}/{f[1]:2d} ({fmt_pct(f[0], f[1])})")
    all_s = [groups[p]["strat"] for p in BUILD_POLICIES if p in groups]
    if all_s:
        won = sum(x[0] for x in all_s)
        total = sum(x[1] for x in all_s)
        print(f"  {'BUILD-GESAMT':18s} Strategie: {won:2d}/{total:2d} ({fmt_pct(won, total)})")

    # --- 2) Endstand je Strategie (nur Strategie-Runs) ---
    print("\n== Endstand (nur Strategie-Runs) ==")
    print(f"  {'Strategie':18s} {'Sieg%':>6s} {'Knoten':>6s} {'Credits':>8s} {'Kills':>6s} {'Hülle%':>7s}")
    for pol, label in POLICY_LABELS.items():
        sel = [r for r in bot_runs if r.get("meta", {}).get("policy") == pol
               and not r.get("meta", {}).get("filler")]
        if not sel:
            continue
        wins = sum(1 for r in sel if r.get("end", {}).get("victory"))
        nodes = [float(r["end"].get("node", 0)) for r in sel]
        creds = [float(r["end"].get("credits", 0)) for r in sel]
        kills = [float(r["end"].get("kills", 0)) for r in sel]
        hulls = [float(r["end"].get("hull", 0)) for r in sel if r.get("end", {}).get("hull", 0) >= 0]
        print(f"  {label:18s} {fmt_pct(wins, len(sel))} {avg(nodes):6.1f} {avg(creds):8.1f}"
              f" {avg(kills):6.1f} {avg(hulls):7.1f}")

    # --- 3) Kredit-Kurve: Werft before/after + End-Credits ---
    print("\n== Kredit-Kurve (Werft eintritt→austritt, Ø je Strategie-Run) ==")
    for pol, label in POLICY_LABELS.items():
        sel = [r for r in bot_runs if r.get("meta", {}).get("policy") == pol
               and not r.get("meta", {}).get("filler")]
        if not sel:
            continue
        before, after, ends = [], [], []
        for r in sel:
            for n in r.get("nodes", []):
                sy = n.get("shipyard")
                if not sy:
                    continue
                if isinstance(sy.get("before"), dict):
                    before.append(float(sy["before"].get("credits", 0)))
                if isinstance(sy.get("after"), dict):
                    after.append(float(sy["after"].get("credits", 0)))
            ends.append(float(r.get("end", {}).get("credits", 0)))
        print(f"  {label:18s} eintritt {avg(before):6.1f}  austritt {avg(after):6.1f}"
              f"  verbraucht {avg(before) - avg(after):6.1f}  End-Credits {avg(ends):6.1f}"
              f"  (max {max(ends) if ends else 0:.0f})")

    # --- 4) Chips auf Kernwaffen (chips_final slot → letzte Waffenliste) ---
    print("\n== Chip-Verteilung: Anteil auf Build-Kernwaffen ==")
    for pol in BUILD_POLICIES:
        label = POLICY_LABELS[pol]
        sel = [r for r in bot_runs if r.get("meta", {}).get("policy") == pol
               and not r.get("meta", {}).get("filler")]
        if not sel:
            continue
        core_n = total = 0
        chip_counts = Counter()
        for r in sel:
            weapons = []
            for n in reversed(r.get("nodes", [])):
                sy = n.get("shipyard") or {}
                snap = n.get("after") or n.get("before") or sy.get("after") or sy.get("before")
                if isinstance(snap, dict) and snap.get("weapons"):
                    weapons = snap["weapons"]
                    break
            chips = r.get("chips_final", [])
            for chip in chips:
                total += 1
                chip_counts[chip.get("id", "?")] += 1
                slot = int(chip.get("slot", -1))
                if 0 <= slot < len(weapons):
                    wid = weapons[slot].get("id")
                    if wid in CORE_WEAPONS[pol]:
                        core_n += 1
        tops = ", ".join(f"{c}×{k}" for k, c in chip_counts.most_common(4))
        print(f"  {label:18s} {core_n}/{total} auf Kernwaffe ({fmt_pct(core_n, total)})  Chips: {tops}")

    # --- 5) Artefakte je Strategie ---
    print("\n== Artefakte (Erwerbungen je Strategie) ==")
    for pol, label in POLICY_LABELS.items():
        sel = [r for r in bot_runs if r.get("meta", {}).get("policy") == pol
               and not r.get("meta", {}).get("filler")]
        if not sel:
            continue
        counts = Counter(a for r in sel for a in r.get("artifacts_final", []))
        if counts:
            tops = ", ".join(f"{c}×{k}" for k, c in counts.most_common())
            print(f"  {label:18s} {tops}")

    # --- 6) Diagnosen + Niederlage-Profile ---
    print("\n== Diagnosen (Watchdog/Stuck/SLOT VOLL/…) ==")
    diag = Counter(d.get("kind", "?") for r in bot_runs for d in r.get("diagnostics", []))
    if diag:
        for kind, count in diag.most_common():
            print(f"  {kind:20s} {count}")
    else:
        print("  keine")
    losses = [r for r in bot_runs if not r.get("end", {}).get("victory")]
    if losses:
        print(f"\n== Niederlage-Profile ({len(losses)} Runs) ==")
        by_pol = defaultdict(list)
        for r in losses:
            by_pol[r.get("meta", {}).get("policy", "?")].append(r)
        for pol, rs in by_pol.items():
            nodes = [float(r["end"].get("node", 0)) for r in rs]
            kills = [float(r["end"].get("kills", 0)) for r in rs]
            print(f"  {POLICY_LABELS.get(pol, pol):18s} {len(rs)}×  Ø Endknoten {avg(nodes):5.1f}"
                  f"  Ø Kills {avg(kills):6.1f}")


if __name__ == "__main__":
    main()
