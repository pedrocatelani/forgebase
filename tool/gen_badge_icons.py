"""Gera os SVGs de assets/icons/badges: python tool/gen_badge_icons.py assets/icons/badges"""
import math
import os
import sys

INK = "#1B1020"

# papel: (luz, sombra). main = metal, gem = cristal, alt = segundo material, soft = papel/pano
TIERS = {
    "chained": {
        "rim": ("#6B6878", "#57546A", "#454256"), "disc": ("#2B2933", "#201E27"),
        "main": ("#7C798B", "#565369"), "alt": ("#646174", "#474458"),
        "gem": ("#504D60", "#3A3748"), "soft": ("#8A8798", "#646176"),
        "hl": 0.12,
    },
    "unforged": {
        "rim": ("#B9B7C6", "#8F8CA0", "#6F6C82"), "disc": ("#3A3844", "#2A2832"),
        "main": ("#A9A6B8", "#7B788C"), "alt": ("#8B889B", "#64617A"),
        "gem": ("#77748A", "#56536A"), "soft": ("#C9C7D3", "#97949F"),
        "hl": 0.45,
    },
    "aember": {
        "rim": ("#FFDE7A", "#F7B52E", "#C9790F"), "disc": ("#4A2C12", "#321B0A"),
        "main": ("#F9CB4C", "#C9821A"), "alt": ("#F08A24", "#B24F0C"),
        "gem": ("#FFB21E", "#D9690A"), "soft": ("#FBE9BE", "#DDB469"),
        "hl": 0.9,
    },
    "dark_aember": {
        "rim": ("#DDA6FF", "#9A48E0", "#5A1F9C"), "disc": ("#2C1145", "#1A0930"),
        "main": ("#B97BF2", "#6D2FB0"), "alt": ("#E45BD8", "#8E1F93"),
        "gem": ("#8F35E6", "#4C1290"), "soft": ("#E9D4FF", "#A67BD6"),
        "hl": 0.9,
    },
}


def poly(pts):
    return "M" + " L".join(f"{x:.1f} {y:.1f}" for x, y in pts) + " Z"


def circ(cx, cy, r):
    return f"M{cx - r:.1f} {cy:.1f} a{r} {r} 0 1 0 {2 * r} 0 a{r} {r} 0 1 0 {-2 * r} 0 Z"


def sparkle(x, y, s):
    return (f"M{x} {y - s} Q{x} {y} {x + s} {y} Q{x} {y} {x} {y + s} "
            f"Q{x} {y} {x - s} {y} Q{x} {y} {x} {y - s} Z")


def rrect(x, y, w, h, r=3):
    return (f"M{x + r} {y} H{x + w - r} Q{x + w} {y} {x + w} {y + r} V{y + h - r} "
            f"Q{x + w} {y + h} {x + w - r} {y + h} H{x + r} Q{x} {y + h} {x} {y + h - r} "
            f"V{y + r} Q{x} {y} {x + r} {y} Z")


def star(cx, cy, ro, ri, n=5):
    return [(cx + math.cos(math.radians(-90 + i * 180 / n)) * (ro if i % 2 == 0 else ri),
             cy + math.sin(math.radians(-90 + i * 180 / n)) * (ro if i % 2 == 0 else ri))
            for i in range(n * 2)]


def crystal(cx, cy, w, h):
    return [(cx, cy - h), (cx + w, cy - h * .45), (cx + w * .8, cy + h * .5),
            (cx, cy + h), (cx - w * .8, cy + h * .5), (cx - w, cy - h * .45)]


P = lambda d, m: ("part", d, m)
S = lambda d, m, w: ("stroke", d, m, w)
D = lambda d, w=1.5, op=.6: ("detail", d, w, op)
H = lambda d: ("hl", d)
G = lambda t: ("g", t)
GE = ("ge",)


