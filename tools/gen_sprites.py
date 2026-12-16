#!/usr/bin/env python3
"""Sprite-Generator für Ion Saber (Editor-/Pixel-Umbau).

Erzeugt alle Pixel-Art-Sprites in der projektweiten Art-Déco-Palette
(siehe ui/artdeco.gd) als PNG nach assets/sprites/. Seitenansicht:
Spielerschiff Bug nach rechts, Gegner Bug nach links (wird hier aus der
rechts-facing-Form gespiegelt). Deterministisch, keine Zufälle.

Aufruf:  python3 tools/gen_sprites.py   (aus dem Repo-Root)
Benötigt: Pillow (pip install pillow)
"""

import math
import os
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "sprites")

# ---- Art-Déco-Palette (1:1 aus ui/artdeco.gd) -------------------------------
BG = (0x0d, 0x14, 0x10, 255)          # tiefes Dunkelgrün (Grund)
DARK = (0x10, 0x16, 0x13, 255)        # Umriss/Vertiefung
GUNMETAL = (0x23, 0x2a, 0x2e, 255)    # Rumpf-Basis
GUNMETAL_D = (0x1a, 0x1f, 0x23, 255)  # Rumpf-Schatten (Unterseite)
SLATE = (0x39, 0x42, 0x4a, 255)       # Deck (Licht von oben)
SLATE_D = (0x2c, 0x34, 0x3b, 255)     # Deck-Schatten
BRASS = (0xc8, 0xa8, 0x56, 255)       # poliertes Messing
BRASS_DIM = (0x9e, 0x7e, 0x38, 255)   # verblasstes Messing
PARCHMENT = (0xd9, 0xdd, 0xd2, 255)   # helle Fenster/Schrift
ION = (0x8f, 0xe6, 0xa3, 255)         # Ionenschaden/Triebwerke
ION_D = (0x4f, 0x8f, 0x63, 255)       # Ionenschatten
KINETIC = (0xd8, 0x8a, 0x5a, 255)     # kinetischer Schaden
SHIELD = (0x6f, 0xb6, 0xd8, 255)      # Schild
HULL = (0x79, 0xb1, 0x84, 255)        # Huelle
DANGER = (0xd9, 0x5f, 0x45, 255)      # Explosion
CRIT = (0xff, 0xd9, 0x7a, 255)        # heiße Kernpunkte
WHITE = (0xff, 0xff, 0xff, 255)


class Grid:
    """Kleines Pixel-Canvas mit Spiegel-Helfern (Seitenansicht)."""

    def __init__(self, w, h):
        self.w, self.h = w, h
        self.g = [[None] * w for _ in range(h)]

    def put(self, x, y, c):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.g[y][x] = c

    def hline(self, x0, x1, y, c):
        for x in range(min(x0, x1), max(x0, x1) + 1):
            self.put(x, y, c)

    def rect(self, x0, y0, x1, y1, c):
        for y in range(min(y0, y1), max(y0, y1) + 1):
            self.hline(x0, x1, y, c)

    def span_sym(self, cy, dy, x0, x1, c):
        """Span auf cy-dy UND cy+dy (symmetrische Rumpfhälfte)."""
        self.hline(x0, x1, cy - dy, c)
        if dy:
            self.hline(x0, x1, cy + dy, c)

    def image(self, flip_x=False):
        img = Image.new("RGBA", (self.w, self.h), (0, 0, 0, 0))
        p = img.load()
        for y in range(self.h):
            for x in range(self.w):
                c = self.g[y][x]
                if c is not None:
                    px = (self.w - 1 - x) if flip_x else x
                    p[px, y] = c
        return img

    def outline(self, color=DARK):
        """1-px-Kontur: Nachbarn belegter Pixel, die selbst leer sind."""
        add = []
        for y in range(self.h):
            for x in range(self.w):
                if self.g[y][x] is not None:
                    continue
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < self.w and 0 <= ny < self.h and self.g[ny][nx] is not None:
                        add.append((x, y))
                        break
        for x, y in add:
            self.g[y][x] = color


def save(grid, name, flip_x=False):
    img = grid.image(flip_x)
    os.makedirs(OUT, exist_ok=True)
    img.save(os.path.join(OUT, name))
    print(f"  {name}  {img.size[0]}x{img.size[1]}")


