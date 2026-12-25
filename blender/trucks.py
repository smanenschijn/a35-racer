"""
The big and the slow traffic: a cab-over articulated lorry ("DAV XV") and a caravan.

Same conventions as the cars (carkit.py). The lorry follows the game's own measurements (config.gd: 16.5 x 2.55 m, wheels of
0.52 m); `Lettering` planes get the haulier's name in the game. The caravan has its origin at ground level under its axle.
"""

import math

import bpy
from mathutils import Vector

import carkit as ck

LENGTH, WIDTH = 16.5, 2.55


def materials():
    m = ck.standard_materials(paint=ck.srgb(0x1D4FD8))
    m['Interior'] = ck.material('Interior', (0.04, 0.04, 0.045), roughness=0.85)
    m['Steel'] = ck.material('Steel', (0.32, 0.33, 0.35), metallic=0.7, roughness=0.45)
    m['Alu'] = ck.material('Alu', (0.62, 0.63, 0.65), metallic=0.75, roughness=0.35)
    m['White'] = ck.material('White', (0.78, 0.78, 0.76), roughness=0.4, coat=0.4)
    m['Curtain'] = ck.material('Curtain', (0.72, 0.72, 0.7), roughness=0.7)
    m['Lettering'] = ck.material('Lettering', (0.9, 0.9, 0.9), roughness=0.6)
    m['Marker'] = ck.material('Marker', (0.9, 0.4, 0.03), roughness=0.2, emission=(1.0, 0.42, 0.05), strength=2.2)
    m['Skin'] = ck.material('Skin', (0.62, 0.36, 0.24), roughness=0.7)
    m['Shirt'] = ck.material('Shirt', (0.35, 0.05, 0.04), roughness=0.9)
    ck.set_transparent(m['Glass'], 0.72)
    return m


def truck_wheel(m, col, r=0.52, w=0.32):
    rim = r * 0.6
    tyre = ck.lathe([(rim, -w / 2 + 0.02), (r - 0.07, -w / 2), (r - 0.015, -w / 2 + 0.02), (r, -w / 2 + 0.05),
                     (r, -0.045), (r - 0.012, -0.04), (r - 0.012, -0.025), (r, -0.02), (r, 0.02), (r - 0.012, 0.025),
                     (r - 0.012, 0.04), (r, 0.045), (r, w / 2 - 0.05), (r - 0.015, w / 2 - 0.02), (r - 0.07, w / 2),
                     (rim, w / 2 - 0.02)], 26)
    parts = [ck.bm_object('w_tyre', tyre, [m['Tyre']], col=col, smooth=True)]
    ck.mark_sharp(parts[0], 45)
    dish = ck.lathe([(rim, w / 2 - 0.02), (rim - 0.02, w / 2 - 0.03), (rim * 0.86, w / 2 - 0.12), (rim * 0.5, w / 2 - 0.1),
                     (rim * 0.44, w / 2 - 0.02), (rim * 0.3, w / 2 + 0.015), (0.001, w / 2 + 0.02)], 26)
    parts.append(ck.bm_object('w_dish', dish, [m['Alu']], col=col, smooth=True))
    ck.mark_sharp(parts[1], 40)
    for k in range(10):
        a = 2 * math.pi * k / 10
        parts.append(ck.cylinder(f'w_nut{k}', 0.018, 0.04, (w / 2 - 0.09, math.cos(a) * rim * 0.68, math.sin(a) * rim * 0.68),
                                 m['Chrome'], col=col, segments=6))
    bpy.context.view_layer.update()
    ck.apply_transforms(parts)
    return ck.join(parts, 'truck_wheel')


def hub(root, col, proto, name, x, y, r, steer=0):
    h = bpy.data.objects.new(f'hub_{name}', None)
    h.location = (x, y, r)
    h['steer'] = steer
    col.objects.link(h)
    if x > 0:
        w = proto.copy()
        w.data = proto.data.copy()
        w.name = f'wheel_{name}'
        col.objects.link(w)
    else:
        w = ck.mirror_x(proto, f'wheel_{name}')
    w.location = (0, 0, 0)
    w.parent = h
    w['spin'] = 1
    h.parent = root
    return h