def helix():
    ops = []
    def strand(phase):
        pts = []
        for i in range(0, 41):
            t = i / 40
            pts.append((32 + 12 * math.sin(phase + t * 2 * math.pi * 1.25), 5 + 54 * t))
        return "M" + " L".join(f"{x:.1f} {y:.1f}" for x, y in pts)
    rungs = ""
    for t in (.04, .13, .27, .36, .45, .57, .67, .76, .87, .96):
        x = 12 * math.sin(t * 2 * math.pi * 1.25)
        if abs(x) > 5:
            y = 5 + 54 * t
            rungs += f"M{32 - x:.1f} {y:.1f} L{32 + x:.1f} {y:.1f} "
    ops.append(S(rungs, "soft", 2.6))
    ops.append(S(strand(math.pi), "alt", 4.6))
    ops.append(S(strand(0), "main", 4.6))
    return ops


GLYPHS = {
    "decks": [
        G("rotate(-18 32 56)"), P(rrect(17, 13, 23, 34), "alt"), GE,
        G("rotate(16 32 56)"), P(rrect(24, 13, 23, 34), "main"), GE,
        P(rrect(20, 14, 24, 37), "soft"),
        D(rrect(23.2, 17.2, 17.6, 30.6, 2), 1.2, .45),
        P(poly(crystal(32, 32.5, 6.5, 11)), "gem"),
        D("M25.8 27.5 L32 31 L38.2 27.5 M32 31 V43", 1.1, .5),
        H("M28 27 L31.4 23.8 L31 29 L28.4 28 Z")],
    "tournament": [
        S("M19 16 Q8 16 10 25 Q12.5 31.5 22 30", "main", 4),
        S("M45 16 Q56 16 54 25 Q51.5 31.5 42 30", "main", 4),
        P("M28.5 38 H35.5 L37 47 H27 Z", "main"),
        P("M17 10 H47 Q47 34 32 40 Q17 34 17 10 Z", "main"),
        P(poly(star(32, 22.5, 8, 3.6)), "gem"),
        H("M20.5 13.5 H24 Q24.5 26 28 32.5 Q21.5 28 20.5 13.5 Z"),
        P(rrect(19, 46.5, 26, 9, 2.5), "alt"),
        D("M25 51 H39", 1.8, .6)],
    "sas": [
        P(rrect(28, 26, 8, 32, 2), "main"),
        P(rrect(35, 41, 10.5, 5.5, 1.5), "main"),
        P(rrect(35, 50, 8, 5.5, 1.5), "main"),
        P("M32 3 L43 8 L47.5 18.5 L43 29 L32 34 L21 29 L16.5 18.5 L21 8 Z", "main"),
        P(poly(crystal(32, 18.5, 6.5, 10)), "gem"),
        D("M25.8 14 L32 17.5 L38.2 14 M32 17.5 V28", 1.1, .5),
        H("M20 17.5 L23.4 10.2 L29 7.4 L25.6 11.6 L22.6 17.8 Z"),
        H("M30 37 H31.8 V52 H30 Z")],
    "gas": helix(),
    "trades": [
        G("rotate(-9 20 34)"), P(rrect(10, 19, 20, 29), "soft"),
        P(poly(crystal(20, 33.5, 4.6, 7.8)), "gem"), GE,
        G("rotate(9 44 34)"), P(rrect(34, 19, 20, 29), "alt"),
        P(poly(crystal(44, 33.5, 4.6, 7.8)), "main"), GE,
        S("M16 12 Q32 1 46 10", "main", 3.6),
        P(poly([(44, 3.5), (54.5, 14), (41, 16)]), "main"),
        S("M48 55 Q32 65 18 57", "main", 3.6),
        P(poly([(20, 63), (9.5, 53), (23, 50.5)]), "main")],
    "sales": [
        P("M24 17 Q17 10 21 6 Q26 9 32 5.5 Q38 9 43 6 Q47 10 40 17 Z", "soft"),
        P("M24 20 H40 Q55 33 52 47 Q49 57 32 57 Q15 57 12 47 Q9 33 24 20 Z", "soft"),
        P(rrect(21, 15.5, 22, 6, 2.5), "alt"),
        P(poly(crystal(32, 38, 8, 13)), "gem"),
        D("M24.4 32 L32 36.5 L39.6 32 M32 36.5 V51", 1.2, .5),
        H("M27 32 L31 27.6 L30.6 34 L27.6 33 Z"),
        H("M16 43 Q16 33 23 26 Q19.5 34 19 43 Z"),
        P(circ(51, 52, 7.5), "main"), D(circ(51, 52, 4.4), 1.3, .5)],
}