# ---- Spielerschiff (36x22, Bug rechts, 3 Triebwerke, 4 Waffen-Aufnahmen) ----
def player_cruiser():
    W, H, cy = 36, 22, 11
    g = Grid(W, H)
    # Rumpf: langer Sechskant, Bug spitz rechts
    g.hline(4, 33, cy, GUNMETAL)
    g.span_sym(cy, 1, 5, 34, GUNMETAL)
    g.span_sym(cy, 2, 8, 33, GUNMETAL)
    g.span_sym(cy, 3, 13, 32, GUNMETAL)
    g.span_sym(cy, 4, 18, 30, GUNMETAL)
    # Deck oben hell, Bauch unten dunkel (Licht oben links)
    g.span_sym(cy, 1, 6, 30, SLATE)
    g.span_sym(cy, 2, 9, 29, SLATE)
    g.span_sym(cy, 3, 14, 27, SLATE_D)
    g.span_sym(cy, 4, 19, 25, SLATE_D)
    # Bug-Kern (Ion) + Cockpit-Fenster
    g.put(34, cy, ION)
    g.put(33, cy, CRIT)
    g.rect(24, cy - 2, 27, cy - 1, PARCHMENT)
    # Geschwungene Flügel (nach hinten gezogen, symmetrisch)
    g.span_sym(cy, 5, 12, 22, GUNMETAL)
    g.span_sym(cy, 6, 11, 20, GUNMETAL)
    g.span_sym(cy, 7, 10, 17, GUNMETAL)
    g.span_sym(cy, 8, 10, 14, GUNMETAL)
    g.span_sym(cy, 9, 10, 12, GUNMETAL)
    g.span_sym(cy, 6, 12, 18, SLATE_D)
    g.span_sym(cy, 7, 11, 15, SLATE_D)
    # Messing-Zierleiste entlang der Rumpfmitte + Rumpfkante
    g.hline(6, 31, cy, BRASS_DIM)
    g.put(5, cy - 1, BRASS_DIM)
    g.put(5, cy + 1, BRASS_DIM)
    # 3 Heck-Triebwerke (links) mit Ion-Glow
    g.span_sym(cy, 1, 2, 4, GUNMETAL_D)
    g.put(3, cy, GUNMETAL_D)
    g.put(1, cy - 1, ION)
    g.put(1, cy + 1, ION)
    g.put(2, cy - 3, ION_D)
    g.put(2, cy + 3, ION_D)
    # 4 Waffen-Aufnahmen: Flügel ±, Heck ± (besetzt = Ion-leuchtend)
    g.put(13, cy - 7, ION)
    g.put(13, cy + 7, ION)
    g.put(6, cy - 2, ION)
    g.put(6, cy + 2, ION)
    # Brücke oben
    g.rect(16, cy - 6, 20, cy - 6, SLATE)
    g.outline()
    save(g, "player_cruiser.png")


# ---- Gegnertypen (Bug links — rechts-facing entworfen, dann gespiegelt) ----
def schrott_drohne():
    W, H, cy = 24, 16, 8
    g = Grid(W, H)
    g.hline(1, 23, cy, GUNMETAL)
    g.span_sym(cy, 1, 3, 22, GUNMETAL)
    g.span_sym(cy, 2, 6, 20, GUNMETAL)
    g.span_sym(cy, 3, 10, 16, GUNMETAL)
    g.span_sym(cy, 1, 4, 18, SLATE)
    g.span_sym(cy, 2, 7, 16, SLATE_D)
    g.put(23, cy, ION)          # Triebwerk (heckseitig, rechts)
    g.put(22, cy - 1, ION_D)
    g.put(22, cy + 1, ION_D)
    g.hline(2, 5, cy, BRASS_DIM)  # Antennen-/Trim-Linien
    g.put(3, cy - 4, BRASS_DIM)
    g.put(2, cy - 5, BRASS_DIM)
    g.put(3, cy + 4, BRASS_DIM)
    g.put(2, cy + 5, BRASS_DIM)
    g.put(20, cy - 1, PARCHMENT)  # Sensor-Auge
    g.outline()
    save(g, "schrott_drohne.png", flip_x=True)


def korsaren_fregatte():
    W, H, cy = 28, 18, 9
    g = Grid(W, H)
    g.hline(3, 27, cy, GUNMETAL)
    g.span_sym(cy, 1, 4, 26, GUNMETAL)
    g.span_sym(cy, 2, 7, 25, GUNMETAL)
    g.span_sym(cy, 3, 13, 22, GUNMETAL)
    g.span_sym(cy, 1, 5, 22, SLATE)
    g.span_sym(cy, 2, 8, 20, SLATE_D)
    g.span_sym(cy, 3, 14, 18, SLATE_D)
    # Bug-Kanone (kinetisch dunkel, Messing-Mündung)
    g.hline(0, 4, cy, GUNMETAL_D)
    g.put(0, cy, KINETIC)
    # Rücken-Finne
    g.span_sym(cy, 4, 14, 18, GUNMETAL)
    g.span_sym(cy, 5, 15, 17, GUNMETAL)
    g.put(16, cy - 5, BRASS_DIM)
    g.hline(5, 24, cy, BRASS_DIM)
    g.put(27, cy, ION)
    g.put(26, cy - 1, ION_D)
    g.put(26, cy + 1, ION_D)
    g.put(21, cy - 1, PARCHMENT)
    g.outline()
    save(g, "korsaren_fregatte.png", flip_x=True)


