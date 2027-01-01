#!/usr/bin/env python3
"""Generate the twin's USD layers and save them through LunCoSim's document API.

    tools/build_scenes.py --api 4100 [--only depot,docking]    write layers with a running LunCoSim
    tools/build_scenes.py --print docking                      show one layer's source

tools/build.sh starts LunCoSim and runs this. Metres, kilograms, seconds. The shapes use the pieces and the materials of
the Lunar Starship twin (tools/models.py there), so that the depot is made like the ship it fills.

Axes of the travelling frame: x along the flight, y up from the Earth, z = x cross y. The depot stands at its origin with
the nose up; the other ship is at -x, back to back with it.
"""
import argparse, json, math, os, re, sys
from pathlib import Path

HOME = Path(__file__).resolve().parent.parent
LUNAR = Path(os.environ.get("LUNAR_STARSHIP", HOME.parent / "lunar-starship"))
sys.path.insert(0, str(LUNAR / "tools"))
import usd                                                                     # noqa: E402
usd.ROOT = HOME
from usd import Mesh, Sim, bind, emissive, indent, layer, looks, num, prim, surface, vec, xform          # noqa: E402
import models as M                                                             # noqa: E402
from models import Parts, add, ball, bell, bent, block, corners, lerp, pol, rad, ring, shaded, tube, turned   # noqa: E402

E, R = 0.01, 4.5
B, TOP, SHOULDER = -21.0, 31.1, 17.5            # as the steel ship: base of the hull, tip, where the nose begins
DROGUES, COUPLINGS, HALF, OUT = (10.0, 20.0), (5.2, 22.9), 0.95, 0.30      # as in both ship twins
LATCHED = 9.9                                   # between the axes of two docked ships
POD_AT, POD_UP, POD_LOW = (45, 135, 225, 315), 14.0, -15.0      # as in sim/models/Docking.mo
# Lowest point and height of the tanks: of the steel ship and the depot as in tools/build_scenes.py of the Starship twin, of the lunar
# ship as in tools/models.py of its twin, whose middle stands 4 m lower here.
LOX, CH4 = (-17.6, 18.25), (0.95, 13.65)
TANKS = dict(tanker=dict(lox=LOX, ch4=CH4), lander={n: (t[0]-4, t[1]) for n, t in (("lox", M.LOX_TANK), ("ch4", M.CH4_TANK))})
TANK_R = 4.38
STEEL = "@twin://starship/sim/components/ship.usda@</Ship>"
TANKER_CUT = "@twin://starship/sim/components/ship_cut.usda@</ShipCut>"
LANDER_CUT = "@twin://lunar-starship/sim/components/ship_cut.usda@</ShipCut>"
CRUISE = "@twin://lunar-starship/sim/components/ship_cruise.usda@</Ship>"          # with its solar arrays out
LANDER = "@twin://lunar-starship/sim/components/ship_stowed.usda@</Ship>"
BLUE, AMBER = (0.10, 0.36, 0.95), (0.95, 0.42, 0.08)            # oxygen, methane: colours of this twin's pictures

def nose_line(n=40):
    """The steel ship's nose, (radius, height): a tangent ogive, closed by a ball that meets it smoothly (tools/build_scenes.py of the Starship twin)."""
    long = TOP - SHOULDER; rho = (R*R + long*long)/(2*R); og = lambda f: math.sqrt(rho**2 - (long*f)**2) + R - rho
    line = [(og(0.94*i/n), SHOULDER + long*0.94*i/n) for i in range(n+1)]; lean = math.atan2(long*0.94, math.sqrt(rho**2 - (long*0.94)**2)); r = line[-1][0]/math.cos(lean); y = line[-1][1]
    return line + [(max(E, r*math.sin(a)), y - r*math.sin(lean) + r*math.cos(a)) for a in ((math.pi/2 - lean)*(1 - i/8) for i in range(1, 9))]
NOSE = nose_line()
def ogive(y):
    if y <= SHOULDER: return R
    for (r0, y0), (r1, y1) in zip(NOSE, NOSE[1:]):
        if y <= y1: return r0 + (r1-r0)*(y-y0)/(y1-y0)
    return E
def curve(y0, y1, n): return NOSE if y1 > NOSE[-2][1] else [(ogive(y0+(y1-y0)*i/n), y0+(y1-y0)*i/n) for i in range(n+1)]
def over(name, body): return prim("", name, body, over=True)
def ours(text):
    """The Lunar Starship twin's shaders, by its name."""
    return text.replace("@../shaders/", "@twin://lunar-starship/sim/shaders/").replace("@@", "@../shaders/")

M.MATS |= dict(
    Shell=shaded("Shell", "hull", jet_y=200.0, base_y=B, jets=24, stain=0.30, base_color=(0.78, 0.78, 0.765)),
    Lining=M.made("Lining", (0.30, 0.31, 0.33), 0.55, 0.45, 0.4, 0.1), Edge=M.made("Edge", (0.62, 0.63, 0.65), 0.6, 0.35, 0.3, 0.1),
    Soot=M.made("Soot", (0.10, 0.10, 0.105), 0.2, 0.7, 0.5, 0.3), Tiles=M.made("Tiles", (0.03, 0.03, 0.034), 0.0, 0.75, 0.4, 0.2),
    Wing=shaded("Wing", "lunco://shaders/solar_cells.wesl", cell_m=0.16, per_panel=8.0), Beacon=emissive("Beacon", (1.0, 1.0, 1.0), 30000.0))