def truck():
    ck.reset_scene()
    m = materials()
    col = ck.collection('Truck')
    root = bpy.data.objects.new('Truck', None)
    col.objects.link(root)
    root['wheel_r'] = 0.52
    parts = []

    def add(o, **props):
        for k, v in {'zone': 'top', **props}.items():
            if k not in o.keys():
                o[k] = v
        parts.append(o)
        return o

    y0 = -LENGTH / 2                 # the bumper
    W2 = WIDTH / 2
    # ---- Cab: a side profile with a raked screen and a high roof, extruded and rounded off ----
    front = {'zone': 'front', 'deform': 1}
    prof = [(y0 + 0.05, 0.42), (y0 + 0.0, 0.6), (y0 + 0.0, 1.55), (y0 + 0.10, 1.95), (y0 + 0.30, 2.85), (y0 + 0.62, 3.42),
            (y0 + 0.95, 3.62), (y0 + 2.25, 3.68), (y0 + 2.25, 1.0), (y0 + 1.95, 0.95), (y0 + 1.86, 1.14), (y0 + 1.55, 1.24),
            (y0 + 1.2, 1.26), (y0 + 0.85, 1.24), (y0 + 0.56, 1.14), (y0 + 0.44, 0.9), (y0 + 0.42, 0.42)]
    cab = add(ck.extrude_yz('cab', prof, -W2 + 0.02, W2 - 0.02, m['Paint'], col=col), **front)
    ck.soften(ck.bevel(cab, 0.09, 4))

    def on_front(z):                 # y of the nose at height z
        pts = prof[1:7]
        for (ya, za), (yb, zb) in zip(pts, pts[1:]):
            if za <= z <= zb:
                return ya + (yb - ya) * (z - za) / max(1e-6, zb - za)
        return y0

    def slab(name, x0, x1, z0, z1, mat, out=0.012, **props):
        """A panel lying on the raked nose."""
        ya, yb = on_front(z0) - out, on_front(z1) - out
        return add(ck.mesh_object(name, [(x0, ya, z0), (x1, ya, z0), (x1, yb, z1), (x0, yb, z1)], [(0, 1, 2, 3)], [mat], col=col),
                   **{**front, **props})

    slab('screen_seal', -1.12, 1.12, 1.93, 2.87, m['Trim'], 0.008)
    slab('windscreen', -1.07, 1.07, 1.98, 2.83, m['Glass'], 0.014)
    add(ck.box('sun_visor', (2.2, 0.3, 0.05), (0, on_front(2.9) - 0.16, 2.93), m['Trim'], col=col, bevel_width=0.02,
               rotation=(math.radians(-14), 0, 0)), zone='front', detach=1)
    slab('grille', -0.86, 0.86, 1.0, 1.82, m['Trim'], 0.01)
    for k in range(6):
        z = 1.06 + k * 0.135
        add(ck.box(f'slat{k}', (1.66, 0.035, 0.045), (0, on_front(z) - 0.025, z), m['Alu'] if k in (0, 5) else m['Steel'], col=col,
                   bevel_width=0.008), **front)
    add(ck.box('badge', (0.42, 0.02, 0.1), (0, on_front(1.88) - 0.02, 1.88), m['Chrome'], col=col, bevel_width=0.01), **front)
    # Bumper with a cooling slot, lamps and a step
    add(ck.box('bumper', (WIDTH, 0.3, 0.42), (0, y0 + 0.1, 0.62), m['Paint'], col=col, bevel_width=0.06, segments=3), zone='front', deform=1,
        detach=1)
    add(ck.box('bumper_slot', (1.3, 0.04, 0.16), (0, y0 - 0.045, 0.6), m['Trim'], col=col, bevel_width=0.02), zone='front', detach=1)
    for sx, s in ((1, 'L'), (-1, 'R')):
        side = 'left' if sx > 0 else 'right'
        add(ck.box(f'lamp_house_{s}', (0.5, 0.06, 0.24), (sx * 0.98, y0 - 0.035, 0.68), m['Trim'], col=col, bevel_width=0.03),
            zone='front', detach=1)
        for k, x in enumerate((0.87, 1.05)):
            add(ck.cylinder(f'headlamp_{s}{k}', 0.082, 0.03, (sx * x, y0 - 0.07, 0.7), m['HeadLight'], col=col, axis='Y', segments=18),
                zone='front', detach=1)
        add(ck.box(f'indicator_{s}', (0.06, 0.03, 0.18), (sx * 1.18, y0 - 0.06, 0.69), m['Indicator'], col=col, bevel_width=0.01),
            zone='front', detach=1)
        # Side window, door seams, handle, steps, wheel arch lip
        x = sx * (W2 - 0.013)
        win = [(y0 + 0.36, 1.95), (y0 + 1.35, 1.95), (y0 + 1.35, 2.75), (y0 + 0.55, 2.75)]
        for name, grow, mat, off in (('window_seal', 0.04, 'Trim', 0.002), ('window', 0.0, 'Glass', 0.006)):
            cy, cz = y0 + 0.9, 2.35
            v = [(x + sx * off, y + math.copysign(grow, y - cy), z + math.copysign(grow, z - cz)) for y, z in win]
            add(ck.mesh_object(f'{name}_{s}', v, [(0, 1, 2, 3) if sx > 0 else (3, 2, 1, 0)], [m[mat]], col=col), zone=side)
        for k, y in enumerate((y0 + 0.3, y0 + 1.45)):
            add(ck.box(f'door_gap_{s}{k}', (0.006, 0.014, 1.9), (x, y, 2.05 if k else 1.75), m['Trim'], col=col), zone=side)
        add(ck.box(f'door_handle_{s}', (0.03, 0.2, 0.05), (x + sx * 0.015, y0 + 1.28, 1.75), m['Trim'], col=col, bevel_width=0.01), zone=side)
        for k in range(2):
            add(ck.box(f'step_{s}{k}', (0.16, 0.42, 0.06), (sx * (W2 - 0.07), y0 + 0.24, 0.5 + 0.33 * k), m['Trim'], col=col, bevel_width=0.015),
                zone=side)
        add(ck.arc_band(f'arch_{s}', (y0 + 1.2, 0.52), 0.66, 0.07, 0.15, math.pi - 0.15, sx * (W2 - 0.12), sx * (W2 + 0.02), m['Trim'],
                        col=col, steps=14), zone=side)
        # Mirrors on arms, and an air deflector behind the cab
        add(ck.box(f'mirror_arm_{s}', (0.26, 0.05, 0.05), (sx * (W2 + 0.1), y0 + 0.3, 2.78), m['Trim'], col=col, bevel_width=0.015),
            zone=side, detach=1)
        add(ck.box(f'mirror_{s}', (0.2, 0.14, 0.62), (sx * (W2 + 0.2), y0 + 0.27, 2.42), m['Paint'], col=col, bevel_width=0.045, segments=3),
            zone=side, detach=1)
        add(ck.box(f'mirror_glass_{s}', (0.15, 0.01, 0.5), (sx * (W2 + 0.2), y0 + 0.345, 2.42), m['Chrome'], col=col), zone=side, detach=1)
        add(ck.box(f'fender_plate_{s}', (0.05, 0.62, 2.35), (sx * (W2 - 0.05), y0 + 2.5, 2.35), m['Paint'], col=col, bevel_width=0.02),
            zone=side, deform=1)
        # Chassis: diesel tank on the left, air tanks and battery box on the right, side skirts on the trailer
        if sx > 0:
            tank = add(ck.cylinder('tank', 0.33, 1.1, (sx * 0.86, y0 + 2.85, 0.76), m['Alu'], col=col, axis='Y', segments=22, bevel_width=0.03),
                       zone=side)
            for k in (-0.35, 0.35):
                add(ck.cylinder(f'tank_strap{k}', 0.336, 0.05, (sx * 0.86, y0 + 2.85 + k, 0.76), m['Trim'], col=col, axis='Y', segments=22),
                    zone=side)
        else:
            add(ck.box('battery_box', (0.5, 0.95, 0.52), (sx * 0.9, y0 + 2.85, 0.74), m['Trim'], col=col, bevel_width=0.03), zone=side)
        rear = LENGTH / 2
        for k, (ya, yb) in enumerate(((y0 + 5.3, y0 + 8.3), (y0 + 8.36, y0 + 11.3))):
            add(ck.box(f'skirt_{s}{k}', (0.03, yb - ya, 0.62), (sx * (W2 - 0.03), (ya + yb) / 2, 0.78), m['White'], col=col, bevel_width=0.01),
                zone=side, deform=1)
        for k in range(5):
            add(ck.box(f'marker_{s}{k}', (0.02, 0.1, 0.045), (sx * (W2 + 0.006), y0 + 3.6 + k * 2.6, 1.17), m['Marker'], col=col), zone=side)
        # Curtain: a pleat every 60 cm, straps with buckles underneath
        for k in range(21):
            y = y0 + 3.05 + k * 0.645
            add(ck.box(f'strap_{s}{k}', (0.014, 0.035, 2.62), (sx * (W2 + 0.002), y, 2.62), m['White'], col=col), zone=side)
            add(ck.box(f'buckle_{s}{k}', (0.025, 0.05, 0.1), (sx * (W2 + 0.006), y, 1.33), m['Steel'], col=col), zone=side)
        L_t = LENGTH - 2.9
        ys = y0 + 2.75 + L_t / 2
        for lift, z0, z1, name in ((0.016, 1.75, 3.45, 'lettering'),):
            half = 0.36 * L_t
            v = [(sx * (W2 + lift), ys - half, z0), (sx * (W2 + lift), ys + half, z0), (sx * (W2 + lift), ys + half, z1), (sx * (W2 + lift), ys - half, z1)]
            o = ck.mesh_object(f'{name}_{s}', v, [(0, 1, 2, 3) if sx > 0 else (3, 2, 1, 0)], [m['Lettering']], col=col)
            uv = o.data.uv_layers.new(name='UVMap')
            for lp, d in zip(o.data.loops, uv.data):
                y, z = o.data.vertices[lp.vertex_index].co.yz
                u = (y - (ys - half)) / (2 * half)
                d.uv = (u if sx > 0 else 1 - u, (z - z0) / (z1 - z0))
            add(o, zone=side)
        # Tail lamps, mudflaps
        add(ck.box(f'tail_house_{s}', (0.52, 0.05, 0.16), (sx * 0.93, rear + 0.0, 1.0), m['Trim'], col=col, bevel_width=0.015), zone='rear', detach=1)
        add(ck.box(f'tail_lamp_{s}', (0.3, 0.03, 0.11), (sx * 1.01, rear + 0.025, 1.0), m['BrakeLight'], col=col, bevel_width=0.01), zone='rear', detach=1)
        add(ck.box(f'tail_indicator_{s}', (0.1, 0.03, 0.11), (sx * 0.78, rear + 0.025, 1.0), m['Indicator'], col=col, bevel_width=0.01),
            zone='rear', detach=1)
        add(ck.box(f'top_lamp_{s}', (0.14, 0.03, 0.05), (sx * 1.1, rear + 0.02, 4.0), m['BrakeLight'], col=col), zone='rear')
        add(ck.box(f'mudflap_{s}', (0.42, 0.02, 0.5), (sx * 1.02, rear - 0.32, 0.45), m['Trim'], col=col), zone='rear')
        for k in range(2):           # reflecting tape: red and white
            add(ck.box(f'tape_{s}{k}', (0.26, 0.01, 0.1), (sx * (0.3 + 0.36 * k), rear + 0.03, 0.62), m['Caliper'] if k else m['White'], col=col), zone='rear')
        # Exhaust stack / roof horns
        add(ck.cylinder(f'horn_{s}', 0.05, 0.6, (sx * 0.35, y0 + 0.95, 3.78), m['Chrome'], col=col, axis='Y', radius2=0.02, segments=14), zone='top', detach=1)
    for k, x in enumerate((-0.75, -0.25, 0.25, 0.75)):
        add(ck.box(f'roof_marker{k}', (0.14, 0.05, 0.05), (x, on_front(3.5) - 0.03, 3.52), m['Marker'], col=col, bevel_width=0.01), zone='front')
    # Roof spoiler up to the height of the trailer
    sp = add(ck.extrude_yz('roof_spoiler', [(y0 + 0.95, 3.6), (y0 + 1.5, 3.88), (y0 + 2.2, 4.0), (y0 + 2.2, 3.62)], -1.0, 1.0, m['Paint'], col=col),
             zone='top', deform=1)
    ck.soften(ck.bevel(sp, 0.05, 3))
    add(ck.box('cab_floor', (2.3, 1.5, 0.05), (0, y0 + 1.0, 1.5), m['Interior'], col=col), zone='top')
    # The driver, high behind the glass, thermos on the dash
    add(ck.ellipsoid('driver_torso', (0.27, 0.18, 0.36), (0.62, y0 + 0.98, 2.0), m['Shirt'], col=col, segments=12, rings=8))
    add(ck.ellipsoid('driver_head', (0.1, 0.12, 0.14), (0.62, y0 + 0.93, 2.47), m['Skin'], col=col, segments=12, rings=8))
    add(ck.ellipsoid('driver_cap', (0.115, 0.16, 0.08), (0.62, y0 + 0.9, 2.55), m['Paint'], col=col, segments=12, rings=8))
    # ---- Chassis and trailer ----
    rear = LENGTH / 2
    for sx in (1, -1):
        add(ck.box(f'rail{sx}', (0.1, LENGTH - 1.4, 0.28), (sx * 0.42, 0.4, 0.98), m['Trim'], col=col))
    add(ck.cylinder('fifth_wheel', 0.5, 0.1, (0, y0 + 4.2, 1.14), m['Steel'], col=col, axis='Z', segments=20))
    ty0 = y0 + 2.75
    body = add(ck.box('trailer', (WIDTH - 0.02, rear - ty0, 2.86), (0, (rear + ty0) / 2, 2.66), m['Curtain'], col=col, bevel_width=0.03), zone='rear', deform=1)
    for z, h in ((1.22, 0.14), (4.06, 0.12)):
        add(ck.box(f'trailer_frame{z}', (WIDTH + 0.02, rear - ty0 + 0.02, h), (0, (rear + ty0) / 2, z), m['Alu'], col=col, bevel_width=0.02), zone='rear', deform=1)
    for sx in (1, -1):
        for y in (ty0, rear):
            add(ck.box(f'post{sx}{y:.0f}', (0.12, 0.12, 2.86), (sx * (W2 - 0.05), y - math.copysign(0.05, y), 2.66), m['Alu'], col=col, bevel_width=0.015), zone='rear')
        for x in (0.25, 0.8):        # locking bars on the doors
            add(ck.cylinder(f'lockbar{sx}{x}', 0.018, 2.7, (sx * x, rear + 0.03, 2.62), m['Chrome'], col=col, axis='Z', segments=8), zone='rear')
            add(ck.box(f'lockhandle{sx}{x}', (0.2, 0.03, 0.04), (sx * x, rear + 0.05, 1.75), m['Steel'], col=col), zone='rear')
        for k in range(4):
            add(ck.box(f'hinge{sx}{k}', (0.1, 0.03, 0.05), (sx * (W2 - 0.1), rear + 0.02, 1.6 + k * 0.7), m['Steel'], col=col), zone='rear')
    add(ck.box('door_gap', (0.012, 0.01, 2.7), (0, rear + 0.006, 2.66), m['Trim'], col=col), zone='rear')
    add(ck.box('underrun', (2.3, 0.1, 0.14), (0, rear - 0.06, 0.62), m['Alu'], col=col, bevel_width=0.02), zone='rear', detach=1)
    add(ck.box('plate_frame', (0.56, 0.02, 0.14), (0, rear + 0.02, 0.98), m['Trim'], col=col), zone='rear')
    add(ck.plane('plate_rear', (0.52, 0.115), (0, rear + 0.034, 0.98), m['Plate'], col=col, rotation=(0, 0, math.pi)), zone='rear')
    for sx in (1, -1):
        for k in range(3):
            y = rear - 1.2 - 1.3 * k
            add(ck.arc_band(f'guard{sx}{k}', (y, 0.52), 0.58, 0.025, 0.35, math.pi - 0.35, sx * 0.9, sx * (W2 - 0.03), m['Trim'], col=col, steps=8))
        add(ck.box(f'landing{sx}', (0.12, 0.12, 0.75), (sx * 0.8, y0 + 6.2, 0.75), m['Steel'], col=col))
    proto = truck_wheel(m, col)
    hubs = []
    for sx, s in ((1, 'L'), (-1, 'R')):
        x = sx * (W2 - 0.2)
        for name, y in (('F', y0 + 1.2), ('M', y0 + 4.2), ('A', rear - 3.8), ('B', rear - 2.5), ('C', rear - 1.2)):
            hubs.append(hub(root, col, proto, name + s, x, y, 0.52, 1 if name == 'F' else 0))
    bpy.data.objects.remove(proto)
    for o in parts:
        o.parent = root
    return root