def schild_korvette():
    W, H, cy = 30, 20, 10
    g = Grid(W, H)
    # Hex-Rumpf
    g.hline(3, 29, cy, GUNMETAL)
    g.span_sym(cy, 1, 3, 29, GUNMETAL)
    g.span_sym(cy, 2, 4, 28, GUNMETAL)
    g.span_sym(cy, 3, 7, 27, GUNMETAL)
    g.span_sym(cy, 4, 12, 24, GUNMETAL)
    g.span_sym(cy, 1, 4, 25, SLATE)
    g.span_sym(cy, 2, 5, 24, SLATE)
    g.span_sym(cy, 3, 8, 22, SLATE_D)
    g.span_sym(cy, 4, 13, 21, SLATE_D)
    # Schild-Projektoren an der Bugkante (Schild-Blau)
    g.put(2, cy - 1, SHIELD)
    g.put(2, cy + 1, SHIELD)
    g.put(3, cy - 2, SHIELD)
    g.put(3, cy + 2, SHIELD)
    g.put(2, cy, CRIT)
    # Hex-Ring (Messing, dezent versetzt)
    for x, y in ((6, cy - 4), (6, cy + 4), (10, cy - 6), (10, cy + 6),
                 (16, cy - 6), (16, cy + 6), (22, cy - 5), (22, cy + 5)):
        g.put(x, y, BRASS_DIM)
    g.hline(5, 26, cy, BRASS_DIM)
    g.rect(12, cy - 2, 15, cy - 1, PARCHMENT)  # Brückenfenster
    g.put(29, cy, ION)
    g.outline()
    save(g, "schild_korvette.png", flip_x=True)


def artillerie_kreuzer():
    W, H, cy = 36, 22, 11
    g = Grid(W, H)
    # Schwerer Slab-Rumpf
    g.hline(4, 35, cy, GUNMETAL)
    g.span_sym(cy, 1, 4, 34, GUNMETAL)
    g.span_sym(cy, 2, 6, 34, GUNMETAL)
    g.span_sym(cy, 3, 8, 33, GUNMETAL)
    g.span_sym(cy, 4, 13, 32, GUNMETAL)
    g.span_sym(cy, 1, 5, 30, SLATE)
    g.span_sym(cy, 2, 7, 29, SLATE)
    g.span_sym(cy, 3, 9, 27, SLATE_D)
    g.span_sym(cy, 4, 14, 26, SLATE_D)
    # 2 schwere Türme (oben) mit Rohren nach vorn (links)
    for tx in (10, 20):
        g.rect(tx, cy - 7, tx + 6, cy - 5, GUNMETAL)
        g.rect(tx, cy - 7, tx + 6, cy - 6, SLATE)
        g.hline(4, tx - 1, cy - 6, GUNMETAL_D)
        g.put(3, cy - 6, KINETIC)
    g.hline(6, 32, cy, BRASS_DIM)
    g.put(35, cy - 1, ION)
    g.put(35, cy + 1, ION)
    g.rect(24, cy - 2, 27, cy - 1, PARCHMENT)
    g.outline()
    save(g, "artillerie_kreuzer.png", flip_x=True)