# ---------------------------------------------------------------- the attitude thrusters
def pod(upper):
    """Four thrusters behind a low cover on the hull: x out of the hull, y to the nose, z round it. The one that blows out of the hull
    ends in the cover; the others lie in it and leave it at a slant, so their openings are long ovals with a scorched strip behind."""
    k = Parts(); s = 1 if upper else -1; high = 0.17; LONG, WIDE = 1.55, 0.56          # height of the cover, half its length and width: it fits beside the lunar ship's garage door
    def top(y, z):
        """Height of the cover over the hull at a place: flat in the middle, falling to the skin at its edge."""
        e = (abs(y/LONG)**3.2 + abs(z/WIDE)**3.2)**(1/3.2); return -0.03 + (high + 0.03)*(1 if e < 0.62 else max(0.0, 0.5 + 0.5*math.cos(math.pi*(e-0.62)/0.38)))
    skin = lambda y, z: 4.5 - math.sqrt(4.5**2 - z*z)                         # how far the round hull has fallen away
    at = lambda e, t: (lambda y, z: (top(y, z) - skin(y, z), y, z))(LONG*e*math.copysign(abs(math.sin(t))**0.625, math.sin(t)), WIDE*e*math.copysign(abs(math.cos(t))**0.625, math.cos(t)))
    cover = k("Cover", "White", True); ns, es = 64, [0.001, 0.3, 0.6, 0.66, 0.72, 0.78, 0.84, 0.9, 0.95, 1.0]
    cover.add([at(e, 2*math.pi*n/ns) for e in es for n in range(ns)], [[a*ns+n, a*ns+(n+1) % ns, (a+1)*ns+(n+1) % ns, (a+1)*ns+n] for a in range(len(es)-1) for n in range(ns)])
    seam = k("Seam", "Dark", True); seam.add([add(at(e, 2*math.pi*n/ns), (0.012, 0, 0)) for e in (0.985, 1.03) for n in range(ns)], [[n, (n+1) % ns, ns+(n+1) % ns, ns+n] for n in range(ns)])
    for n in range(20): t = 2*math.pi*(n+0.5)/20; c = at(0.93, t); tube(k("Bolts", "Alloy", True), c, add(c, (0.014, 0, 0)), 0.021, 8)
    # Straight out: the bell's rim stands a little over the cover.
    c = (high, 0.30*s, 0); r = 0.165
    turned(k("Bells", "Bell", True), c, add(c, (-1, 0, 0)), [(0.30*t - 0.03, r*(1 - 0.78*t**1.6)) for t in (i/10 for i in range(11))], 32)
    turned(k("Throats", "Black"), add(c, (-0.262, 0, 0)), add(c, (-1, 0, 0)), [(0, E/4), (0, r*0.24)], 16)
    turned(k("Rims", "Alloy", True), c, add(c, (1, 0, 0)), corners([(-0.03, r), (0.035, r), (0.035, r+0.022), (-0.03, r+0.03)]), 32); turned(k("Marks", "Soot", True), c, add(c, (1, 0, 0)), [(0.006, r+0.03), (0.006, r+0.11)], 32)
    # Along the hull: each opening is the slanted cut of a round bell, twice as long as wide.
    for (cy, cz), (dy, dz) in (((-0.25*s, 0.02), (0, 1)), ((-0.72*s, -0.02), (0, -1)), ((0.88*s, 0), (s, 0))):
        rr = 0.135; n = 36; place = lambda u, v, h, cy=cy, cz=cz, dy=dy, dz=dz: (lambda y, z: (top(y, z) - skin(y, z) + h, y, z))(cy + dy*u - dz*v, cz + dz*u + dy*v)
        loop = lambda q, h, back=0.0: [place(2.05*rr*q*math.cos(2*math.pi*i/n) - back, rr*q*math.sin(2*math.pi*i/n), h) for i in range(n)]
        def skinned(name, mat, *loops):
            m = k(name, mat, True); m.add([p for l in loops for p in l], [[a*n+i, a*n+(i+1) % n, (a+1)*n+(i+1) % n, (a+1)*n+i] for a in range(len(loops)-1) for i in range(n)])
        skinned("Rims", "Alloy", loop(1.22, 0.003), loop(1.16, 0.022), loop(1.0, 0.022), loop(0.98, 0.006))
        # The bell narrows towards its throat, which lies behind the opening; it is drawn as a shallow dark bowl, for the cover has no hole.
        skinned("Bowls", "Bell", loop(0.98, 0.010), loop(0.82, 0.009, 0.03)); skinned("Deep", "Soot", loop(0.82, 0.0095, 0.03), loop(0.5, 0.009, 0.09)); skinned("Throats", "Black", loop(0.5, 0.0095, 0.09), loop(0.001, 0.0095, 0.12))
        plume = k("Marks", "Soot", True); w = [(0.29, 0.09), (0.34, 0.10), (0.40, 0.03)]; plume.add([place(u, v*e, 0.005) for u, v in w for e in (-1, 1)], [[2*i, 2*i+1, 2*i+3, 2*i+2] for i in range(len(w)-1)])
    return ours(layer("Pod", prim("Xform", "Pod", k.model("/Pod")), "Pod of four attitude thrusters under a low cover: shape only. x out of the hull, y to the nose, z round it. Size of the bells after the Space Shuttle's primary thrusters; places are assumed (docs/MODEL.md)."))

def pods(jets=None, level=None, behind=False):
    """Eight pods, or the four `behind` the cut of a ship that is open, and, with `jets` the model that fires them, the gas of their 32 thrusters. `level` lets the lower axial ones blow for settling."""
    out = ""; n = 0
    for up, y in ((True, POD_UP), (False, POD_LOW)):
        s = 1 if up else -1
        for i, a in enumerate(POD_AT):
            gas = ""; shut = behind and a < 180
            for j, (at, turn) in enumerate((((0.20, 0.30*s, 0), (0, 0, 90)), ((0.17, -0.72*s, -0.10), (90, 0, 0)), ((0.17, -0.25*s, 0.10), (-90, 0, 0)), ((0.17, 0.96*s, 0), (180 if up else 0, 0, 0)))):
                n += 1; wire = f"{jets}.outputs:jet_{n}" if jets else f"{level}.outputs:jet_gas" if level and not up and j == 3 else None
                if wire and not shut: gas += jet(f"Gas{n}", wire, at, turn, n, long=16.0 if j == 3 else 13.0, **({"sunlit": 1.3, "glow_cd_m2": 200000.0} if level else {}))
            if not shut: out += prim("Xform", f"Pod{'U' if up else 'L'}{i+1}", xform(pol(R-0.02, a, y), (0, -a, 0)) + gas, refs=f"@../components/pod_{'upper' if up else 'lower'}.usda@</Pod>")
    return out

def bounds(r, h, extra=""):
    return f'double radius = {num(r)}\ndouble height = {num(h)}\nfloat3[] extent = [{vec((-r, -h/2, -r))}, {vec((r, h/2, r))}]\n' + extra
def wired(wires): return "".join(f"double inputs:{k}.connect = <{v}>\n" for k, v in wires.items())
def shown(name, kind, shader, r, h, at, doc, driven, **values):
    """A component that one of the twin's shaders draws inside a Cylinder on Y; the scene connects `driven` on its Bounds."""
    P = "/" + name
    text = "".join(f"color3f inputs:{k} = {vec(v)}\n" if isinstance(v, tuple) else f"float inputs:{k} = {num(v)}\n" for k, v in values.items()) + "".join(f"float inputs:{k} = 0.0\n" for k in driven)
    body = prim("Scope", "Looks", prim("Material", "Look", f"token outputs:{kind}.connect = <{P}/Looks/Look/Shader.outputs:{kind}>\n" + prim("Shader", "Shader", f'uniform token info:implementationSource = "sourceAsset"\nuniform asset info:wesl:sourceAsset = @../shaders/{shader}.wesl@\n{text}token outputs:{kind}\n')))
    body += prim("Cylinder", "Bounds", 'uniform token axis = "Y"\n' + bounds(r, h, xform(at)) + ('uniform token purpose = "render"\nbool primvars:doNotCastShadows = true\n' if kind == "volume" else "") + f"rel material:binding = <{P}/Looks/Look>\n" + "".join(f"custom double inputs:{k} = 0.0\n" for k in driven), ["MaterialBindingAPI"])
    return layer(name, prim("Xform", name, body), doc)
def values(**v): return over("Looks", over("Look", over("Shader", "".join(f"float inputs:{k} = {num(x)}\n" for k, x in v.items()))))
def jet(name, wire, at, turn, seed, bound=5.0, long=13.0, **more):
    return prim("Xform", name, xform(at, turn) + values(bound_m=bound, length_m=long, seed=seed*3.7, **more) + over("Bounds", bounds(bound, long, xform((0, -long/2, 0))) + wired({"level": wire})), refs="@../components/thruster_gas.usda@</ThrusterGas>")

