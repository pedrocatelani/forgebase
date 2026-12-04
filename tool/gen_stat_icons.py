import math, os, sys

OUT = sys.argv[1]
INK = "#1B1020"
BG = "#1C1B22"

MAT = {
    "gold": ("#F7C548", "#C7861E"),
    "silver": ("#E6E8F0", "#9EA2B6"),
    "amber": ("#FFB21E", "#D9690A"),
    "red": ("#F0573A", "#A92B1D"),
    "blue": ("#4AB3F4", "#1F6FB8"),
    "green": ("#7BD66A", "#3E9A3A"),
    "violet": ("#C27AF0", "#7A3AB0"),
    "parch": ("#F6E3B4", "#D2AE6A"),
    "wood": ("#A8643A", "#6A3A1A"),
    "spark": ("#FFE36B", "#F0A92A"),
    "dark": ("#3A3150", "#241E33"),
}

CATS = {
    "aember": ("#FFC23D", "#B5740E"),
    "creature": ("#F0603A", "#9A2414"),
    "speed": ("#4FB0F0", "#1B5FA3"),
    "extras": ("#7BD66A", "#2F7A32"),
    "cards": ("#D76BE8", "#7A1F92"),
    "score": ("#B692F6", "#5A3BA8"),
}


def bulge(pts, amt=1.3):
    cx = sum(p[0] for p in pts) / len(pts)
    cy = sum(p[1] for p in pts) / len(pts)
    d = f"M{pts[0][0]:.1f} {pts[0][1]:.1f}"
    for i in range(len(pts)):
        a, b = pts[i], pts[(i + 1) % len(pts)]
        mx, my = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2
        nx, ny = mx - cx, my - cy
        n = math.hypot(nx, ny) or 1
        k = amt * (1 if i % 2 == 0 else 0.55)
        d += f" Q{mx + nx / n * k:.1f} {my + ny / n * k:.1f} {b[0]:.1f} {b[1]:.1f}"
    return d + " Z"


def circ(cx, cy, r):
    return f"M{cx - r} {cy} a{r} {r} 0 1 0 {2 * r} 0 a{r} {r} 0 1 0 {-2 * r} 0 Z"


def star(cx, cy, ro, ri, n=8, rot=-90):
    pts = []
    for i in range(n * 2):
        r = ro if i % 2 == 0 else ri
        a = math.radians(rot + i * 180 / n)
        pts.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
    return pts


def poly_d(pts):
    return "M" + " L".join(f"{x:.1f} {y:.1f}" for x, y in pts) + " Z"


def sparkle(x, y, s):
    return f"M{x} {y - s} Q{x} {y} {x + s} {y} Q{x} {y} {x} {y + s} Q{x} {y} {x - s} {y} Q{x} {y} {x} {y - s} Z"


P = lambda d, m, **o: ("part", d, m, o)
POLY = lambda pts, m, amt=1.3, **o: ("part", bulge(pts, amt), m, o)
S = lambda d, m, w: ("stroke", d, m, w)
D = lambda d, w=1.4, op=0.55: ("detail", d, w, op)
H = lambda d: ("hl", d)
SP = lambda x, y, s: ("spark", x, y, s)
G = lambda t: ("g", t)
GE = ("ge",)