def overlord_kreuzer():
    W, H, cy = 40, 24, 12
    g = Grid(W, H)
    g.hline(3, 39, cy, GUNMETAL)
    g.span_sym(cy, 1, 3, 38, GUNMETAL)
    g.span_sym(cy, 2, 5, 37, GUNMETAL)
    g.span_sym(cy, 3, 7, 36, GUNMETAL)
    g.span_sym(cy, 4, 10, 35, GUNMETAL)
    g.span_sym(cy, 5, 14, 33, GUNMETAL)
    g.span_sym(cy, 6, 20, 31, GUNMETAL)
    g.span_sym(cy, 1, 4, 34, SLATE)
    g.span_sym(cy, 2, 6, 33, SLATE)
    g.span_sym(cy, 3, 8, 31, SLATE)
    g.span_sym(cy, 4, 11, 29, SLATE_D)
    g.span_sym(cy, 5, 15, 27, SLATE_D)
    g.span_sym(cy, 6, 21, 25, SLATE_D)
    # Sunburst-Bug: Messing-Strahlen von der Bugspitze
    g.put(0, cy, BRASS)
    g.put(1, cy, BRASS)
    g.put(1, cy - 1, BRASS_DIM)
    g.put(1, cy + 1, BRASS_DIM)
    g.put(0, cy - 2, BRASS_DIM)
    g.put(0, cy + 2, BRASS_DIM)
    g.put(2, cy - 2, BRASS_DIM)
    g.put(2, cy + 2, BRASS_DIM)
    # 3 Türme + Brücke
    for tx in (10, 19, 28):
        g.rect(tx, cy - 9, tx + 4, cy - 7, GUNMETAL)
        g.rect(tx, cy - 9, tx + 4, cy - 8, SLATE)
        g.hline(5, tx - 1, cy - 8, GUNMETAL_D)
        g.put(4, cy - 8, KINETIC)
    g.rect(22, cy - 10, 25, cy - 10, PARCHMENT)  # Brückenfenster
    g.hline(5, 37, cy, BRASS_DIM)
    # 3 Heck-Düsen (rechts)
    for ey in (cy - 3, cy, cy + 3):
        g.rect(37, ey, 39, ey, GUNMETAL_D)
        g.put(39, ey, ION if ey == cy else ION_D)
    g.put(39, cy - 1, ION_D)
    g.put(39, cy + 1, ION_D)
    g.outline()
    save(g, "overlord_kreuzer.png", flip_x=True)


# ---- Projektile / VFX / Icons -----------------------------------------------
def projectile(name, col):
    W, H, cx, cy = 9, 5, 4, 2
    g = Grid(W, H)
    g.hline(0, 8, cy, col)
    g.span_sym(cy, 1, 1, 7, col)
    g.span_sym(cy, 2, 2, 6, col)
    g.rect(3, cy - 1, 5, cy + 1, WHITE)
    g.put(cx, cy, WHITE)
    g.outline(DARK)
    save(g, name)


def explosion_frames():
    """4 Frames 16x16: heller Kern -> Ion/Amber-Blob -> Ring -> Trümmer."""
    cx = cy = 8
    # Frame 0: Blitz-Kern
    g = Grid(16, 16)
    g.rect(cx - 1, cy - 1, cx + 1, cy + 1, WHITE)
    for dx, dy in ((2, 0), (-2, 0), (0, 2), (0, -2)):
        g.put(cx + dx, cy + dy, ION)
    save(g, "explosion_0.png")
    # Frame 1: Blob
    g = Grid(16, 16)
    g.hline(cx - 5, cx + 5, cy, CRIT)
    for dy in (-2, 2):
        g.hline(cx - 4, cx + 4, cy + dy, ION)
    for dy in (-1, 1):
        g.hline(cx - 5, cx + 5, cy + dy, ION)
    g.rect(cx - 2, cy - 2, cx + 2, cy + 2, WHITE)
    for dx, dy in ((6, -2), (6, 2), (-6, -2), (-6, 2)):
        g.put(cx + dx, cy + dy, KINETIC)
    save(g, "explosion_1.png")
    # Frame 2: Ring
    g = Grid(16, 16)
    ring = [(0, 3), (1, 3), (2, 2), (3, 1), (3, 0), (3, -1), (2, -2),
            (1, -3), (0, -3), (-1, -3), (-2, -2), (-3, -1), (-3, 0),
            (-3, 1), (-2, 2), (-1, 3)]
    for dx, dy in ring:
        g.put(cx + dx, cy + dy, DANGER)
    for dx, dy in ((2, 0), (-2, 0), (0, 2), (0, -2)):
        g.put(cx + dx, cy + dy, KINETIC)
    for dx, dy in ((5, -4), (-5, 4), (4, 5), (-4, -5)):
        g.put(cx + dx, cy + dy, BRASS_DIM)
    save(g, "explosion_2.png")
    # Frame 3: Trümmer (verweht)
    g = Grid(16, 16)
    for dx, dy, c in ((7, -1, BRASS_DIM), (-6, 2, BRASS_DIM), (2, 6, KINETIC),
                      (-3, -6, DANGER), (5, 4, DANGER), (-7, -3, KINETIC),
                      (0, -7, ION_D), (0, 7, ION_D)):
        g.put(cx + dx, cy + dy, c)
    save(g, "explosion_3.png")


def drone_icon():
    """12x8 Icon für Drohnen-Slots im HUD."""
    g = Grid(12, 8)
    g.hline(1, 11, 4, GUNMETAL)
    g.hline(3, 10, 3, SLATE)
    g.hline(3, 10, 5, SLATE_D)
    g.hline(2, 7, 2, GUNMETAL)
    g.hline(2, 7, 6, GUNMETAL)
    g.put(0, 4, ION)
    g.put(11, 4, ION_D)
    g.outline()
    save(g, "drone_icon.png")