# ---------------------------------------------------------------- the depot
def probes(k, side=180):
    """What the depot holds other ships with: four probes that enter their drogues, two couplings that meet theirs."""
    out = pol(1, side); across = pol(1, side+90); at = lambda y, x, r: add(add((0, y, 0), across, x), out, r)
    tip = LATCHED - R + 0.20
    for h in DROGUES:
        for x in (-HALF, HALF):
            y = B + h; a, b = at(y, x, R-0.1), at(y, x, tip); l = tip - R + 0.1
            turned(k("ProbeBases", "White", True), a, b, corners([(0, 0.60), (0.26, 0.60), (0.36, 0.50), (0.36, 0.2)]), 36)
            turned(k("ProbeShafts", "Chrome", True), a, b, corners([(0.3, 0.155), (l-0.42, 0.155)]), 28)
            turned(k("ProbeHeads", "Steel", True), a, b, corners([(l-0.44, 0.155), (l-0.42, 0.235), (l-0.34, 0.235), (l-0.05, 0.12), (l, 0.05), (l, E)]), 28)
            turned(k("ProbeRings", "Safety", True), a, b, corners([(0.42, 0.157), (0.42, 0.20), (0.49, 0.20), (0.49, 0.157)]), 28)
    for h, mat in zip(COUPLINGS, ("Steel", "Copper")):
        y = B + h; a, b = at(y, 0, R-0.1), at(y, 0, LATCHED - R - OUT); l = LATCHED - 2*R - OUT + 0.1
        turned(k("SleeveBases", "White", True), a, b, corners([(0, 0.56), (0.20, 0.56), (0.28, 0.48), (0.28, 0.3)]), 36)
        turned(k("Sleeves" + mat, mat, True), a, b, corners([(0.2, 0.30), (l-0.10, 0.30), (l-0.10, 0.37), (l, 0.37), (l, 0.22)]), 36)
        for q in (0.34, 0.42, 0.50): turned(k("Bellows", "Alloy", True), a, b, [(q-0.03, 0.30), (q, 0.345), (q+0.03, 0.30)], 36)
def engines(k):
    for i in range(3):
        x, _, z = pol(1.05, 90+120*i); bell(k, (x, z), B-0.35, 0.65, 0.12, 1.55)
        x, _, z = pol(2.85, 30+120*i); bell(k, (x, z), B-0.95, 1.18, 0.14, 2.55)
def base(k):
    skirt = k("BaseRing", "Coat", True)
    for q in (((R, B), (R+0.06, B)), ((R+0.06, B), (R+0.06, B+0.35)), ((R+0.06, B+0.35), (R, B+0.45))): skirt.lathe(list(q), 96)
    bay = k("Bay", "Dark", True); bay.lathe([(E, B+3.1), (2.2, B+2.95), (3.6, B+2.3), (R-0.10, B+1.1)], 64); bay.lathe([(R-0.10, B+1.1), (R-0.10, B)], 64); bay.lathe([(R-0.10, B), (R, B)], 96)
    engines(k)
def wings(k):
    """Two solar wings on the far side, unrolled: a mast, a blanket of cells on a spreader at each end."""
    for s in (-1, 1):
        a = math.radians(38*s); out = (math.cos(a), 0, math.sin(a)); across = (0, 1, 0); y = 9.0
        p = lambda r, h: (out[0]*r, y + h, out[2]*r)
        tube(k("WingRoots", "White", True), p(R-0.2, 0), p(R+1.0, 0), 0.42, 28); tube(k("WingMasts", "Alloy", True), p(R+0.9, 0), p(R+19.4, 0), 0.10, 16)
        for r in (R+1.6, R+19.2): tube(k("Spreaders", "White", True), p(r, -2.35), p(r, 2.35), 0.13, 18)
        for h0, h1 in ((-2.2, -0.16), (0.16, 2.2)):
            side = (-out[2], 0, out[0])
            for face, mat in ((0.012, "Wing"), (-0.012, "Warm")):
                pts = [add(p(r, h), side, face) for r, h in ((R+1.72, h0), (R+19.08, h0), (R+19.08, h1), (R+1.72, h1))]
                k("Cells" if mat == "Wing" else "Backs", mat).add(pts, [[0, 1, 2, 3]])
        for i in range(1, 9): r = R + 1.72 + 17.36*i/9; tube(k("Battens", "Alloy"), p(r, -2.25), p(r, 2.25), 0.028, 8)
def depot():
    P = "/Depot"; k = Parts(); hull = k("Hull", "Shell", True)
    hull.lathe([(R, B), (R, SHOULDER)], 96); hull.lathe(NOSE, 96)
    base(k); probes(k); wings(k)
    # Bands of insulation over the tanks, raceways, antennas and lamps.
    for y in (LOX[0], LOX[0]+LOX[1]+0.35, CH4[0]+CH4[1]+0.4): ring(k("Bands", "Grey", True), y, R, 0.30, 0.035, 96)
    race = k("Raceways", "White")
    for a in (82, 278):
        for i in range(11): y0 = B + 2.6 + 32.6*i/11; race.beam(pol(R+0.05, a, y0), pol(R+0.05, a, y0+32.6/11-0.03), 0.62, 0.14)
    for a in (110, 250, 20, 340): y = 19.4; r = ogive(y); block(k("Antennas", "Warm"), (0, 0, 0), (0.05, 0.62, 0.42), 0.02, lambda p, a=a, r=r: add(add(pol(r+0.02+p[0]-0.27*p[1], a), pol(1, a+90), p[2]), (0, 19.4+p[1], 0)))
    M.lettering(k("Lettering", "Dark"), "LUNCO", 128, 9.2, 1.7)
    for a in (150, 210):
        for y in (B+7.2, B+22.8): tube(k("LampBases", "Alloy", True), pol(R-0.02, a, y), pol(R+0.16, a, y), 0.13); ball(k("Lamps", "Beacon", True), pol(R+0.18, a, y), 0.085)
    return ours(layer("Depot", prim("Xform", "Depot", k.model(P)), "Propellant depot: shape only. A Starship without flaps and heat shield, white and insulated, with solar wings and the gear that holds other ships at -x. SpaceX has shown no final design: shape and sizes are assumed (docs/MODEL.md)."))