HEX = [(48, 6), (83, 26), (83, 70), (48, 90), (13, 70), (13, 26)]
INNER = [(48, 17), (73.5, 31.5), (73.5, 64.5), (48, 79), (22.5, 64.5), (22.5, 31.5)]


class Renderer:
    def __init__(self, tier):
        self.t, self.n = TIERS[tier], 0

    def part(self, d, role, off=2.2, w=2.6):
        light, dark = self.t[role][0], self.t[role][1]
        self.n += 1
        cid = f"c{self.n}"
        return (f'<clipPath id="{cid}"><path d="{d}"/></clipPath><path d="{d}" fill="{dark}"/>'
                f'<g clip-path="url(#{cid})"><path d="{d}" fill="{light}" transform="translate(-{off} -{off})"/></g>'
                f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="{w}" stroke-linejoin="round"/>')

    def stroke(self, d, role, w):
        light, dark = self.t[role][0], self.t[role][1]
        cap = 'fill="none" stroke-linecap="round" stroke-linejoin="round"'
        return (f'<path d="{d}" {cap} stroke="{INK}" stroke-width="{w + 4.6}"/>'
                f'<path d="{d}" {cap} stroke="{dark}" stroke-width="{w}"/>'
                f'<path d="{d}" {cap} stroke="{light}" stroke-width="{w * .55:.2f}" transform="translate(-.7 -.7)"/>')

    def op(self, o):
        k = o[0]
        if k == "part":
            return self.part(o[1], o[2])
        if k == "stroke":
            return self.stroke(o[1], o[2], o[3])
        if k == "detail":
            return f'<path d="{o[1]}" fill="none" stroke="{INK}" stroke-opacity="{o[3]}" stroke-width="{o[2]}" stroke-linecap="round" stroke-linejoin="round"/>'
        if k == "hl":
            return f'<path d="{o[1]}" fill="#FFFFFF" fill-opacity="{self.t["hl"]}"/>'
        if k == "g":
            return f'<g transform="{o[1]}">'
        return "</g>"

    def frame(self):
        light, mid, dark = self.t["rim"]
        facets = [mid, dark, dark, mid, light, light]
        out = f'<path d="{poly(HEX)}" fill="{mid}"/>'
        for i, c in enumerate(facets):
            j = (i + 1) % 6
            d = poly([HEX[i], HEX[j], INNER[j], INNER[i]])
            out += f'<path d="{d}" fill="{c}" stroke="{INK}" stroke-opacity=".35" stroke-width="1"/>'
        out += f'<path d="M17 60 V28.5 L42 14" fill="none" stroke="#FFFFFF" stroke-opacity="{self.t["hl"] * .7:.2f}" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>'
        out += f'<path d="{poly(HEX)}" fill="none" stroke="{INK}" stroke-width="3" stroke-linejoin="round"/>'
        self.n += 1
        d1, d2 = self.t["disc"]
        out += (f'<clipPath id="c{self.n}"><path d="{poly(INNER)}"/></clipPath><path d="{poly(INNER)}" fill="{d2}"/>'
                f'<g clip-path="url(#c{self.n})"><path d="{poly(INNER)}" fill="{d1}" transform="translate(3 4)"/></g>'
                f'<path d="{poly(INNER)}" fill="none" stroke="{INK}" stroke-width="2.6" stroke-linejoin="round"/>')
        return out


def shard(cx, cy, w, h, ang):
    a = math.radians(ang)
    pts = [(0, -h), (w, -h * .35), (w * .8, h * .6), (-w * .8, h * .6), (-w, -h * .35)]
    return [(cx + x * math.cos(a) - y * math.sin(a), cy + x * math.sin(a) + y * math.cos(a)) for x, y in pts]


def chain(x1, y1, x2, y2, n):
    ang = math.degrees(math.atan2(y2 - y1, x2 - x1))
    step = math.hypot(x2 - x1, y2 - y1) / n
    flat, edge = "", ""
    for i in range(n + 1):
        t = i / n
        x, y = x1 + (x2 - x1) * t, y1 + (y2 - y1) * t
        tr = f'transform="translate({x:.1f} {y:.1f}) rotate({ang:.1f})"'
        if i % 2 == 0:
            d = rrect(-step * .78, -3.9, step * 1.56, 7.8, 3.8)
            flat += (f'<g {tr} fill="none"><path d="{d}" stroke="{INK}" stroke-width="5.6"/>'
                     f'<path d="{d}" stroke="#7E7B90" stroke-width="2.8"/>'
                     f'<path d="M{-step * .45:.1f} -4.1 H{step * .45:.1f}" stroke="#D4D2E0" stroke-width="1.5" stroke-linecap="round"/></g>')
        else:
            h = f"M{-step * .62:.1f} 0 H{step * .62:.1f}"
            edge += (f'<g {tr} fill="none" stroke-linecap="round"><path d="{h}" stroke="{INK}" stroke-width="5.8"/>'
                     f'<path d="{h}" stroke="#A5A2B5" stroke-width="3"/></g>')
    return flat + edge


def padlock():
    body = rrect(37, 55, 22, 18, 3.5)
    return (f'<path d="M41.5 56 V51 A6.5 6.5 0 0 1 54.5 51 V56" fill="none" stroke="{INK}" stroke-width="8"/>'
            f'<path d="M41.5 56 V51 A6.5 6.5 0 0 1 54.5 51 V56" fill="none" stroke="#A5A2B5" stroke-width="3.4"/>'
            f'<path d="{body}" fill="#6E6B80"/><path d="M39.5 57.5 H55 V68 H39.5 Z" fill="#9C99AD"/>'
            f'<path d="{body}" fill="none" stroke="{INK}" stroke-width="2.8"/>'
            f'<path d="M48 60.6 a2.6 2.6 0 0 1 1.5 4.7 L50.2 69 H45.8 L46.5 65.3 A2.6 2.6 0 0 1 48 60.6 Z" fill="{INK}"/>')


def badge(tier, ops):
    r = Renderer(tier)
    back = front = ""
    if tier == "aember":
        back = r.part(poly(shard(48, 6, 7, 12, 0)), "gem")
        front = "".join(
            f'<path d="{sparkle(x, y, s)}" fill="#FFF6D0" stroke="{INK}" stroke-width="1.2" stroke-linejoin="round"/>'
            for x, y, s in ((81, 18, 7), (14, 78, 5)))
    if tier == "dark_aember":
        for cx, cy, w, h, a in ((34, 12, 4.5, 11, -22), (62, 12, 4.5, 11, 22), (84, 27, 4, 10, 58), (12, 27, 4, 10, -58),
                                (84, 69, 4, 10, 122), (12, 69, 4, 10, -122), (48, 7, 7, 14, 0), (48, 89, 6, 12, 180)):
            back += r.part(poly(shard(cx, cy, w, h, a)), "gem" if w < 5 else "alt")
        front = "".join(
            f'<path d="{sparkle(x, y, s)}" fill="#F3E2FF" stroke="{INK}" stroke-width="1.2" stroke-linejoin="round"/>'
            for x, y, s in ((76, 80, 6), (21, 17, 5)))
    if tier == "chained":
        front = (chain(7, 31, 48, 80, 8) + chain(89, 31, 48, 80, 8)
                 + f'<g transform="translate(48 82) scale(.86) translate(-48 -62)">{padlock()}</g>')
    glyph = "".join(r.op(o) for o in ops)
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="-4 -10 104 114" width="104" height="114">\n'
            f'{back}{r.frame()}\n<g transform="translate(48 48) scale(.9) translate(-32 -32)">{glyph}</g>\n{front}\n</svg>\n')


if __name__ == "__main__":
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    for name, ops in GLYPHS.items():
        for tier in TIERS:
            with open(os.path.join(out, f"{name}_{tier}.svg"), "w", encoding="utf-8", newline="\n") as f:
                f.write(badge(tier, ops))
    print(len(GLYPHS) * len(TIERS))