# ---- Waffen-Icons (20x14, Seitenansicht, Bug rechts) ------------------------
## Je Waffentyp ein Piktogramm (Rumpf Gunmetal, Deck Slate, Messing-Zier,
## Funktionsfarbe = Schadensart/Mechanik). Angezeigt in den HUD-Waffen-Kacheln.

def icon_base(g, cy, x0, x1):
    """Gemeinsamer Gehaeuse-Slab mit Deck-Licht und Messing-Zierlinie."""
    g.rect(x0, cy - 2, x1, cy + 2, GUNMETAL)
    g.hline(x0 + 1, x1 - 1, cy - 2, SLATE)
    g.hline(x0 + 1, x1 - 1, cy + 2, GUNMETAL_D)
    g.hline(x0 + 1, x1 - 1, cy, BRASS_DIM)


def weapon_bogen_emitter():
    """Bogen-Emitter (Ketten-Uebersprung): Bogen + 3 Sprung-Knoten."""
    W, H, cy = 20, 14, 7
    g = Grid(W, H)
    icon_base(g, cy, 8, 17)
    # Bogen: geschwungener Messing-Bogen nach vorn (rechts)
    for i, (x, y) in enumerate(((6, 2), (5, 3), (4, 4), (4, 5), (3, 6), (3, 8),
                                (4, 9), (4, 10), (5, 11), (6, 12))):
        g.put(x, y, BRASS)
    g.hline(4, 8, cy, ION)  # Sehne mit Ion-Kern
    g.put(9, cy, CRIT)
    # 3 Sprung-Knoten (Kette) in Ion
    for x, y in ((13, 2), (16, 7), (13, 12)):
        g.put(x, y, ION)
    g.put(15, 4, ION_D)
    g.put(15, 10, ION_D)
    g.outline()
    save(g, "weapon_bogen_emitter.png")


def weapon_impuls_repeater():
    """Impuls-Repeater (Rhythmus-Salve): Doppellauf + Takt-Marker."""
    W, H, cy = 20, 14, 7
    g = Grid(W, H)
    icon_base(g, cy, 7, 17)
    # Doppellauf nach vorn
    g.rect(2, cy - 3, 8, cy - 2, GUNMETAL_D)
    g.rect(2, cy + 2, 8, cy + 3, GUNMETAL_D)
    g.put(1, cy - 2, ION)
    g.put(1, cy + 2, ION)
    # Rhythmus-Marker (3 Takte) auf dem Gehaeuse
    for x in (10, 13, 16):
        g.put(x, cy - 4, CRIT)
    g.outline()
    save(g, "weapon_impuls_repeater.png")


def weapon_phasen_lanze():
    """Phasen-Lanze (Fokus-Strahl): lange Lanze mit Strahl-Spitze."""
    W, H, cy = 20, 14, 7
    g = Grid(W, H)
    icon_base(g, cy, 9, 17)
    # Lanzen-Schaft (Slate) + Ion-Spitze
    g.rect(3, cy - 1, 9, cy + 1, SLATE)
    g.put(2, cy, ION)
    g.put(1, cy, ION)
    g.put(0, cy, WHITE)
    # Fokus-Strahl-Marker ueber der Spitze
    g.put(2, cy - 3, ION_D)
    g.put(3, cy - 4, ION_D)
    g.put(4, cy - 5, ION_D)
    g.put(2, cy + 3, ION_D)
    g.put(3, cy + 4, ION_D)
    g.put(4, cy + 5, ION_D)
    g.outline()
    save(g, "weapon_phasen_lanze.png")


def weapon_rail_beschleuniger():
    """Schwerer Rail-Beschleuniger (Panzerbrechend): lange Schiene + Kinetik-Kern."""
    W, H, cy = 20, 14, 7
    g = Grid(W, H)
    icon_base(g, cy, 9, 17)
    # Rail-Schienen oben/unten, Geschoss in der Mitte
    g.hline(1, 9, cy - 3, GUNMETAL_D)
    g.hline(1, 9, cy + 3, GUNMETAL_D)
    g.hline(0, 4, cy, KINETIC)
    g.put(5, cy, CRIT)
    # Beschleunigungs-Ringe
    for x in (6, 8):
        g.put(x, cy - 1, BRASS_DIM)
        g.put(x, cy + 1, BRASS_DIM)
    g.outline()
    save(g, "weapon_rail_beschleuniger.png")