# ---------------------------------------------------------------- the depot cut open. The other ships' cuts are in their own twins
def cut(name, outer, doc, more=lambda k: None, shift=0.0):
    """The half with z < 0 of a ship, its two tanks and their pipes. `outer` is the material outside."""
    P = "/" + name; k = Parts(); lo, hi = math.pi, 2*math.pi
    k("Hull", outer, True).lathe([(R, B), (R, SHOULDER)], 64, lo, hi); k("Hull", outer, True).lathe(curve(SHOULDER, TOP, 40), 64, lo, hi)
    inner = k("Inside", "Lining", True); T = R - 0.10
    inner.lathe([(T, B+0.9), (T, LOX[0]-0.1)], 64, lo, hi); inner.lathe([(T, CH4[0]+CH4[1]+0.3), (T, SHOULDER)], 64, lo, hi); inner.lathe([(max(E, r-0.10), y) for r, y in curve(SHOULDER, TOP, 40)], 64, lo, hi)
    # Frames and stringers of the nose, so that the empty room reads as a room.
    for y in (16.4, 18.6, 20.8, 23.0, 25.2, 27.4): r = ogive(y) - 0.12; ring(k("Frames", "Alloy"), y, r-0.16, 0.10, 0.16, 48, lo, hi)
    for a in range(195, 360, 15): bent(k("Stringers", "Alloy"), [pol(ogive(y)-0.14, a, y) for y in (15.0, 18.0, 21.0, 24.0, 26.5, 28.5)], 0.035, 6)
    edge = k("CutEdge", "Edge")
    def rim(points, w=0.10):
        """The cut face of a wall whose outer line runs through (radius, height)."""
        for s in (-1, 1):
            for (r0, y0), (r1, y1) in zip(points, points[1:]): edge.add([(s*r0, y0, 0), (s*r1, y1, 0), (s*max(0, r1-w), y1, 0), (s*max(0, r0-w), y0, 0)], [[0, 1, 2, 3]])
    rim([(R, B)] + curve(SHOULDER, TOP, 40))
    for y0, h in (LOX, CH4):            # the ends are drawn flat, as the liquid's model has them
        for y in (y0-0.05, y0+h+0.05): k("Tanks", "Lining").lathe([(TANK_R, y), (E, y)], 64, lo, hi); edge.add([(-TANK_R, y-0.05, 0), (TANK_R, y-0.05, 0), (TANK_R, y+0.05, 0), (-TANK_R, y+0.05, 0)], [[0, 1, 2, 3]])
        k("Tanks", "Lining").lathe([(TANK_R+0.03, y0), (TANK_R+0.03, y0+h)], 64, lo, hi)
        for q in range(1, int(h/2.2)+1): ring(k("TankFrames", "Alloy"), y0 + 2.2*q, TANK_R-0.13, 0.09, 0.15, 64, lo, hi)
    engines(k); more(k)
    return ours(layer(name, prim("Xform", name, (xform((0, shift, 0)) if shift else "") + k.model(P)), doc))
def liquid(name, tank, what, mass, pace, push=None, seed=0, settled=False, stir=0.03, flow=None, port=0.0):
    """The core's liquid in one of our tanks. `mass` and `push` are the outputs that say how much there is and how the ship is pushed."""
    (y0, h), r = tank, TANK_R - 0.06; here = lambda k, v: f"custom double parameters:{k} = {float(v)!r}\n"
    kind = dict(density=1140, surface_tension=0.0132) if what == "lox" else dict(density=424, surface_tension=0.0137)
    body = xform((0, y0 + h/2, 0)) + over("Liquid", "".join(here(k, v) for k, v in (dict(radius_m=r, height_m=h, pace=pace, lower_start=float(settled), stir_start_mps=0 if settled else stir) | kind).items()) + wired({"mass_kg": mass} | ({"accel_y": push} if isinstance(push, str) else {}) | ({"flow_kgs": flow} if flow else {})))
    if isinstance(push, float): body = body.replace("custom double parameters:pace", f"custom double inputs:accel_y = {push}\ncustom double parameters:pace", 1)
    look = f"float inputs:radius_m = {num(r)}\nfloat inputs:height_m = {num(h)}\nfloat inputs:cut = 1.0\ncolor3f inputs:color = {vec(BLUE if what == 'lox' else AMBER)}\nfloat inputs:light_cd_m2 = 15000.0\nfloat inputs:seed = {num(seed)}\nfloat inputs:port_x = {num(port)}\n"
    return prim("Xform", name, body + over("Looks", over("Liquid", over("Shader", look))) + over("Bounds", bounds(r, h)), refs="@lunco://components/propulsion/tank_liquid.usda@")
def pipe(name, points, what, wire, r=0.24):
    """A line through points in the plane of the cut, along which the flow is shown."""
    body = ""
    for i, (a, b) in enumerate(zip(points, points[1:])):
        d = add(b, a, -1); l = math.dist(a, b)
        body += prim("Xform", f"Run{i}", xform(lerp(a, b, 0.5), (0, 0, -math.degrees(math.atan2(d[0], d[1])))) + over("Bounds", bounds(r, l + r) + wired({"flow": wire, "shift_m": wire.replace("_level", "_shift_m")})), refs=f"@../components/pipe_{what}.usda@</Pipe{what.title()}>")
    return prim("Xform", name, body)

# ---------------------------------------------------------------- scenes
def outputs(model):
    """Every output that a model declares."""
    names = []
    for line in re.findall(r"^  (?:discrete )?output Real (.+?);", re.sub(r'"[^"]*"', "", (HOME / f"sim/models/{model}.mo").read_text()), re.M):
        while "(" in line: line = re.sub(r"\([^()]*\)", "", line)
        names += [n.split("=")[0].strip() for n in line.split(",")]
    return names
def program(name, model, parameters=None, wires=None, inputs=None):
    asset = model if "://" in model else f"../models/{model}.mo"
    out = ["orbit_time_s"] + [f"{k}_{a}" for k in ("position", "velocity") for a in "xyz"] if "://" in model else outputs(model)
    b = f'uniform token info:implementationSource = "sourceAsset"\nuniform asset info:sourceAsset = @{asset}@\n'
    b += "".join(f"custom double parameters:{k} = {float(v)!r}\n" for k, v in (parameters or {}).items()) + "".join(f"double inputs:{k} = {num(v)}\n" for k, v in (inputs or {}).items())
    b += "".join(f"double inputs:{k}.connect = <{v}>\n" for k, v in (wires or {}).items()) + "".join(f"double outputs:{k}\n" for k in out)
    return prim("Scope", name, b, ["LunCoProgramAPI"])
def script(name, file, extra=""): return prim("Scope", name, f'uniform token info:implementationSource = "sourceAsset"\nuniform asset info:sourceAsset = @{file}@\n' + extra, ["LunCoProgramAPI"])

ARM = 200.0
def slide(name, at, inner):
    """A prim that a program can shift. LunCoSim lets a program turn a part of something that flies, not shift it. So
    each axis has a pair of arms, like a scissor lift: turned by t, -2t and t they shift the end by 2*ARM*cos(t) along
    the axis and leave its attitude as it was. sim/scripts/slide.rhai sets the angles."""
    for axis in (2, 1, 0):
        t = math.degrees(math.acos(at[axis]/(2*ARM))); hinge = 0 if axis == 2 else 2; step = [0, 0, 0]; step[axis] = ARM
        turn = lambda a: tuple(a if i == hinge else 0 for i in range(3)); n = "XYZ"[axis]
        inner = prim("Xform", n + "1", xform((0, 0, 0), turn(t)) + prim("Xform", n + "2", xform(step, turn(-2*t)) + prim("Xform", n + "3", xform(step, turn(t)) + inner)))
    return prim("Xform", name, inner)
END = "X1/X2/X3/Y1/Y2/Y3/Z1/Z2/Z3"