def caravan(length=5.2):
    ck.reset_scene()
    m = materials()
    m['Beige'] = ck.material('Beige', (0.42, 0.24, 0.10), roughness=0.5)
    m['Orange'] = ck.material('Orange', (0.75, 0.22, 0.03), roughness=0.5)
    m['Curtains'] = ck.material('Curtains', (0.7, 0.45, 0.3), roughness=0.9)
    col = ck.collection('Caravan')
    root = bpy.data.objects.new('Caravan', None)
    col.objects.link(root)
    parts = []

    def add(o, **props):
        for k, v in {'zone': 'rear', **props}.items():
            if k not in o.keys():
                o[k] = v
        parts.append(o)
        return o

    f, r, w = -length / 2 + 0.1, length / 2, 1.1
    prof = [(f + 0.12, 0.42), (f, 0.85), (f + 0.02, 1.25), (f + 0.42, 2.2), (f + 0.75, 2.46), (f + 1.2, 2.56), (r - 0.9, 2.58),
            (r - 0.4, 2.45), (r - 0.12, 2.1), (r, 1.2), (r - 0.03, 0.7), (r - 0.15, 0.42)]
    body = add(ck.extrude_yz('body', prof, -w, w, m['White'], col=col), deform=1)
    ck.soften(ck.bevel(body, 0.1, 5))
    for sx, s in ((1, 'L'), (-1, 'R')):
        x = sx * (w + 0.004)
        for name, z, h, mat in (('band', 0.98, 0.16, 'Beige'), ('band_thin', 1.13, 0.05, 'Orange')):
            add(ck.box(f'{name}_{s}', (0.012, length - 0.36, h), (x, 0.05, z), m[mat], col=col), deform=1)
        for k, (y, ln) in enumerate(((-1.3, 1.1), (0.35, 0.8), (1.5, 0.9))):
            if sx < 0 and k == 1:
                continue
            add(ck.box(f'win_rubber_{s}{k}', (0.02, ln + 0.08, 0.66), (x, y, 1.72), m['Trim'], col=col, bevel_width=0.008))
            add(ck.box(f'curtain_{s}{k}', (0.022, ln * 0.94, 0.52), (x, y, 1.72), m['Curtains'], col=col))
            add(ck.box(f'window_{s}{k}', (0.03, ln, 0.58), (x + sx * 0.004, y, 1.72), m['Glass'], col=col, bevel_width=0.01))
        if sx < 0:                     # the door is on the kerb side
            add(ck.box('door_gap', (0.012, 0.66, 1.78), (x, 0.35, 1.4), m['Trim'], col=col))
            add(ck.box('door', (0.02, 0.62, 1.74), (x, 0.35, 1.4), m['White'], col=col, bevel_width=0.01), detach=1)
            add(ck.box('door_window', (0.028, 0.4, 0.4), (x, 0.35, 1.85), m['Glass'], col=col), detach=1)
            add(ck.box('door_handle', (0.05, 0.1, 0.03), (x - 0.01, 0.12, 1.35), m['Trim'], col=col), detach=1)
            add(ck.box('doorstep', (0.3, 0.55, 0.04), (-w - 0.1, 0.35, 0.36), m['Steel'], col=col))
        add(ck.box(f'awning_rail_{s}', (0.02, length - 1.7, 0.03), (x, 0.1, 2.42), m['Alu'], col=col))
        add(ck.arc_band(f'arch_{s}', (0.15, 0.32), 0.38, 0.05, 0, math.pi, sx * (w - 0.1), sx * (w + 0.03), m['Trim'], col=col, steps=12))
        tyre = ck.lathe([(0.17, -0.09), (0.28, -0.1), (0.31, -0.07), (0.32, 0), (0.31, 0.07), (0.28, 0.1), (0.17, 0.09)], 20)
        add(ck.bm_object(f'tyre_{s}', tyre, [m['Tyre']], col=col, smooth=True, location=(sx * (w - 0.07), 0.15, 0.32)))
        add(ck.cylinder(f'hubcap_{s}', 0.17, 0.17, (sx * (w - 0.07), 0.15, 0.32), m['Alu'], col=col, segments=18, bevel_width=0.02))
        for name, z, mat in (('brake', 0.98, 'BrakeLight'), ('indicator', 0.82, 'Indicator')):
            add(ck.box(f'{name}_{s}', (0.24, 0.05, 0.12), (sx * 0.88, r - 0.005, z), m[mat], col=col, bevel_width=0.015), detach=1)
        add(ck.box(f'marker_{s}', (0.05, 0.1, 0.05), (sx * (w + 0.02), f + 0.5, 2.0), m['Marker'], col=col, bevel_width=0.01))
    for y, z, tilt, nm in ((f + 0.2, 1.72, 0.40, 'front'), (r - 0.055, 1.72, -0.13, 'rear')):
        o = add(ck.box(f'win_{nm}_rubber', (1.72, 0.03, 0.72), (0, y, z), m['Trim'], col=col, bevel_width=0.01, rotation=(-tilt, 0, 0)))
        add(ck.box(f'win_{nm}', (1.62, 0.05, 0.62), (0, y, z), m['Glass'], col=col, bevel_width=0.015, rotation=(-tilt, 0, 0)))
    for k, y in enumerate((-0.9, 0.9)):
        add(ck.box(f'hatch{k}', (0.6, 0.6, 0.09), (0, y, 2.6), m['White'], col=col, bevel_width=0.03, segments=3), zone='top', detach=1)
    add(ck.box('gas_box', (1.3, 0.35, 0.5), (0, f - 0.08, 0.72), m['White'], col=col, bevel_width=0.06, segments=3), deform=1)
    for sx in (1, -1):               # A-frame to the tow ball
        a, b = Vector((sx * 0.5, f, 0.44)), Vector((0, f - 1.0, 0.44))
        bar = ck.box(f'aframe{sx}', (0.07, (a - b).length, 0.09), (a + b) / 2, m['Steel'], col=col)
        bar.rotation_euler = (0, 0, math.atan2(-(b - a).x, (b - a).y))
        add(bar)
    add(ck.cylinder('jockey', 0.1, 0.06, (0.16, f - 0.55, 0.12), m['Tyre'], col=col, segments=14))
    add(ck.cylinder('jockey_post', 0.025, 0.7, (0.12, f - 0.55, 0.5), m['Steel'], col=col, axis='Z', segments=8))
    add(ck.box('plate_frame', (0.56, 0.02, 0.14), (0, r + 0.0, 0.88), m['Trim'], col=col))
    add(ck.plane('plate_rear', (0.52, 0.115), (0, r + 0.014, 0.88), m['Plate'], col=col, rotation=(0, 0, math.pi)))
    nl = ck.cylinder('nl_sticker', 0.08, 0.01, (0.75, r - 0.01, 1.2), m['Lettering'], col=col, axis='Y', segments=20)
    nl.data.materials[0] = m['White']
    add(nl)
    # Bikes on the back: this is the Netherlands
    for k, c in enumerate(('Caliper', 'Orange')):
        y = r + 0.14 + 0.12 * k
        for sx in (1, -1):
            add(ck.torus_y(f'bike{k}_wheel{sx}', 0.3, 0.018, (sx * 0.46, y, 1.62 + 0.05 * k), m['Trim'], col=col), detach=1)
        for (xa, za), (xb, zb) in (((-0.46, 1.62), (-0.12, 1.98)), ((-0.12, 1.98), (0.32, 1.98)), ((-0.46, 1.62), (-0.02, 1.6)), ((-0.02, 1.6), (0.32, 1.98)),
                                   ((-0.02, 1.6), (-0.15, 2.1)), ((0.46, 1.62), (0.3, 2.14))):
            p, q = Vector((xa, y, za + 0.05 * k)), Vector((xb, y, zb + 0.05 * k))
            tube = ck.cylinder(f'bike{k}_tube{xa}{za}{xb}', 0.018, (q - p).length, (p + q) / 2, m[c], col=col, axis='Z', segments=6)
            tube.rotation_euler = (q - p).to_track_quat('Z', 'Y').to_euler()
            add(tube, detach=1)
        add(ck.box(f'bike{k}_saddle', (0.24, 0.09, 0.05), (-0.17, y, 2.13 + 0.05 * k), m['Trim'], col=col, bevel_width=0.02), detach=1)
        add(ck.box(f'bike{k}_bars', (0.05, 0.42, 0.03), (0.28, y, 2.16 + 0.05 * k), m['Chrome'], col=col, bevel_width=0.01), detach=1)
    for z in (1.3, 1.95):
        add(ck.box(f'bike_rack{z}', (0.8, 0.34, 0.04), (0, r + 0.14, z), m['Alu'], col=col))
    for o in parts:
        o.parent = root
    return root


BUILDERS = {'truck': truck, 'caravan': caravan}