def weapon_siphon_pulsar():
    """Siphon-Pulsar (Lebensraub): Puls-Orb mit einwaerts gerichteten Pfeilen."""
    W, H, cy = 20, 14, 7
    g = Grid(W, H)
    icon_base(g, cy, 10, 17)
    # Orb (Schild-Blau, Kern CRIT)
    g.rect(4, cy - 3, 8, cy + 3, SHIELD)
    g.rect(5, cy - 2, 7, cy + 2, SHIELD)
    g.put(6, cy, CRIT)
    # Einwaerts-Pfeile (Saug-Richtung rechts)
    for y in (cy - 4, cy, cy + 4):
        g.put(2, y, ION_D)
        g.put(3, y, ION_D)
    g.put(3, cy - 3, ION_D)
    g.put(3, cy + 3, ION_D)
    g.outline()
    save(g, "weapon_siphon_pulsar.png")


def weapon_streusalven_werfer():
    """Streusalven-Werfer (4 Splitter, Zufallsziele): 4-Rohr-Werfer."""
    W, H, cy = 20, 14, 7
    g = Grid(W, H)
    icon_base(g, cy, 9, 17)
    # 4 Rohre gestaffelt nach vorn
    for i, y in enumerate((cy - 4, cy - 1, cy + 2, cy + 5)):
        g.hline(3 + (i % 2), 8, y, GUNMETAL_D)
        g.put(2 + (i % 2), y, KINETIC)
    # Splitter-Marker
    g.put(4, cy - 6, KINETIC)
    g.put(5, cy + 6, KINETIC)
    g.outline()
    save(g, "weapon_streusalven_werfer.png")


def weapon_taktischer_taktgeber():
    """Taktischer Taktgeber (Impuls-Kaskade): Kaskaden-Pyramide + Takt-Medallion."""
    W, H, cy = 20, 14, 7
    g = Grid(W, H)
    icon_base(g, cy, 9, 17)
    # Medallion (Kaskaden-Start)
    g.rect(4, cy - 3, 8, cy + 3, BRASS_DIM)
    g.put(6, cy, CRIT)
    g.put(6, cy - 2, BRASS)
    g.put(6, cy + 2, BRASS)
    # Kaskaden-Stufen nach rechts (absteigend)
    g.put(11, cy - 4, ION)
    g.put(11, cy + 4, ION)
    g.put(14, cy - 5, ION_D)
    g.put(14, cy + 5, ION_D)
    g.put(18, cy, ION)
    g.outline()
    save(g, "weapon_taktischer_taktgeber.png")


# ---- HUD-Icons: Stats, Chips, Sockel ----------------------------------------
## Kleine, einpraegsame Art-Deco-Piktogramme (12x12 bzw. 9x9) — geometrische
## Grundformen (Oktagon/Ring/Chevron/Stern), Funktionsfarbe = Bedeutung.

def octagon(g, fill, outline_c=None, top_light=None, trim=None):
    """Deco-Oktagon (12x12, cy=6) — gefuellt oder als Ring."""
    x0, x1, cy = 2, 9, 6
    rows = [(x0 + 2, x1 - 2), (x0 + 1, x1 - 1), (x0, x1), (x0, x1),
            (x0, x1), (x0, x1), (x0, x1), (x0, x1), (x0 + 1, x1 - 1),
            (x0 + 2, x1 - 2)]
    for i, (a, b) in enumerate(rows):
        y = cy - 4 + i
        if fill is not None:
            g.hline(a, b, y, fill)
        else:
            g.put(a, y, outline_c)
            g.put(b, y, outline_c)
    if fill is not None:
        g.hline(x0, x1, cy - 4, outline_c)
        g.hline(x0, x1, cy + 5, outline_c)
        if top_light:
            g.hline(x0 + 1, x1 - 1, cy - 3, top_light)
        if trim:
            g.hline(x0 + 1, x1 - 1, cy, trim)


def ring(g, cx, cy, r, c):
    for a in range(0, 360, 15):
        x = round(cx + r * math.cos(math.radians(a)))
        y = round(cy + r * math.sin(math.radians(a)))
        g.put(x, y, c)