EPOCH = 2461396.0                 # 21 December 2026, 12:00: the day of the Starship twin's flight
SHIP_TURN = {"tanker": 90, "lander": -90}        # turns the ship's back, +z or -z in its own twin, to +x
def camera(name, eye, look, focal=35.0):
    """A camera in the travelling frame: its eye and its aim are prims, which a program may move."""
    return (slide(name + "Eye", (eye[0], eye[1], eye[2]-1), prim("Xform", "At", xform((0, 0, 0)))) + slide(name + "Look", look, prim("Xform", "At", xform((0, 0, 0)))) + prim("Camera", name,
        f'uniform token lunco:cameraRole = "viewport"\nuniform token lunco:cameraPose = "aimed"\nrel lunco:cameraAim:target = <{{local}}/{name}Look/{END}/At>\nrel lunco:cameraAim:anchor = <{{local}}/{name}Eye/{END}/At>\ndouble3 lunco:cameraAim:offset = (0, 0, 1)\nuniform token lunco:cameraAim:offsetAxes = "anchor"\nuniform token lunco:cameraAim:up = "anchor"\n'
        f"float focalLength = {num(focal)}\nfloat verticalAperture = 36\nfloat horizontalAperture = 20.25\nfloat2 clippingRange = (0.3, 100000000)\n", ["LunCoCameraAPI"]))
def orbiting(name, inside, doc, scripts, orbit=None, anomaly=158.0, more="", node=80.0, exposure=14.3, fill=900.0, epoch=EPOCH, air=True):
    """A scene that flies round the Earth with `inside`, which stands in the travelling frame."""
    W = "/" + name; F = f"{W}/Flight"; O = f"{F}/Orbit"
    if orbit is None: orbit = program("Orbit", "lunco://models/LunCo/Orbits/SecularOrbit.mo", dict(semi_major_axis=6778137.0, eccentricity=0.0005, inclination_deg=30.5, raan_deg=node, arg_periapsis_deg=0.0, mean_anomaly_deg=anomaly, epoch_s=(epoch - 2451545.0)*86400), {"celestial_time_s": F + ".outputs:celestial_time_s"})
    state = {f"{k}_{a}": f"{O}.outputs:{k}_{a}" for k in ("position", "velocity") for a in "xyz"}
    b = f"double lunco:time:epochJd = {epoch}\ndouble lunco:anchor:lat = 0.0\ndouble lunco:anchor:lon = 0.0\ndouble lunco:anchor:height = 400000.0\nint lunco:anchor:body = 399\n"
    b += prim("DistantLight", "Sun", "float inputs:shadow:distance = 400\nfloat lunco:shadow:firstCascadeFarBound = 60\n", refs="@lunco://lighting/sun.usda@</Sun>")
    b += prim("LunCoEnvironment", "Environment", f"float lunco:env:exposureEv100 = {exposure}\n") + prim("DomeLight", "Fill", f"float inputs:intensity = {num(fill)}\ncolor3f inputs:color = (0.6, 0.75, 1.0)\n")
    b += prim("Xform", "Stars", refs="@lunco://components/environment/starfield_sky.usda@</StarfieldSky>") + prim("", "SolarSystem", refs="@lunco://celestial/solar_system.usda@</SolarSystem>")
    fly = "int lunco:orbit:body = 399\ndouble outputs:celestial_time_s = 0.0\ndouble outputs:celestial_rate = 1.0\n" + f"double inputs:orbit_time_s.connect = <{O}.outputs:orbit_time_s>\n" + "".join(f"double inputs:orbit_{k}.connect = <{v}>\n" for k, v in state.items())
    fly += orbit + program("Frame", "OrbitFrame", None, {"celestial_time_s": O + ".outputs:orbit_time_s"} | state)
    b += prim("Xform", "Flight", fly + prim("Xform", "Local", xform(None, (0, 0, 0)) + inside.replace("{local}", F + "/Local")), ["LunCoOrbitAPI", "LunCoOrbitStateAPI"])
    b += more + "".join(script(n, f) for n, f in scripts)
    if not air: b = "bool lunco:atmosphere:enabled = false\n" + b          # a map without haze
    text = layer(name, prim("Xform", name, b, ["LunCoEpochAPI"] + ([] if air else ["LunCoAnchorAPI", "LunCoAtmosphereAPI"]), meta=['kind = "group"']), doc)
    return ours(text)

def ship(kind, jets=None, level=None, at=(-LATCHED, 0, 0)):
    body = prim("Xform", "Shape", xform((0, -4, 0) if kind == "lander" else (0, 0, 0), (0, SHIP_TURN[kind], 0)) + (over("Thrusters", 'token visibility = "invisible"\n') if kind == "lander" else ""), refs=CRUISE if kind == "lander" else STEEL)
    return slide("Ship", at, prim("Xform", "Hull", xform((0, 0, 0), (0, 0, 0)) + body + pods(jets, level)))
def cut_open(kind):
    """The half of a ship that its own twin cuts open, with its back to +x."""
    return prim("Xform", "Shape", xform((0, -4, 0) if kind == "lander" else (0, 0, 0), (0, SHIP_TURN[kind], 0)) + (over("Thrusters", 'token visibility = "invisible"\n') if kind == "lander" else ""), refs=LANDER_CUT if kind == "lander" else TANKER_CUT)
def standing_depot(): return prim("Xform", "Depot", pods(), refs="@../components/depot.usda@</Depot>")
CAMS = lambda: camera("Main", (-26, 9, 66), (-6, 3, 0), 40) + camera("Side", (-5, -2, 34), (-5, -5, 0), 35) + camera("Far", (-90, 40, 120), (-6, 0, 0), 50)

def docking(kind="tanker", name="Docking", **parameters):
    load = dict(ship_kg=236000, com_m=-9) if kind == "tanker" else dict(ship_kg=158000, com_m=-4)
    more = program("Control", "Docking", load | parameters)
    who = "A tanker" if kind == "tanker" else "The lunar Starship"
    return orbiting(name, standing_depot() + ship(kind, f"/{name}/Control", at=(-34, 0.7, -0.9)) + CAMS(), f"{who} closes in on the depot on its attitude thrusters, touches and is latched.", [("Pilot", "../scripts/travel.rhai")], more=more)

def transfer(kind="tanker", name="Transfer", **parameters):
    T = f"/{name}/Process.outputs:"; Y = lambda h: B + h; x = -LATCHED
    flow = lambda n: f"{T}{n}_level"
    pace = parameters.get("pace", 1)
    gives, takes = ("from", "to") if kind == "tanker" else ("to", "from")          # the ship gives, or the depot does
    fill = lambda part, n, seed: liquid(f"Liquid{part}{n}", TANKS[kind if part == gives else "tanker"][n], n, f"{T}{part}_{n}_kg", pace, T + "push_mps2", seed, flow=f"{T}{part}_{n}_kgs", port=3.3 if part == gives else -3.3)
    ends = lambda s: xform((0, 0, 0))
    inside = prim("Xform", "Depot", fill(takes, "lox", 1) + fill(takes, "ch4", 2) + pods(None, f"/{name}/Process", True), refs="@../components/depot_cut.usda@</DepotCut>")
    inside += prim("Xform", "Ship", xform((x, 0, 0)) + fill(gives, "lox", 3) + fill(gives, "ch4", 4) + pods(None, f"/{name}/Process", True) + cut_open(kind))
    # Lines in the plane of the cut: from just over the floor of one tank, through the coupling, to just over the floor of the other.
    # Each stays inside the tanks and the couplings, for these sit just above the floors of the ships that give.
    z = 0.12; way = lambda points: points if kind == "tanker" else points[::-1]
    for n, h in zip(("lox", "ch4"), COUPLINGS):
        floor = lambda who: TANKS[who][n][0] + 0.42
        inside += pipe(f"Pipe{n.title()}", way([(x+3.3, floor(kind), z), (x+3.3, Y(h), z), (-3.3, Y(h), z), (-3.3, floor("tanker"), z)]), n, flow(n))
    return orbiting(name, inside + CAMS(), "Propellant flows from one ship to the other. Both are cut open.", [("Pilot", "../scripts/travel.rhai")], more=program("Process", "Transfer", parameters, {f"covered_{n}": f"/{name}/Flight/Local/{'Ship' if kind == 'tanker' else 'Depot'}/Liquidfrom{n}/Liquid.outputs:covered" for n in ("lox", "ch4")}))

