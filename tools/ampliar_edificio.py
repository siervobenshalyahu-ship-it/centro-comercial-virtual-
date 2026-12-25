#!/usr/bin/env python3
"""Agrega pisos al modelo del centro comercial (Buliding.obj, Cinema4D).
Uso: python3 ampliar_edificio.py <Buliding.obj> <carpeta_texturas> <salida_dir> [pisos_extra=3]
Repite el piso intermedio (Flor_1 + sus escaleras + losa Plane_2 + paneles Cube + ventanas)
y sube todo lo que va encima (ultimo piso, techo de cristal, lamparas)."""
import sys, os, collections
from PIL import Image
P = 51.0           # altura de un piso en unidades del modelo
CORTE = 104.7      # lo de arriba de esta altura sube; la banda [54.7, 104.7) se repite
BANDA0 = 54.7

def main(obj, tex, out, K=3):
    V=[]; T=[]; F=[]; cur=None; mats={}
    for l in open(obj, errors="replace"):
        if l.startswith("v "): V.append(tuple(map(float, l.split()[1:4])))
        elif l.startswith("vt "): T.append(tuple(map(float, l.split()[1:3])))
        elif l.startswith("g "): cur = l[2:].strip()
        elif l.startswith("usemtl"): mats[cur] = l.split()[1]
        elif l.startswith("f "):
            F.append((cur, [tuple(int(a)-1 if a else -1 for a in (t.split("/")+["",""])[:2]) for t in l.split()[1:]]))
    fam = lambda g: g.split(" ")[0]
    cy = lambda f: sum(V[i][1] for i, _ in f)/len(f)
    inst = []   # (grupo, caras, dy)
    by = collections.defaultdict(list)
    for g, f in F: by[g].append(f)
    for g, fs in by.items():
        k = fam(g)
        if k in ("Flor_2", "Plane_11", "Plane", "Capsule") or k.startswith("Polygon"):
            inst.append((g, fs, K*P))
        elif k == "Flor_1" or k == "Plane_2":
            inst.append((g, fs, 0))
            for i in range(1, K+1): inst.append((g, fs, i*P))
        elif g in ("Cube", "Front Windos"):
            low = [f for f in fs if cy(f) < BANDA0]
            mid = [f for f in fs if BANDA0 <= cy(f) < CORTE]
            hi  = [f for f in fs if cy(f) >= CORTE]
            inst.append((g, low+mid, 0))
            for i in range(1, K+1): inst.append((g, mid, i*P))
            inst.append((g, hi, K*P))
        elif g == "Front":      # fachada: se estira (caras grandes de vidrio)
            inst.append((g, fs, "estirar"))
        else:
            inst.append((g, fs, 0))
    os.makedirs(out, exist_ok=True)
    with open(os.path.join(out, "edificio.obj"), "w") as o:
        o.write("# Centro comercial ampliado (+%d pisos)\nmtllib edificio.mtl\n" % K)
        for n in T: o.write("vt %f %f\n" % n)
        base = 1; caras = 0
        for gi, (g, fs, dy) in enumerate(inst):
            if not fs: continue
            used = sorted({i for f in fs for i, _ in f}); idx = {}
            o.write("g %s_%d\n" % (g.replace(" ", "_"), gi))
            m = mats.get(g) or ("Mat_Adoquin" if fam(g) == "Plane_1" else "Mat_8")
            o.write("usemtl %s\n" % m)
            for j, i in enumerate(used):
                x, y, z = V[i]
                y = (y + K*P if y >= CORTE else y) if dy == "estirar" else y + dy
                o.write("v %f %f %f\n" % (x, y, z)); idx[i] = base + j
            base += len(used)
            for f in fs:
                o.write("f " + " ".join("%d/%d" % (idx[i], t+1) if t >= 0 else str(idx[i]) for i, t in f) + "\n"); caras += 1
    nombres = {"Body.png": "Cuerpo.png", "ELECTRTIC Stiar.jpg": "Escalera.jpg", "Flor.jpg": "Piso.jpg", "Front.jpg": "Fachada.jpg",
               "Cobblestone small stones concrete floor texture 4770x3178.jpg": "Adoquin.jpg"}
    for a, b in nombres.items():
        im = Image.open(os.path.join(tex, a)); im.thumbnail((1024, 1024))
        im.convert("RGB" if b.endswith(".jpg") else "RGBA").save(os.path.join(out, b), quality=85)
    mtl = {"Mat_1": "Kd 0.55 0.75 0.9\nd 0.35", "Mat_2": "map_Kd Cuerpo.png", "Mat_3": "map_Kd Cuerpo.png", "Mat_4": "map_Kd Cuerpo.png",
           "Mat_5": "map_Kd Fachada.jpg", "Mat_6": "map_Kd Piso.jpg", "Mat_7": "map_Kd Escalera.jpg", "Mat_8": "map_Kd Cuerpo.png",
           "Mat_Adoquin": "map_Kd Adoquin.jpg"}
    with open(os.path.join(out, "edificio.mtl"), "w") as m:
        for k, v in mtl.items(): m.write("newmtl %s\n%s\n\n" % (k, v))
    print("caras:", caras, "pisos totales:", 3+K)

if __name__ == "__main__":
    a = sys.argv; main(a[1], a[2], a[3], int(a[4]) if len(a) > 4 else 3)