def stat_icons():
    """9 Stat-Symbole (12x12) fuer die linke HUD-Stats-Tabelle."""
    # Schaden: Pfeil nach rechts (kinetisch)
    g = Grid(12, 12)
    g.hline(1, 6, 6, KINETIC)
    g.hline(6, 7, 5, KINETIC)
    g.hline(6, 7, 7, KINETIC)
    g.put(8, 6, KINETIC)
    g.put(9, 5, KINETIC)
    g.put(9, 7, KINETIC)
    g.put(10, 6, WHITE)
    g.outline()
    save(g, "stat_schaden.png")
    # Krit-Chance: Fadenkreuz (Ring + Ticks + Kern)
    g = Grid(12, 12)
    ring(g, 6, 6, 4, CRIT)
    for x, y in ((6, 1), (6, 11), (1, 6), (11, 6)):
        g.put(x, y, CRIT)
    g.put(6, 6, PARCHMENT)
    g.outline()
    save(g, "stat_krit_chance.png")
    # Krit-Schaden: Stern (lange Arme + Diagonalen)
    g = Grid(12, 12)
    for x, y in ((6, 1), (6, 2), (6, 10), (6, 11), (1, 6), (2, 6), (10, 6), (11, 6)):
        g.put(x, y, CRIT)
    for x, y in ((3, 3), (4, 4), (8, 8), (9, 9), (3, 9), (4, 8), (8, 4), (9, 3)):
        g.put(x, y, BRASS_DIM)
    g.put(6, 6, WHITE)
    g.outline()
    save(g, "stat_krit_schaden.png")
    # Tempo: Doppel-Chevron (Ion)
    g = Grid(12, 12)
    for i in range(4):
        g.put(1 + i, 2 + i, ION)
        g.put(1 + i, 10 - i, ION)
        g.put(6 + i, 2 + i, ION)
        g.put(6 + i, 10 - i, ION)
    g.outline()
    save(g, "stat_tempo.png")
    # Huelle: gefuelltes Oktagon
    g = Grid(12, 12)
    octagon(g, HULL, outline_c=DARK, top_light=SLATE, trim=BRASS_DIM)
    g.outline()
    save(g, "stat_huelle.png")
    # Schild: Oktagon-Ring
    g = Grid(12, 12)
    octagon(g, None, outline_c=SHIELD)
    g.put(6, 6, SHIELD)
    g.outline()
    save(g, "stat_schild.png")
    # Schild-Regen: Oktagon-Ring + Pfeil nach oben
    g = Grid(12, 12)
    octagon(g, None, outline_c=SHIELD)
    g.hline(5, 7, 7, PARCHMENT)
    g.hline(6, 6, 4, 6, PARCHMENT) if False else None
    for y in range(4, 7):
        g.put(6, y, PARCHMENT)
    g.put(5, 5, PARCHMENT)
    g.put(7, 5, PARCHMENT)
    g.outline()
    save(g, "stat_s_regen.png")
    # Reflektor: Wand + ein- und zurueckspringender Pfeil
    g = Grid(12, 12)
    for y in range(2, 11):
        g.put(9, y, BRASS_DIM)
    g.hline(1, 6, 6, DANGER)
    g.put(7, 5, DANGER)
    g.put(7, 7, DANGER)
    g.put(8, 6, DANGER)
    g.put(6, 4, PARCHMENT)
    g.put(5, 3, PARCHMENT)
    g.put(6, 8, PARCHMENT)
    g.put(5, 9, PARCHMENT)
    g.outline()
    save(g, "stat_reflektor.png")
    # Huelle-Regen: gefuelltes Oktagon + Plus
    g = Grid(12, 12)
    octagon(g, HULL, outline_c=DARK, top_light=SLATE)
    g.hline(4, 8, 6, PARCHMENT)
    for y in range(4, 9):
        g.put(6, y, PARCHMENT)
    g.outline()
    save(g, "stat_h_regen.png")