def campaign():
    T = "/Campaign/Tankers.outputs:"
    fill = lambda n, seed: liquid(f"Liquid{n}", LOX if n == "lox" else CH4, n, f"{T}{n}_kg", 55, 0.001, seed, settled=True, flow=f"{T}{n}_kgs", port=-3.3)      # weeks in a second: settled all the time
    inside = prim("Xform", "Depot", fill("lox", 1) + fill("ch4", 2) + pods(behind=True), refs="@../components/depot_cut.usda@</DepotCut>")
    return orbiting("Campaign", inside + ship("tanker") + CAMS(), "Time-lapse: one tanker after the other fills the depot, until it holds what the lunar Starship needs.", [("Pilot", "../scripts/travel.rhai")], more=program("Tankers", "Campaign"))

def lander_in_place():
    """The Starship twin's ship is hidden, the lunar ship stands in its place."""
    return over("Shape", 'token visibility = "invisible"\n') + prim("Xform", "Lander", xform((0, -4, 0), (0, 90, 0)) + over("Thrusters", 'token visibility = "invisible"\n'), refs=LANDER)
# The Starship twin's flame, at the lunar ship's engines: in its own twin they stand at 90 and 30 degrees, and the ship is turned by -90.
FLAME = over("Glow", over("Looks", over("Gas", over("Shader", "color3f inputs:ring_radius_m = (1.05, 2.85, 0.0)\ncolor3f inputs:ring_phase = (0.0, 1.0472, 0.0)\n"))))
def climb():
    """The end of the climb: the Starship twin's flight to orbit with the lunar ship's masses."""
    return layer("Orbit", prim("Xform", "Orbit", CLIMB + over("Stack", over("Ship", over("Body", lander_in_place() + FLAME))), refs="@twin://starship/sim/scenes/orbit.usda@"), "The lunar Starship's climb to orbit, from the moment the booster is caught.")
def launch():
    """The Starship twin's launch with the lunar ship on the booster. It weighs what the other ship weighs there, 1203.4 t, so the flight is the same."""
    body = lander_in_place() + FLAME
    cam = lambda name, at, look, focal: prim("Camera", name, f"float focalLength = {focal}\nfloat2 clippingRange = (0.5, 200000)\nfloat exposure:fStop = 11\nfloat exposure:iso = 100\nfloat exposure:responsivity = 1\nfloat exposure:time = 0.004\ndouble3 lunco:cameraLookAt = {vec(look)}\n" + xform(at), ["LunCoCameraAPI"])
    b = over("ShipFlight", "custom double parameters:dry_kg = 120000\ncustom double parameters:payload_kg = 5000\ncustom double parameters:propellant_start_kg = 1078388.1\n")
    b += over("Rig", over("Stack", over("Ship", over("Body", body)))) + cam("Low", (118, 6, 205), (0, 78, 0), 30) + cam("Face", (150, 70, 250), (0, 92, 0), 60)
    return layer("Launch", prim("Xform", "Launch", b, refs="@twin://starship/sim/scenes/launch.usda@"), "The lunar Starship lifts off on Super Heavy.")

EXHAUST = "@lunco://components/propulsion/vacuum_exhaust.usda@"
def departure():
    D = "/Departure/Flight/Orbit.outputs:"; plume = ""         # the vacuum engines stand at 30, 150 and 270 degrees in the ship's twin, and the ship is turned by 90
    for i in range(3):
        px, _, pz = pol(2.85, 120*i); r, l = 34.0, 90.0
        plume += prim("Xform", f"Plume{i+1}", xform((px, -17.95, pz)) + over("Looks", over("Gas", over("Shader", "".join(f"float inputs:{k} = {num(v)}\n" for k, v in dict(bound_m=r, length_m=l, nozzle_m=1.18, spread=6.0, luminance_cd_m2=420000.0, core_m=9.0, steps=64).items()))))
            + over("Bounds", f"double radius = {r}\ndouble height = {l}\nfloat3[] extent = [{vec((-r, -l/2, -r))}, {vec((r, l/2, r))}]\n" + xform((0, -l/2, 0)) + f"double inputs:level.connect = <{D}level>\ndouble inputs:spread = 6.0\n"), refs=EXHAUST)
    glow = prim("SphereLight", "EngineLight", f"color3f inputs:color = (1.0, 0.82, 0.62)\nfloat inputs:intensity = 0.0\nfloat inputs:radius = 1.6\nbool inputs:shadow:enable = false\nfloat lunco:light:range = 3000\ndouble inputs:light_intensity = 0\ndouble inputs:light_intensity.connect = <{D}light_lm>\n" + xform((0, -24, 0)), ["ShadowAPI", "LunCoLightAPI"])
    body = prim("Xform", "Ship", xform((0, 0, 0), (0, 0, -90)) + prim("Xform", "Shape", xform((0, 0, 0), (0, -90, 0)) + over("Thrusters", 'token visibility = "invisible"\n'), refs=LANDER) + pods() + plume + glow)
    return orbiting("Departure", body + CAMS(), "The full lunar Starship leaves for the Moon.", [("Pilot", "../scripts/travel.rhai")], orbit=program("Orbit", "Departure", dict(node_deg=80.0, place_deg=158.0), {"celestial_time_s": "/Departure/Flight.outputs:celestial_time_s"}))

# ---------------------------------------------------------------- maps
EARTH, MU, INCLINED = 6778137.0, 3.986004418e14, 30.5
def through(ra, dec):
    """Node and place on the orbit, degrees, of the orbit of the depot that passes over a direction."""
    u = math.asin(math.sin(math.radians(dec))/math.sin(math.radians(INCLINED)))
    return (ra - math.degrees(math.atan2(math.cos(math.radians(INCLINED))*math.sin(u), math.cos(u)))) % 360, math.degrees(u) % 360