GLYPHS = {
 "aember_expected": ("aember", [
   POLY([(32, 8), (45, 19), (42, 44), (32, 55), (22, 44), (19, 19)], "amber", 1.8),
   D("M19.5 19.5 L32 27 L44.5 19.5 M32 27 L32 54 M22.5 43.5 L32 27 L41.5 43.5", 1.3, .45),
   H("M24 19 Q27 14 30.5 12 Q29.5 18 26 24 Z"),
   SP(50, 11, 5), SP(13, 40, 3.2)]),
 "aember_control": ("aember", [
   POLY([(30, 9), (31, 22), (27, 30), (30, 37), (28, 53), (20, 44), (17, 20)], "amber", 1.4),
   POLY([(35, 13), (47, 23), (44, 46), (35, 57), (37, 40), (33, 33), (37, 25)], "amber", 1.4),
   H("M21 21 Q24 16 27 13 Q26.5 19 23.5 25 Z"),
   POLY([(41, 6), (45, 5), (43, 10)], "amber", .4),
   POLY([(23, 56), (27, 57), (24, 60)], "amber", .4),
   D("M51 30 h5 M52 37 h4 M50 44 h4", 2, .9)]),
 "aember_bonus": ("aember", [
   POLY([(24, 16), (34, 24), (32, 44), (24, 52), (16, 44), (14, 24)], "amber", 1.4),
   H("M18 24 Q20 20 23 18 Q22 23 20 27 Z"),
   P(circ(43, 23, 11), "gold"),
   D(circ(43, 23, 7.5), 1.2, .4),
   D("M43 18 V28 M38 23 H48", 3.2, .8),
   SP(14, 10, 3.5)]),
 "creature_control": ("creature", [
   P("M17 11 Q32 28 23 55 Q21 31 11 16 Z", "red"),
   P("M28 7 Q45 26 36 58 Q33 30 22 13 Z", "red"),
   P("M40 11 Q56 28 47 53 Q44 31 34 16 Z", "red"),
   H("M19 17 Q24 22 25 27 Q21 23 17.5 18 Z"),
   H("M30 13 Q36 19 37 25 Q33 20 29 14.5 Z"),
   SP(55, 9, 3.5)]),
 "effective_power": ("creature", [
   POLY([(32, 5), (38.5, 13), (38, 38), (26, 38), (25.5, 13)], "silver", .9),
   D("M32 12 V35", 1.4, .5),
   H("M28 14 L30 10 L30 33 L28 33 Z"),
   P("M17 38 Q15 32 21 33.5 L43 33.5 Q49 32 47 38 Q46 42.5 40.5 41.5 L23.5 41.5 Q18 42.5 17 38 Z", "gold"),
   P("M28.5 41 H35.5 V51 H28.5 Z", "wood"),
   D("M28.5 44 L35.5 46.5 M28.5 47.5 L35.5 50", 1.3, .7),
   P(circ(32, 55, 4.5), "red"),
   SP(50, 12, 3.5)]),
 "creature_protection": ("creature", [
   P("M32 7 Q41 11 51 11 Q52 34 45 45 Q39 53 32 58 Q25 53 19 45 Q12 34 13 11 Q23 11 32 7 Z", "silver"),
   P("M32 14 Q39 17 45.5 17 Q45.5 33 40.5 41 Q36.5 47 32 50.5 Q27.5 47 23.5 41 Q18.5 33 18.5 17 Q25 17 32 14 Z", "blue"),
   H("M22 19 Q26 18 29 16.5 Q24 24 23 31 Q21 25 22 19 Z"),
   P(circ(32, 31, 5.5), "gold"),
   D(circ(17, 14, .9) + circ(47, 14, .9) + circ(32, 54, .9), 1.8, .9)]),
 "efficiency": ("speed", [
   G("rotate(-20 32 46)"), P("M17 18 Q17 15 20 15 H33 Q36 15 36 18 V40 Q36 43 33 43 H20 Q17 43 17 40 Z", "silver"), GE,
   P("M23 15 Q23 12 26 12 H39 Q42 12 42 15 V37 Q42 40 39 40 H26 Q23 40 23 37 Z", "parch"),
   G("rotate(18 32 46)"), P("M28 16 Q28 13 31 13 H44 Q47 13 47 16 V38 Q47 41 44 41 H31 Q28 41 28 38 Z", "dark"), GE,
   POLY([(44, 10), (32, 31), (40, 31), (33, 53), (52, 25), (43, 25), (50, 10)], "spark", .8),
   H("M43 13 L46.5 13 L39 26 L37 26 Z")]),
 "disruption": ("speed", [
   S(circ(19, 19, 7.5), "gold", 5.5),
   S("M24.5 24.5 L29 29", "gold", 5.5),
   S("M36 36 L49 49 M44 44 L39.5 48.5 M49 49 L45 53", "gold", 5.5),
   POLY(star(32.5, 32.5, 8.5, 3.8, 7), "spark", .5),
   POLY([(25, 39), (28, 38), (26, 42)], "gold", .3),
   POLY([(40, 24), (43, 26), (39, 28)], "gold", .3)]),
 "recursion": ("speed", [
   S("M47 23 A17 17 0 1 0 50 37", "silver", 5),
   POLY([(53, 14), (51, 29), (40, 24)], "silver", .6),
   P("M24 22 Q24 19 27 19 H37 Q40 19 40 22 V41 Q40 44 37 44 H27 Q24 44 24 41 Z", "blue"),
   D(sparkle(32, 31.5, 5), 1.6, .8),
   H("M26.5 22 H30 V27 H26.5 Z")]),
 "other": ("extras", [
   P("M32 4 Q35.5 27 60 32 Q35.5 37 32 60 Q28.5 37 4 32 Q28.5 27 32 4 Z", "gold"),
   P(circ(32, 32, 7), "green"),
   H("M28.5 29 Q30 26.5 33 26.5 Q30 29 29.5 32 Z"),
   SP(48, 13, 4), SP(15, 49, 3)]),
 "creature_count": ("cards", [
   P("M32 15 Q30 3 41 2 Q53 3 55 12 Q46 7 40 12 Q36 14 32 15 Z", "red"),
   P("M14 39 Q14 16 32 14 Q50 16 50 39 L50 48 Q45 50 40 48 L40 39 L24 39 L24 48 Q19 50 14 48 Z", "silver"),
   S("M20.5 30 Q32 33.5 43.5 30", "dark", 3.2),
   H("M19 30 Q19 21 26 17.5 Q22 24 22 30 Z"),
   D(circ(18, 42, .8) + circ(46, 42, .8), 1.8, .9)]),
 "action_count": ("cards", [
   P("M18 14 H46 Q48.5 32 46 50 H18 Q15.5 32 18 14 Z", "parch"),
   D("M23 23 Q32 21 41 23 M23 29 Q32 27 41 29 M23 35 Q28 34 33 35", 1.7, .55),
   P("M14 11 Q14 7 18.5 7 H47 Q51 7 51 11 Q51 15 47 15 H18.5 Q14 15 14 11 Z", "gold"),
   P("M14 52 Q14 48 18.5 48 H47 Q51 48 51 52 Q51 56 47 56 H18.5 Q14 56 14 52 Z", "gold"),
   P(circ(41, 41, 4.8), "red"),
   H("M17 9.5 H25 V11 H17 Z")]),
 "artifact_count": ("cards", [
   P("M19 54 H45 Q45 47 38.5 46 H25.5 Q19 47 19 54 Z", "gold"),
   P("M27.5 46 L29.5 37.5 H34.5 L36.5 46 Z", "gold"),
   P(circ(32, 25, 12.5), "violet"),
   H("M24.5 22 Q26 16 31 14.5 Q27.5 19 27 24 Z"),
   S("M21 26 Q18.5 37.5 27.5 39", "gold", 3.6),
   S("M43 26 Q45.5 37.5 36.5 39", "gold", 3.6),
   SP(50, 10, 4), SP(13, 15, 2.6)]),
 "upgrade_count": ("cards", [
   POLY([(15, 46), (32, 33), (49, 46), (49, 54), (32, 41), (15, 54)], "gold", .9),
   POLY([(15, 32), (32, 19), (49, 32), (49, 40), (32, 27), (15, 40)], "gold", .9),
   POLY([(32, 3), (37.5, 9.5), (32, 16), (26.5, 9.5)], "violet", .6),
   H("M18 32 L30 22.5 L30 24.5 L18 34 Z"),
   SP(53, 18, 3.4)]),
 "sas": ("score", [
   S(circ(32, 17, 9), "gold", 6),
   P("M28.5 25 H35.5 V56 H28.5 Z", "gold"),
   P("M35 42 H43 Q44.5 44 43 46 H35 Z", "gold"),
   P("M35 49.5 H41 Q42.5 51.5 41 53.5 H35 Z", "gold"),
   P(circ(32, 17, 4.8), "amber"),
   H("M30 29 H32 V50 H30 Z"),
   SP(48, 9, 3.6)]),
 "aerc": ("score", [
   P("M29.5 14 H34.5 V49 H29.5 Z", "gold"),
   P("M21 56 Q21 48.5 32 48.5 Q43 48.5 43 56 Z", "gold"),
   D("M13 21 L8 36 M13 21 L18 36 M51 21 L46 36 M51 21 L56 36", 1.4, .8),
   P("M10 18 Q32 13.5 54 18 V22 Q32 17.5 10 22 Z", "gold"),
   P("M6 36 H20 Q19.5 44 13 44 Q6.5 44 6 36 Z", "silver"),
   P("M44 36 H58 Q57.5 44 51 44 Q44.5 44 44 36 Z", "silver"),
   P(circ(32, 12.5, 4.5), "violet")]),
 "synergy": ("score", [
   S(circ(39, 32, 11.5), "silver", 6),
   S(circ(25, 32, 11.5), "gold", 6),
   S("M45.2 22.3 A11.5 11.5 0 0 1 50.4 30", "silver", 6),
   SP(51, 11, 4), SP(13, 52, 3)]),
 "anti_synergy": ("score", [
   S("M28.4 24.3 A10 10 0 1 0 28.4 39.7", "silver", 6),
   S("M35.6 24.3 A10 10 0 1 1 35.6 39.7", "silver", 6),
   POLY(star(32, 32, 7.5, 3.2, 6), "red", .4),
   POLY([(30, 18), (33, 17), (31, 21)], "spark", .3),
   POLY([(33, 46), (36, 47), (33, 49)], "spark", .3)]),
 "percentile": ("score", [
   S("M20 16 Q10 16 12 24.5 Q14 30 22 28.5", "gold", 3.8),
   S("M44 16 Q54 16 52 24.5 Q50 30 42 28.5", "gold", 3.8),
   P("M18 11 H46 Q46 33 32 37.5 Q18 33 18 11 Z", "gold"),
   P(poly_d(star(32, 22, 6.5, 2.8, 5)), "amber"),
   H("M21.5 14 H25 Q25.5 25 29 31 Q22 28 21.5 14 Z"),
   P("M28.5 37 H35.5 L37 45 H27 Z", "gold"),
   P("M20 45 H44 Q45 49 44 53 H20 Q19 49 20 45 Z", "wood")]),
 "bonus_capture": ("aember", [
   POLY([(30, 12), (40, 20), (38, 38), (30, 45), (22, 38), (20, 20)], "amber", 1.4),
   H("M24 20 Q26 16 29 14 Q28 19 26 23 Z"),
   P("M12 46 Q12 38 20 38 L42 38 Q50 38 50 44 Q50 48 46 48 L40 48 Q44 52 40 56 L18 56 Q12 56 12 50 Z", "silver"),
   D("M24 44 H40 M22 50 H36", 1.6, .6)]),
 "bonus_damage": ("creature", [
   POLY(star(32, 32, 25, 12, 8, -90), "red", .8),
   P(circ(32, 32, 8), "spark"),
   H("M27 28 Q29 25 32 25 Q29 28 28.5 31 Z")]),
 "bonus_draw": ("speed", [
   P("M17 12 Q17 9 20 9 H38 Q41 9 41 12 V44 Q41 47 38 47 H20 Q17 47 17 44 Z", "parch"),
   D("M22 18 H36 M22 24 H33", 1.6, .55),
   P(circ(42, 44, 11), "blue"),
   D("M42 38 V50 M36 44 H48", 3.2, .9)]),
 "bonus_discard": ("speed", [
   P("M17 9 Q17 6 20 6 H38 Q41 6 41 9 V41 Q41 44 38 44 H20 Q17 44 17 41 Z", "parch"),
   D("M22 15 H36 M22 21 H33", 1.6, .55),
   P("M33 36 H51 V44 H58 L42 58 L26 44 H33 Z", "red"),
   H("M35 38 H38 V45 H35 Z")]),
}