def chip_icons():
    """8 Chip-Symbole (12x12) fuer Waffen-Kacheln und Inventar."""
    # Brecher-Chip: Schild-Ring mit Durchbruchs-Pfeil
    g = Grid(12, 12)
    ring(g, 6, 6, 4, BRASS)
    for i, (x, y) in enumerate(((1, 10), (2, 9), (3, 8), (4, 7), (5, 6),
                                (6, 5), (7, 4), (8, 3), (9, 2))):
        g.put(x, y, KINETIC)
    g.put(8, 2, WHITE)
    g.put(9, 3, WHITE)
    g.outline()
    save(g, "chip_brecher.png")
    # Kaskaden-Chip: Blitz-Zickzack
    g = Grid(12, 12)
    for x, y in ((7, 1), (6, 2), (7, 3), (5, 4), (4, 5), (5, 6), (6, 7),
                 (4, 8), (3, 9), (2, 10)):
        g.put(x, y, ION)
    g.put(7, 1, CRIT)
    g.put(7, 7, ION_D)
    g.put(8, 8, ION_D)
    g.outline()
    save(g, "chip_kaskaden.png")
    # Krit-Chip: Vierpass-Stern
    g = Grid(12, 12)
    for x, y in ((6, 1), (6, 2), (6, 10), (6, 11), (1, 6), (2, 6), (10, 6), (11, 6)):
        g.put(x, y, CRIT)
    for x, y in ((4, 4), (5, 5), (7, 7), (8, 8), (4, 8), (5, 7), (7, 5), (8, 4)):
        g.put(x, y, BRASS)
    g.put(6, 6, WHITE)
    g.outline()
    save(g, "chip_krit.png")
    # Kryo-Chip: Asterisk (Eiskristall)
    g = Grid(12, 12)
    for y in range(2, 11):
        g.put(6, y, SHIELD)
    for i in range(4):
        g.put(3 + i, 3 + i, SHIELD)
        g.put(8 - i, 3 + i, SHIELD)
        g.put(3 + i, 8 - i, SHIELD)
        g.put(8 - i, 8 - i, SHIELD)
    g.put(6, 6, PARCHMENT)
    g.outline()
    save(g, "chip_kryo.png")
    # Resonanz-Chip: Doppel-Ring mit Kern
    g = Grid(12, 12)
    ring(g, 6, 6, 4, BRASS)
    ring(g, 6, 6, 2, BRASS_DIM)
    g.put(6, 6, CRIT)
    g.outline()
    save(g, "chip_resonanz.png")
    # Saug-Chip: Tropfen + einwaerts gerichteter Pfeil
    g = Grid(12, 12)
    g.put(9, 3, HULL)
    g.put(9, 9, HULL)
    g.rect(8, 4, 10, 8, HULL)
    g.rect(9, 5, 10, 7, HULL)
    g.put(10, 6, SLATE)
    g.hline(1, 5, 6, DANGER)
    g.put(6, 5, DANGER)
    g.put(6, 7, DANGER)
    g.put(6, 6, CRIT)
    g.outline()
    save(g, "chip_saug.png")
    # Splitter-Chip: Kern mit 4 Splitter-Pfeilen
    g = Grid(12, 12)
    for x, y in ((3, 3), (9, 3), (3, 9), (9, 9)):
        g.put(x, y, KINETIC)
    for x, y in ((4, 4), (8, 4), (4, 8), (8, 8)):
        g.put(x, y, BRASS_DIM)
    g.put(6, 6, KINETIC)
    g.put(6, 6, KINETIC)
    for x, y in ((1, 1), (11, 1), (1, 11), (11, 11)):
        g.put(x, y, KINETIC)
    g.outline()
    save(g, "chip_splitter.png")
    # Turbo-Chip: Messing-Ring + Ion-Doppelchevron
    g = Grid(12, 12)
    ring(g, 6, 6, 5, BRASS)
    for i in range(2):
        g.put(4 + i, 5 - i + i, ION)
    for i in range(3):
        g.put(3 + i, 4 + i, ION)
        g.put(3 + i, 8 - i, ION)
        g.put(6 + i, 4 + i, ION)
        g.put(6 + i, 8 - i, ION)
    g.outline()
    save(g, "chip_turbo.png")


def socket_icon():
    """Leerer Sockel (9x9, Rauten-Ring) fuer die Sockel-Reihe an den Kacheln."""
    g = Grid(9, 9)
    for y in range(9):
        for x in range(9):
            if abs(x - 4) + abs(y - 4) == 4:
                g.put(x, y, BRASS_DIM)
    g.put(4, 4, GUNMETAL_D)
    g.outline()
    save(g, "socket_icon.png")


def shield_rim():
    """14x14 Schild-Blase (Pixel-Ring) — Radius je Schiff per Skalierung."""
    g = Grid(14, 14)
    pts = []
    cx = cy = 7
    r = 6
    for a in range(0, 360, 10):
        x = round(cx + r * math.cos(math.radians(a)))
        y = round(cy + r * math.sin(math.radians(a)))
        pts.append((x, y))
    for x, y in pts:
        g.put(x, y, SHIELD)
    # Lichtkante oben links
    g.put(cx - 4, cy - 4, PARCHMENT)
    g.put(cx - 5, cy - 3, PARCHMENT)
    save(g, "shield_rim.png")


if __name__ == "__main__":
    print("Generiere Sprites nach", os.path.abspath(OUT))
    player_cruiser()
    schrott_drohne()
    korsaren_fregatte()
    schild_korvette()
    artillerie_kreuzer()
    overlord_kreuzer()
    projectile("projectile_ion.png", ION)
    projectile("projectile_kinetic.png", KINETIC)
    explosion_frames()
    drone_icon()
    shield_rim()
    weapon_bogen_emitter()
    weapon_impuls_repeater()
    weapon_phasen_lanze()
    weapon_rail_beschleuniger()
    weapon_siphon_pulsar()
    weapon_streusalven_werfer()
    weapon_taktischer_taktgeber()
    stat_icons()
    chip_icons()
    socket_icon()
    print("Fertig.")