def moon(jd):
    """Right ascension, declination (degrees, axes of the day) and distance (m) of the Moon: the largest terms of Meeus, Astronomical Algorithms, chapter 47."""
    T = (jd - 2451545)/36525; sn = lambda x: math.sin(math.radians(x)); cs = lambda x: math.cos(math.radians(x))
    L = 218.3164477 + 481267.88123421*T; D = 297.8501921 + 445267.1114034*T; S = 357.5291092 + 35999.0502909*T; A = 134.9633964 + 477198.8675055*T; F = 93.272095 + 483202.0175233*T
    lon = L + 6.288774*sn(A) + 1.274027*sn(2*D-A) + 0.658314*sn(2*D) + 0.213618*sn(2*A) - 0.185116*sn(S) - 0.114332*sn(2*F) + 0.058793*sn(2*D-2*A) + 0.057066*sn(2*D-S-A) + 0.053322*sn(2*D+A) + 0.045758*sn(2*D-S) - 0.040923*sn(S-A) - 0.03472*sn(D) - 0.030383*sn(S+A)
    lat = 5.128122*sn(F) + 0.280602*sn(A+F) + 0.277693*sn(A-F) + 0.173237*sn(2*D-F) + 0.055413*sn(2*D-A+F) + 0.046271*sn(2*D-A-F)
    far = 385000.56 - 20905.355*cs(A) - 3699.111*cs(2*D-A) - 2955.968*cs(2*D) - 569.925*cs(2*A) + 246.158*cs(2*D-2*A) - 152.138*cs(2*D-S-A) - 170.733*cs(2*D+A) - 204.586*cs(2*D-S) - 129.62*cs(S-A) + 108.743*cs(D) + 104.755*cs(S+A)
    e = 23.4393; x, y, z = cs(lat)*cs(lon), cs(lat)*sn(lon)*cs(e) - sn(lat)*sn(e), cs(lat)*sn(lon)*sn(e) + sn(lat)*cs(e)
    return math.degrees(math.atan2(y, x)) % 360, math.degrees(math.asin(z)), far*1000
def trail(name, reach, start, stop, wide, color, wires, pieces=360, faint=0.0, glow=60000.0):
    """A path round the middle of the Earth: `reach` gives the distance at an angle, which counts from +y towards +x."""
    mesh = Mesh(); rows = []; n = 10
    for i in range(pieces+1):
        a = start + (stop-start)*i/pieces; r = reach(a); w = wide(a) if callable(wide) else wide
        rows += [((r + w*math.cos(q))*math.sin(a), (r + w*math.cos(q))*math.cos(a), w*math.sin(q)) for q in (2*math.pi*j/n for j in range(n))]
    mesh.add(rows, [[i*n+j, i*n+(j+1) % n, (i+1)*n+(j+1) % n, (i+1)*n+j] for i in range(pieces) for j in range(n)])
    look = f"color3f inputs:color = {vec(color)}\n" + "".join(f"float inputs:{k} = {num(v)}\n" for k, v in dict(glow_cd_m2=glow, from_rad=start, to_rad=stop, head=0, tail=0, faint=faint).items())
    path = "{map}/" + name
    return prim("Xform", name, prim("Scope", "Looks", prim("Material", "Look", f"token outputs:surface.connect = <{path}/Looks/Look/Shader.outputs:surface>\n" + prim("Shader", "Shader", 'uniform token info:implementationSource = "sourceAsset"\nuniform asset info:wesl:sourceAsset = @@trail.wesl@\n' + look + "token outputs:surface\n")))
        + mesh.usd("Line", path + "/Looks/Look", True, "".join(f"custom double inputs:{k} = 0.0\n" for k in wires) + wired(wires) + "bool primvars:doNotCastShadows = true\n"))
MAP_ARM = 2.5e8         # half of the longest distance that a dot can have; as in sim/scripts/travel.rhai
def dot(name, size, color):
    """A ball at an angle and a distance from the middle of the Earth: an arm that turns, with a scissor along it (see `slide`)."""
    look = prim("Scope", "Looks", prim("Material", "Glow", f"token outputs:surface.connect = <{{map}}/{name}/A/B/C/Looks/Glow/Shader.outputs:surface>\n" + prim("Shader", "Shader", f'uniform token info:id = "UsdPreviewSurface"\ncolor3f inputs:diffuseColor = (0, 0, 0)\ncolor3f inputs:emissiveColor = {vec(tuple(45000*c for c in color))}\nfloat inputs:roughness = 1.0\ntoken outputs:surface\n')))
    ball_ = prim("Sphere", "Ball", f"double radius = {num(size)}\nfloat3[] extent = [{vec((-size,)*3)}, {vec((size,)*3)}]\nbool primvars:doNotCastShadows = true\n" + bind(f"{{map}}/{name}/A/B/C/Looks/Glow"), ["MaterialBindingAPI"])
    turn = lambda: xform((0, 0, 0), (0, 0, 0))
    return prim("Xform", name, turn() + prim("Xform", "A", turn() + prim("Xform", "B", xform((MAP_ARM, 0, 0), (0, 0, 0)) + prim("Xform", "C", xform((MAP_ARM, 0, 0), (0, 0, 0)) + look + ball_))))
def mapped(name, inside, eye, look, focal, doc, model, far=3e8, **more):
    """A map: the middle of the Earth is the origin, y towards the launch or the start, z out of the plane of flight."""
    at = f"/{name}/Flight/Local/Map"; near = far/3e6
    body = inside + prim("Xform", "Swing", xform((0, 0, 0), (0, 0, 0)) + prim("Xform", "Eye", xform(eye))) + prim("Xform", "Look", xform(look)) + prim("Camera", "Main",
        f'uniform token lunco:cameraRole = "viewport"\nuniform token lunco:cameraPose = "aimed"\nrel lunco:cameraAim:target = <{at}/Look>\nrel lunco:cameraAim:anchor = <{at}/Swing/Eye>\ndouble3 lunco:cameraAim:offset = (0, 0, 1)\nuniform token lunco:cameraAim:offsetAxes = "anchor"\nuniform token lunco:cameraAim:up = "anchor"\n'
        f"float focalLength = {num(focal)}\nfloat verticalAperture = 36\nfloat horizontalAperture = 20.25\nfloat2 clippingRange = ({near}, {far*10})\n", ["LunCoCameraAPI"])
    return orbiting(name, prim("Xform", "Map", xform((0, -EARTH, 0)) + body.replace("{map}", at)), doc, [("Pilot", "../scripts/travel.rhai")], more=model, **more)
WHITE, ORANGE = (1.0, 1.0, 1.0), (1.0, 0.36, 0.06)
def chase():
    """Starbase, Texas: 25.997 N, 97.156 W. The plane of the depot's orbit passes over it at liftoff."""
    m = "/Chase/Flow.outputs:"; pi = math.pi; r0, r1, r2 = 6378137.0, 6628137.0, EARTH; climb, way = 520.0, 0.235; n1 = math.sqrt(MU/r1**3); a = (r1+r2)/2; e = (r2-r1)/(r2+r1); leave = way + n1*8000
    def rise(angle):            # the climb of Chase.mo, as distance at an angle
        lo, hi = 0.0, 1.0
        for _ in range(50):
            u = (lo+hi)/2; lo, hi = (u, hi) if way*u*u*(1 + (n1*climb/way - 2)*(u - 1)) < angle else (lo, u)
        return r0 + 250000*(1 - (1-lo)**2.2)
    mine = {"head": m + "tanker_rad", "tail": m + "tail_rad"}
    b = trail("DepotOrbit", lambda q: r2, 0, 2*pi, 14000, WHITE, {"head": m + "depot_rad", "tail": m + "depot_tail_rad"}, faint=0.06).replace("float inputs:to_rad = 6.28319", "float inputs:to_rad = 100.0")
    b += trail("Climb", rise, 0, way, 20000, ORANGE, mine, 60) + trail("Waiting", lambda q: r1, way, way + 2*pi, 20000, ORANGE, mine).replace(f"float inputs:to_rad = {num(way + 2*pi)}", f"float inputs:to_rad = {num(leave)}")
    b += trail("Up", lambda q: a*(1-e*e)/(1 + e*math.cos(q - leave)), leave, leave + pi, 20000, ORANGE, mine, 200)
    b += dot("DepotDot", 95000, WHITE) + dot("TankerDot", 80000, ORANGE)
    epoch = 2461213.27          # 21 June 2026, noon in Texas: half a year of tankers before the Moon flight
    sidereal = (280.46061837 + 360.98564736629*(epoch - 2451545.0)) % 360; node, place = through(sidereal - 97.156, 25.997)
    return mapped("Chase", b, (0, 6.0e6, -2.67e7), (0, 0, 0), 31, "Map: a tanker leaves Texas, waits in a low orbit and climbs to the depot.", program("Flow", "Chase", dict(pace=1200)), exposure=13.6, fill=900.0, air=False, node=node, anomaly=place, epoch=epoch)