class R:
    def __init__(self, flat, color=None):
        self.flat, self.color, self.n = flat, color, 0

    def part(self, d, m, o):
        if self.flat:
            return f'<path d="{d}" fill="{self.color}" stroke="{BG}" stroke-width="2.4" stroke-linejoin="round"/>'
        base, shade = MAT[m]
        self.n += 1
        cid = f"c{self.n}"
        return (f'<clipPath id="{cid}"><path d="{d}"/></clipPath>'
                f'<path d="{d}" fill="{shade}"/>'
                f'<g clip-path="url(#{cid})"><path d="{d}" fill="{base}" transform="translate(-2.4 -2.4)"/></g>'
                f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="2.6" stroke-linejoin="round"/>')

    def stroke(self, d, m, w):
        cap = 'fill="none" stroke-linecap="round" stroke-linejoin="round"'
        if self.flat:
            return (f'<path d="{d}" {cap} stroke="{BG}" stroke-width="{w + 3}"/>'
                    f'<path d="{d}" {cap} stroke="{self.color}" stroke-width="{w}"/>')
        base, shade = MAT[m]
        return (f'<path d="{d}" {cap} stroke="{INK}" stroke-width="{w + 5}"/>'
                f'<path d="{d}" {cap} stroke="{shade}" stroke-width="{w}"/>'
                f'<path d="{d}" {cap} stroke="{base}" stroke-width="{w * .55:.2f}" transform="translate(-.8 -.8)"/>')

    def op(self, o):
        k = o[0]
        if k == "part":
            return self.part(o[1], o[2], o[3])
        if k == "stroke":
            return self.stroke(o[1], o[2], o[3])
        if k == "detail":
            col = BG if self.flat else INK
            return f'<path d="{o[1]}" fill="none" stroke="{col}" stroke-opacity="{1 if self.flat else o[3]}" stroke-width="{o[2]}" stroke-linecap="round"/>'
        if k == "hl":
            return "" if self.flat else f'<path d="{o[1]}" fill="#FFFFFF" fill-opacity=".85"/>'
        if k == "spark":
            d = sparkle(o[1], o[2], round(o[3] * 1.35, 1))
            if self.flat:
                return f'<path d="{d}" fill="{self.color}"/>'
            return f'<path d="{d}" fill="#FFF6D0" stroke="{INK}" stroke-width="1.3" stroke-linejoin="round"/>'
        if k == "g":
            return f'<g transform="{o[1]}">'
        if k == "ge":
            return "</g>"


def medal(cat, ops):
    light, dark = CATS[cat]
    r = R(False)
    glyph = "".join(r.op(o) for o in ops)
    rim = circ(32, 32, 30)
    return f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" width="64" height="64">
<clipPath id="rim"><path d="{rim}"/></clipPath>
<path d="{rim}" fill="{dark}"/>
<g clip-path="url(#rim)"><path d="{rim}" fill="{light}" transform="translate(-2.6 -2.6)"/></g>
<path d="M12 22 Q17 10 30 7" fill="none" stroke="#FFFFFF" stroke-opacity=".55" stroke-width="2.2" stroke-linecap="round"/>
<path d="{rim}" fill="none" stroke="{INK}" stroke-width="2.6"/>
{"".join(f'<circle cx="{32 + 26.8 * math.cos(math.radians(a)):.1f}" cy="{32 + 26.8 * math.sin(math.radians(a)):.1f}" r="1" fill="{INK}" fill-opacity=".4"/>' for a in range(0, 360, 30))}
<clipPath id="disc"><path d="{circ(32, 32, 23.5)}"/></clipPath>
<path d="{circ(32, 32, 23.5)}" fill="#18141F"/>
<g clip-path="url(#disc)"><path d="{circ(32, 32, 23.5)}" fill="#332B44" transform="translate(2.2 2.6)"/></g>
<path d="{circ(32, 32, 23.5)}" fill="none" stroke="{INK}" stroke-width="2.4"/>
<g transform="translate(32 32.5) scale(.8) translate(-32 -32)">{glyph}</g>
</svg>
'''


def flat(cat, ops):
    r = R(True, CATS[cat][0])
    glyph = "".join(r.op(o) for o in ops)
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="1 1 62 62" width="48" height="48">\n{glyph}\n</svg>\n'


for kind, fn in (("medal", medal), ("flat", flat)):
    os.makedirs(os.path.join(OUT, kind), exist_ok=True)
    for name, (cat, ops) in GLYPHS.items():
        with open(os.path.join(OUT, kind, f"{name}.svg"), "w", encoding="utf-8") as f:
            f.write(fn(cat, ops))
print(len(GLYPHS))