ARRIVE = 2461405.2        # 30 December 2026: the Moon is half lit
REACH = 395.0e6           # m: the far end of the ellipse. A little beyond the Moon, so that the way takes four days
def coast():
    """The Moon stands at the angle `met` of the ellipse; eye and aim are given for a Moon at -y and turned to it."""
    m = "/Coast/Flow.outputs:"; ra, dec, far = moon(ARRIVE); a = (EARTH+REACH)/2; e = (REACH-EARTH)/(REACH+EARTH); reach = lambda q: a*(1-e*e)/(1 + e*math.cos(q))
    met = math.acos((a*(1-e*e)/far - 1)/e); node, place = through(ra + 180, -dec); place = (place + 180 - math.degrees(met)) % 360
    turned = lambda x, y, z: (x*math.cos(met-math.pi) + y*math.sin(met-math.pi), y*math.cos(met-math.pi) - x*math.sin(met-math.pi), z)
    eye = turned(1.4e7, -far - 3.2e7, -1.6e7)
    wide = lambda q: 0.0011*math.dist(eye, (reach(q)*math.sin(q), reach(q)*math.cos(q), 0))         # as wide in the picture near and far
    b = trail("Way", reach, 0, math.acos((a*(1-e*e)/(far - 2.5e6) - 1)/e), wide, ORANGE, {"head": m + "ship_rad", "tail": m + "tail_rad"}, 1600, faint=0.05)
    b += dot("ShipDot", 420000, ORANGE)
    return mapped("Coast", b, eye, turned(3.0e6, -far + 4.4e7, 0), 30, "Map: the lunar Starship coasts to the Moon, which is where it stands on the day of arrival.", program("Flow", "Coast", dict(pace=62000, far_m=REACH, moon_m=far)), far=6e8, air=False, node=node, anomaly=place, epoch=ARRIVE)

LAYERS = {"sim/components/thruster_gas.usda": lambda: shown("ThrusterGas", "volume", "thruster_gas", 5.0, 13.0, (0, -6.5, 0), "Gas of one attitude thruster in vacuum. It leaves the origin along -Y. Connect Bounds.inputs:level to how far the valve is open.", ["level"], bound_m=5.0, length_m=13.0, nozzle_m=0.16, spread=5.0),
    **{f"sim/components/pipe_{n}.usda": lambda n=n, c=c: shown(f"Pipe{n.title()}", "surface", "flow_line", 0.24, 2.0, (0, 0, 0), "A straight piece of a propellant line, along which the flow is shown from -Y to +Y.", ["flow", "shift_m"], color=c) for n, c in (("lox", BLUE), ("ch4", AMBER))},
    "sim/components/pod_upper.usda": lambda: pod(True), "sim/components/pod_lower.usda": lambda: pod(False), "sim/components/depot.usda": depot,
    "sim/components/depot_cut.usda": lambda: cut("DepotCut", "Shell", "The depot cut open along its axis: the half with z < 0. Tanks, pipes and frames are drawn to be understood, not after a plan.", lambda k: probes_behind(k)),
    "sim/scenes/launch.usda": launch, "sim/scenes/climb.usda": climb, "sim/scenes/docking.usda": docking, "sim/scenes/lander_docking.usda": lambda: docking("lander", "LanderDocking"),
    "sim/scenes/transfer.usda": lambda: transfer(pace=55), "sim/scenes/campaign.usda": campaign, "sim/scenes/departure.usda": departure, "sim/scenes/chase.usda": chase, "sim/scenes/coast.usda": coast,
    "sim/scenes/filling.usda": lambda: transfer("lander", "Filling", pace=400, load_kg=1302000, from_start_kg=1305000, to_start_kg=74800)}
def verify(scene, root, script_file, changes=""):
    """A verification case: the scene, a script that judges it, and changes to it."""
    return layer(root, prim("Xform", root, changes + prim("Scope", "Verification", script("Observer", f"../../scripts/tests/{script_file}.rhai")), refs=f"@../{scene}.usda@"), f"{scene}.usda with a script that judges it.")
FAST = over("Control", "custom double parameters:contact_mps = 0.25\n")
LAYERS |= {f"sim/scenes/tests/verify_{n}.usda": (lambda a=a: verify(*a)) for n, a in dict(docking=("docking", "Docking", "verify_docking"), lander_docking=("lander_docking", "LanderDocking", "verify_lander_docking"),
    hard_contact=("docking", "Docking", "verify_hard_contact", FAST), transfer=("transfer", "Transfer", "verify_transfer"), filling=("filling", "Filling", "verify_filling"),
    campaign=("campaign", "Campaign", "verify_campaign"), departure=("departure", "Departure", "verify_departure", over("Flight", over("Orbit", "custom double parameters:pace = 4.0\n")))).items()}
# The climb to orbit of the Starship twin with the lunar ship's masses: 41.9 t less ship and payload, so much more propellant.
CLIMB = over("ShipFlight", "custom double parameters:dry_kg = 120000\ncustom double parameters:payload_kg = 5000\ncustom double parameters:propellant_start_kg = 364461\n")
LAYERS["sim/scenes/tests/verify_orbit.usda"] = lambda: layer("Orbit", prim("Xform", "Orbit", prim("Scope", "Verification", script("Observer", "../../scripts/tests/verify_orbit.rhai")), refs="@../climb.usda@"), "The lunar Starship's climb to orbit, with a script that judges it.")
def probes_behind(k):
    """Probes and sleeves at -x that lie behind the cut."""
    whole = Parts(); probes(whole)
    for name, (mesh, mat, smooth) in whole.d.items():
        keep = k(name, mat, smooth)
        for start, count, _ in mesh.g:
            if max(p[2] for p in mesh.p[start:start+count]) < 0.35 and min(p[2] for p in mesh.p[start:start+count]) < -0.4:
                keep.add(mesh.p[start:start+count], [[i-start for i in f] for f in mesh.f if start <= f[0] < start+count])
    k.d = {n: v for n, v in k.d.items() if v[0].p}

if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0]); ap.add_argument("--api", type=int); ap.add_argument("--print", dest="show"); ap.add_argument("--only", default=""); a = ap.parse_args()
    if a.show: print(LAYERS[next(k for k in LAYERS if a.show in k)]()); sys.exit()
    if not a.api: ap.error("--api PORT or --print NAME")
    sim = Sim(a.api)
    for path, make in LAYERS.items():
        if a.only and not any(k in path for k in a.only.split(",")): continue
        reply, _ = sim.save_layer(path, make()); print(path, json.dumps(reply)[:90])
