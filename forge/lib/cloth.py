"""Making what a man wears from the man himself, so it moves as he does.

A shell is a copy of part of his skin pushed outward: it keeps his skin's weights exactly. A loft
is a surface drawn through rings (a skirt, a hanging panel, a belt), weighted from the skin nearest
it. A lathe is a rigid turned form on one bone (a helm). Everything is in Blender's axes with the
man at rest: x his left, y behind him, z up."""
import math

import bmesh
import bpy
import numpy as np
from mathutils import Vector, kdtree

REGION_SLOTS = 16.0
BODY_Y = 0.04          # the trunk's middle, front to back
ARM = Vector((0.0, 0.065, 1.455))   # a point on the line both arms lie along at rest
LEG_X = 0.091


# ------------------------------------------------------------------ reading the body

def face_regions(body, game):
    """Each face's region name, from the body's region UV."""
    layer = body.data.uv_layers["region"]
    order = game.regions["order"]
    return [order[int(layer.data[p.loop_start].uv.x * REGION_SLOTS)] for p in body.data.polygons]


def vertex_regions(body, game):
    out = [""] * len(body.data.vertices)
    for poly, region in zip(body.data.polygons, face_regions(body, game)):
        for i in poly.vertices:
            out[i] = region
    return out


def points_of(body, game, regions):
    """The rest positions of the body's vertices in these regions, as an (n, 3) array."""
    mine = vertex_regions(body, game)
    return np.array([v.co for v in body.data.vertices if mine[v.index] in regions])


def weight_table(body):
    """(group names, (vertices, groups) weights) for the body."""
    names = [g.name for g in body.vertex_groups]
    table = np.zeros((len(body.data.vertices), len(names)))
    for v in body.data.vertices:
        for g in v.groups:
            table[v.index, g.group] = g.weight
    return names, table


# ------------------------------------------------------------------ making surfaces

def shell(body, game, name, keep, offset, smooth=0):
    """A copy of the faces keep(region, centre) says yes to, pushed out along their normals.
    offset: metres, or a function of a vertex's rest position."""
    obj = body.copy()
    obj.data = body.data.copy()
    obj.name = obj.data.name = name
    bpy.context.scene.collection.objects.link(obj)
    for m in list(obj.modifiers):
        obj.modifiers.remove(m)
    obj.parent = None
    regions = face_regions(body, game)
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.faces.ensure_lookup_table()
    doomed = [f for f in bm.faces if not keep(regions[f.index], f.calc_center_median())]
    bmesh.ops.delete(bm, geom=doomed, context="FACES")
    loose = [v for v in bm.verts if not v.link_faces]
    bmesh.ops.delete(bm, geom=loose, context="VERTS")
    for _ in range(smooth):
        bmesh.ops.smooth_vert(bm, verts=bm.verts, factor=0.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    bm.normal_update()
    for v in bm.verts:
        v.co += v.normal * (offset(v.co) if callable(offset) else offset)
    bm.to_mesh(obj.data)
    bm.free()
    while obj.data.uv_layers:
        obj.data.uv_layers.remove(obj.data.uv_layers[0])
    obj.data.materials.clear()
    return obj


def loft(name, rings, closed, straight=False):
    """A surface through rings of points (each the same count), from the first ring to the last.
    Its UVs are in metres: u along the ring, v down the rings. straight: u steps evenly round every
    ring, so a stripe runs straight down the cloth however the rings widen."""
    count = len(rings[0])
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("uv")
    verts = [[bm.verts.new(p) for p in ring] for ring in rings]
    along = []
    for ring in rings:
        run = [0.0]
        for i in range(1, count + (1 if closed else 0)):
            run.append(run[-1] + (Vector(ring[i % count]) - Vector(ring[i - 1])).length)
        along.append(run)
    if straight:
        even = sum(run[-1] for run in along) / len(along) / (len(along[0]) - 1)
        along = [[i * even for i in range(len(run))] for run in along]
    down = [0.0]
    for j in range(1, len(rings)):
        down.append(down[-1] + (Vector(rings[j][0]) - Vector(rings[j - 1][0])).length)
    for j in range(len(rings) - 1):
        for i in range(count if closed else count - 1):
            k = (i + 1) % count
            # wound so that rings turning from his left toward his back, going down, face outward
            face = bm.faces.new((verts[j][i], verts[j + 1][i], verts[j + 1][k], verts[j][k]))
            corners = [(along[j][i], down[j]), (along[j + 1][i], down[j + 1]), (along[j + 1][i + 1], down[j + 1]), (along[j][i + 1], down[j])]
            for loop, corner in zip(face.loops, corners):
                loop[uv].uv = corner
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def lathe(name, profile, centre, segments=32, deep=1.0):
    """A turned form: profile is (radius, height) points from the rim to the top; deep stretches it
    front to back (a head is longer than it is wide)."""
    rings = []
    for radius, z in reversed(profile):   # top first: a loft faces outward going down
        rings.append([Vector((centre.x + radius * math.cos(a), centre.y + radius * deep * math.sin(a), z))
                      for a in (2 * math.pi * i / segments for i in range(segments))])
    return loft(name, rings, closed=True)


def envelope(points, z, centre, count=48, band=0.03):
    """How far the body reaches from an upright axis at a height, in each of count directions round
    it (direction 0 is his left, turning toward his back): the outline cloth hangs outside."""
    near = points[np.abs(points[:, 2] - z) < band]
    dx = near[:, 0] - centre[0]
    dy = near[:, 1] - centre[1]
    which = np.floor((np.arctan2(dy, dx) % (2 * math.pi)) / (2 * math.pi) * count).astype(int) % count
    reach = np.zeros(count)
    np.maximum.at(reach, which, np.sqrt(dx * dx + dy * dy))
    filled = reach.copy()
    for i in np.where(reach == 0)[0]:   # a direction nothing lies in (between the legs): borrow from its neighbours
        for step in range(1, count):
            a, b = reach[(i - step) % count], reach[(i + step) % count]
            if a > 0 or b > 0:
                filled[i] = max(a, b)
                break
    return _taut(filled)


def _taut(reach):
    """Cloth does not dip into hollows (between the legs, the small of the back): the outline pulled
    taut round its outermost points, as radii in the same directions."""
    count = len(reach)
    angles = 2 * math.pi * (np.arange(count) + 0.5) / count
    pts = sorted(zip((reach * np.cos(angles)).tolist(), (reach * np.sin(angles)).tolist()))

    def half(points):
        out = []
        for p in points:
            while len(out) >= 2 and (out[-1][0] - out[-2][0]) * (p[1] - out[-2][1]) - (out[-1][1] - out[-2][1]) * (p[0] - out[-2][0]) <= 0:
                out.pop()
            out.append(p)
        return out

    hull = half(pts)[:-1] + half(reversed(pts))[:-1]
    taut = np.zeros(count)
    for i, a in enumerate(angles):
        dx, dy = math.cos(a), math.sin(a)
        for (x1, y1), (x2, y2) in zip(hull, hull[1:] + hull[:1]):
            ex, ey = x2 - x1, y2 - y1
            det = dx * ey - dy * ex
            if abs(det) < 1e-12:
                continue
            t = (x1 * ey - y1 * ex) / det
            along = (x1 * dy - y1 * dx) / det
            if t > 0 and -1e-9 <= along <= 1 + 1e-9:
                taut[i] = max(taut[i], t)
    return np.maximum(taut, reach)


def ring_at(points, z, centre, extra, count=48, span=None):
    """A ring of points round the body at a height, extra metres outside it (a number, or a function
    of the direction in radians: folds). span: (from, to) direction indexes for an open panel
    instead of a whole ring."""
    reach = envelope(points, z, centre, count)
    indexes = range(count) if span is None else range(span[0], span[1] + 1)
    out = []
    for i in indexes:
        a = 2 * math.pi * ((i % count) + 0.5) / count
        r = reach[i % count] + (extra(a) if callable(extra) else extra)
        out.append(Vector((centre[0] + r * math.cos(a), centre[1] + r * math.sin(a), z)))
    return out


def limb_ring(points, origin, at, extra, count=24):
    """A ring round a limb that lies along x at rest (an arm): at x = at, extra metres outside the
    limb's outline there. origin: a point on the limb's line. This is how a sleeve gets a shape of
    its own, not the arm's."""
    turned = points[:, [1, 2, 0]]   # the arm's length as the envelope's height
    reach = envelope(turned, at, (origin.y, origin.z), count, band=0.025)
    out = []
    for i in range(count):
        a = 2 * math.pi * (i + 0.5) / count
        r = reach[i] + extra
        out.append(Vector((at, origin.y + r * math.cos(a), origin.z + r * math.sin(a))))
    return out


def block(name, centre, size, turn=None, bevel=0.2):
    """A small solid thing with eased edges (a buckle, a pouch, a scabbard). size: its width,
    depth and height; turn: a rotation matrix; bevel: of its smallest side."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0, calc_uvs=True)
    bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
    bmesh.ops.bevel(bm, geom=list(bm.edges), offset=min(size) * bevel, segments=2, affect="EDGES")
    if turn is not None:
        bmesh.ops.rotate(bm, cent=Vector((0, 0, 0)), matrix=turn, verts=bm.verts)
    bmesh.ops.translate(bm, vec=Vector(centre), verts=bm.verts)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    if not mesh.uv_layers:
        mesh.uv_layers.new(name="uv")
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    return obj


# ------------------------------------------------------------------ weights, UVs, materials

SPLIT_FADE = 0.1    # metres above a slit over which the legs' hand-over narrows to nothing
SLIT_HALF = 0.0015  # how far each edge of a slit stands from the middle


def slit_rings(rings, below, count=48):
    """Slits a skirt's rings (ring_at's: count directions, none of them on the middle) down the
    middle, front and back, below a height: the two points either side of the middle are brought
    to it, so the column of faces between them closes to nothing there (slit removes it) and each
    half's edge hangs at the middle."""
    for ring in rings:
        if ring[0].z >= below:
            continue
        for a, b in ((count // 4 - 1, count // 4), (3 * count // 4 - 1, 3 * count // 4)):
            y = (ring[a].y + ring[b].y) / 2.0
            for i in (a, b):
                ring[i].x = SLIT_HALF if ring[i].x > 0.0 else -SLIT_HALF
                ring[i].y = y


def slit(obj):
    """Takes out of a surface lofted through slit_rings the faces closed to nothing down the middle:
    what is left is open there, an edge either side."""
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    gone = [f for f in bm.faces if all(abs(v.co.x) <= SLIT_HALF * 1.01 for v in f.verts)]
    bmesh.ops.delete(bm, geom=gone, context="FACES")
    bm.to_mesh(obj.data)
    bm.free()


def weights_from_body(obj, body, hang=0.0, hang_below=0.0, hang_bone="pelvis", mid_blend=0.0, side="all", split_below=0.0):
    """Skins a made surface by the body's skin nearest each of its points (the six nearest, the
    nearer the more). Below hang_below a share 'hang' of each point's weight goes to hang_bone, so
    cloth hangs from the hips more than it clings to a leg. mid_blend: metres either side of the
    middle over which the left leg's pull hands over to the right's. split_below: the surface is
    slit down its middle below this height (slit): there each half follows its own leg alone, and
    the hand-over narrows to nothing over SPLIT_FADE above it, so nothing shears where the slit ends."""
    names, table = weight_table(body)
    co = [v.co.copy() for v in body.data.vertices]
    trees = {}
    for which, test in (("all", lambda p: True), ("left", lambda p: p.x > 0.0), ("right", lambda p: p.x < 0.0)):
        picked = [i for i, p in enumerate(co) if test(p)]
        tree = kdtree.KDTree(len(picked))
        for i in picked:
            tree.insert(co[i], i)
        tree.balance()
        trees[which] = tree

    def nearest(tree, p):
        total = np.zeros(len(names))
        share = 0.0
        for _, index, dist in tree.find_n(p, 6):
            w = 1.0 / (dist + 0.004)
            total += table[index] * w
            share += w
        return total / share

    obj.vertex_groups.clear()
    groups = {}
    hang_index = names.index(hang_bone)
    for v in obj.data.vertices:
        mid = mid_blend * min(1.0, max(0.0, (v.co.z - split_below) / SPLIT_FADE)) if split_below > 0.0 else mid_blend
        if split_below > 0.0 and v.co.z < hang_below and abs(v.co.x) >= mid:
            w = nearest(trees["left" if v.co.x > 0.0 else "right"], v.co)
        elif mid > 0.0 and v.co.z < hang_below and abs(v.co.x) < mid:
            t = (v.co.x / mid + 1.0) / 2.0
            t = t * t * (3 - 2 * t)
            w = nearest(trees["right"], v.co) * (1 - t) + nearest(trees["left"], v.co) * t
        else:
            w = nearest(trees[side], v.co)   # side "left" or "right": a trouser leg follows its own leg only
        if hang > 0.0 and v.co.z < hang_below:
            w = w * (1 - hang)
            w[hang_index] += hang
        w = np.where(w < 0.02, 0.0, w)
        w /= w.sum()
        for g in np.nonzero(w)[0]:
            if names[g] not in groups:
                groups[names[g]] = obj.vertex_groups.new(name=names[g])
            groups[names[g]].add([v.index], float(w[g]), "REPLACE")


def rigid(obj, bone):
    """Skins a whole object to one bone."""
    obj.vertex_groups.clear()
    obj.vertex_groups.new(name=bone).add(range(len(obj.data.vertices)), 1.0, "REPLACE")


def _axis_for(centre):
    """The line a point's cloth wraps round: (a point on it, its direction, the limb's radius)."""
    if abs(centre.x) > 0.2 and centre.z > 1.2:
        return ARM, Vector((1, 0, 0)), 0.045
    if centre.z < 0.93:
        return Vector((math.copysign(LEG_X, centre.x), BODY_Y, 0.0)), Vector((0, 0, 1)), 0.07
    return Vector((0.0, BODY_Y, 0.0)), Vector((0, 0, 1)), 0.15


def wrap_uv(obj, metres):
    """UVs for tiling cloth on a shell: each face wrapped round its limb, in tiles 'metres' across."""
    layer = obj.data.uv_layers.new(name="uv", do_init=False)
    verts = obj.data.vertices
    for poly in obj.data.polygons:
        origin, along, radius = _axis_for(poly.center)
        side = Vector((0, 1, 0)) if abs(along.z) < 0.5 else Vector((1, 0, 0))
        e1 = (side - along * side.dot(along)).normalized()
        e2 = along.cross(e1)
        mid = poly.center - origin
        mid_angle = math.atan2(mid.dot(e2), mid.dot(e1))
        for loop in poly.loop_indices:
            p = verts[obj.data.loops[loop].vertex_index].co - origin
            angle = math.atan2(p.dot(e2), p.dot(e1))
            if angle - mid_angle > math.pi:
                angle -= 2 * math.pi
            elif mid_angle - angle > math.pi:
                angle += 2 * math.pi
            layer.data[loop].uv = (angle * radius / metres, p.dot(along) / metres)


def scale_uv(obj, metres):
    """A loft's UVs are in metres: put them in tiles 'metres' across."""
    for uv in obj.data.uv_layers[0].data:
        uv.uv = (uv.uv.x / metres, uv.uv.y / metres)


def panel_uv(obj, left, right, bottom, top):
    """UVs for a picture on a hanging panel: x from his right to his left, z from hem to shoulder."""
    layer = obj.data.uv_layers[0]
    for loop in obj.data.loops:
        p = obj.data.vertices[loop.vertex_index].co
        layer.data[loop.index].uv = ((p.x - right) / (left - right), (p.z - bottom) / (top - bottom))


def material(name, colour, normal=None, metallic=0.0, roughness=0.85):
    """A material from a colour image and the normal map of its relief. The name says how the game
    draws it (WornMesh): *_open is seen from both sides."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    tree = m.node_tree
    shader = tree.nodes["Principled BSDF"]
    image = tree.nodes.new("ShaderNodeTexImage")
    image.image = colour
    tree.links.new(image.outputs["Color"], shader.inputs["Base Color"])
    if normal is not None:
        relief = tree.nodes.new("ShaderNodeTexImage")
        relief.image = normal
        bump = tree.nodes.new("ShaderNodeNormalMap")
        tree.links.new(relief.outputs["Color"], bump.inputs["Color"])
        tree.links.new(bump.outputs["Normal"], shader.inputs["Normal"])
    shader.inputs["Metallic"].default_value = metallic
    shader.inputs["Roughness"].default_value = roughness
    return m


def dress(obj, mat):
    obj.data.materials.clear()
    obj.data.materials.append(mat)
    for poly in obj.data.polygons:
        poly.use_smooth = True


def shoe(obj, below):
    """Closes a shell's feet into shoes: everything under a height, on each side, becomes the
    smallest rounded form that holds it (toes do not show through leather)."""
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    for sign in (1.0, -1.0):
        foot = [v for v in bm.verts if v.co.z < below and v.co.x * sign > 0.0]
        result = bmesh.ops.convex_hull(bm, input=foot)
        gone = [g for g in result["geom_interior"] + result["geom_unused"] if isinstance(g, bmesh.types.BMVert) and g.is_valid]
        holes = [g for g in result["geom_holes"] if isinstance(g, bmesh.types.BMFace) and g.is_valid]
        bmesh.ops.delete(bm, geom=holes, context="FACES")
        gone = [v for v in gone if v.is_valid]
        bmesh.ops.delete(bm, geom=gone, context="VERTS")
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(obj.data)
    bm.free()


def joined(objects, name):
    """One object from several (their materials kept)."""
    bpy.ops.object.select_all(action="DESELECT")
    for o in objects:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.object.join()
    objects[0].name = objects[0].data.name = name
    return objects[0]


# ------------------------------------------------------------------ shadow and dirt

def _rays(count=14):
    """Directions spread over the upper half of a ball (z up)."""
    out = []
    for i in range(count):
        z = (i + 0.5) / count
        r = math.sqrt(1 - z * z)
        a = i * 2.39996
        out.append(Vector((r * math.cos(a), r * math.sin(a), z)))
    return out


def shade(obj, around, reach=0.14, depth=0.85, mud=None, grime=0.22):
    """Paints into the object's vertex colours what light never reaches and what the road leaves:
    it darkens each point by how much of the sky the rest of him hides (under the belt, in the
    armpit, between the legs), and browns it with mud by its height. around: every object that can
    shade it, itself among them. depth: how dark full shadow is. mud: (colour, top, bottom, most): none
    above top, most of it at bottom and below. grime: how much the cloth is blotched all over."""
    from mathutils.bvhtree import BVHTree
    verts = []
    faces = []
    for o in around:
        base = len(verts)
        verts += [v.co.copy() for v in o.data.vertices]
        faces += [[base + i for i in p.vertices] for p in o.data.polygons]
    tree = BVHTree.FromPolygons(verts, faces)
    rays = _rays()
    light = []
    for v in obj.data.vertices:
        best = 0.0
        for normal in (v.normal, -v.normal):   # a made surface may face either way: take its open side
            turn = Vector((0, 0, 1)).rotation_difference(normal).to_matrix()
            start = v.co + normal * 0.006
            clear = sum(1 for ray in rays if tree.ray_cast(start, turn @ ray, reach)[0] is None)
            best = max(best, clear / len(rays))
        light.append(1.0 - depth * (1.0 - best))
    layer = obj.data.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
    obj.data.color_attributes.active_color = layer
    for loop in obj.data.loops:
        v = obj.data.vertices[loop.vertex_index]
        blotch = 0.5 + 0.5 * math.sin(13.0 * v.co.x + 1.7 * math.sin(9.0 * v.co.z)) * math.sin(11.0 * v.co.y + 2.1 * math.sin(7.0 * v.co.x) + 5.0 * v.co.z)
        shade_here = light[loop.vertex_index] * (1.0 - grime * blotch)
        colour = Vector((shade_here, shade_here, shade_here))
        if mud is not None:
            mud_colour, top, bottom, most = mud
            ragged = 0.04 * math.sin(v.co.x * 41.0 + v.co.y * 23.0)   # the mud line is not ruled
            share = most * min(1.0, max(0.0, (top + ragged - v.co.z) / (top - bottom))) ** 1.3
            colour = colour.lerp(Vector(mud_colour) * shade_here, share)
        layer.data[loop.index].color = (colour.x, colour.y, colour.z, 1.0)


def cut(obj, doomed):
    """Cuts an opening in a made surface: every face whose centre doomed(centre) says yes to goes
    (a face opening in a hood, an armhole)."""
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    gone = [f for f in bm.faces if doomed(f.calc_center_median())]
    bmesh.ops.delete(bm, geom=gone, context="FACES")
    loose = [v for v in bm.verts if not v.link_faces]
    bmesh.ops.delete(bm, geom=loose, context="VERTS")
    bm.to_mesh(obj.data)
    bm.free()


def level_edge(obj, pick, centre, z, bins=24, least=None):
    """Trues up an open edge that runs round an upright axis (a neck): the points of it that
    pick(position) says yes to are set level at z and evened out round the axis. A shell's edge runs
    along the skin's own faces, ragged, until trued. least: how far out the edge must at least
    stand in each direction round the axis (an envelope), so the body does not show through it."""
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    edge = [v for v in bm.verts if v.is_boundary and pick(v.co)]
    if edge:
        turn = 2 * math.pi / bins
        angles = [math.atan2(v.co.y - centre[1], v.co.x - centre[0]) % (2 * math.pi) for v in edge]
        total = np.zeros(bins)
        number = np.zeros(bins)
        for v, a in zip(edge, angles):
            total[int(a / turn) % bins] += math.hypot(v.co.x - centre[0], v.co.y - centre[1])
            number[int(a / turn) % bins] += 1
        known = np.where(number > 0)[0]
        away = np.interp(np.arange(bins), known, total[known] / number[known], period=bins)
        for _ in range(2):
            away = (np.roll(away, 1) + 2.0 * away + np.roll(away, -1)) / 4.0
        if least is not None:
            away = np.maximum(away, np.interp((np.arange(bins) + 0.5) / bins * len(least) - 0.5, np.arange(len(least)), least, period=len(least)))
        for v, a in zip(edge, angles):
            at = a / turn - 0.5
            i = int(math.floor(at))
            r = away[i % bins] * (1 - (at - i)) + away[(i + 1) % bins] * (at - i)
            v.co = Vector((centre[0] + r * math.cos(a), centre[1] + r * math.sin(a), z))
    bm.to_mesh(obj.data)
    bm.free()


def follow(obj, bone, share):
    """Makes part of a surface move with one bone: share(position) is how much of each point's
    weight goes to it, 0 to 1 (a hood must turn with the head down to the jaw, whatever skin is
    nearest it)."""
    group = obj.vertex_groups.get(bone) or obj.vertex_groups.new(name=bone)
    for v in obj.data.vertices:
        s = min(1.0, max(0.0, share(v.co)))
        if s <= 0.0:
            continue
        mine = 0.0
        for g in v.groups:
            if g.group == group.index:
                mine = g.weight
            g.weight *= (1.0 - s)
        group.add([v.index], mine * (1.0 - s) + s, "REPLACE")


def thicken(obj, thickness):
    """Gives a surface the thickness of cloth, inward, so its edges are edges and not the rim of a
    sheet with nothing behind it. Where the surface is creased sharply an even thickness throws a
    point far off (a shell well off the skin, in the armpit): then the inner face is the outer one
    moved straight in, point for point."""
    tree = kdtree.KDTree(len(obj.data.vertices))
    for v in obj.data.vertices:
        tree.insert(v.co, v.index)
    tree.balance()
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.solidify(bm, geom=list(bm.faces), thickness=thickness)
    if max(tree.find(v.co)[2] for v in bm.verts) > 4.0 * thickness + 0.01:
        bm.free()
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        bm.normal_update()
        outer = list(bm.faces)
        edges = [e for e in bm.edges if e.is_boundary]
        inner = {v: bm.verts.new(v.co - v.normal * thickness, v) for v in list(bm.verts)}
        for f in outer:
            back = bm.faces.new([inner[v] for v in reversed(f.verts)], f)
            for mine, theirs in zip(back.loops, reversed(f.loops)):
                mine.copy_from(theirs)
        for e in edges:
            a, b = e.verts
            bm.faces.new((a, b, inner[b], inner[a]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(obj.data)
    bm.free()
    for poly in obj.data.polygons:
        poly.use_smooth = True


def flat_uv(obj):
    """A UV layer for a shell that is to carry a picture (panel_uv fills it in)."""
    if not obj.data.uv_layers:
        obj.data.uv_layers.new(name="uv")


def drape(obj, points, centre, ease, low=1.0, high=1.43, wide=0.2):
    """Makes a shell hang as cloth or plate does over the trunk and not cling to it: each point
    between low and high is moved out to the trunk's outline pulled taut at its height (and across
    heights, so the hollow under the chest fills too), plus ease. It fades out toward the arms
    (beyond 'wide' from the middle) and at low and high, so the shell still meets what it joins."""
    count = 48
    step = 0.02
    cache = {}

    def outline(k):
        if k not in cache:
            cache[k] = envelope(points, k * step, centre, count)
        return cache[k]

    def reach(z, a):
        k = z / step
        k0 = int(math.floor(k))
        t = k - k0
        at = (a % (2 * math.pi)) / (2 * math.pi) * count - 0.5
        i0 = int(math.floor(at))
        u = at - i0

        def row(kk):
            own = outline(kk)
            between = np.maximum((outline(kk - 3) + outline(kk + 3)) / 2.0, (outline(kk - 6) + outline(kk + 6)) / 2.0)   # the hollow between what stands out above and below
            full = np.maximum(own, between)
            return full[i0 % count] * (1 - u) + full[(i0 + 1) % count] * u

        return row(k0) * (1 - t) + row(k0 + 1) * t

    for v in obj.data.vertices:
        p = v.co
        if not (low < p.z < high):
            continue
        fade = min(1.0, (p.z - low) / 0.05, (high - p.z) / 0.04, max(0.0, (wide - abs(p.x)) / 0.05))
        if fade <= 0.0:
            continue
        dx, dy = p.x - centre[0], p.y - centre[1]
        r = math.hypot(dx, dy)
        want = reach(p.z, math.atan2(dy, dx)) + ease
        if want > r > 1e-6:
            grow = 1.0 + fade * (want / r - 1.0)
            v.co = Vector((centre[0] + dx * grow, centre[1] + dy * grow, p.z))


class Outline:
    """The shape clothes hang in round the trunk, as the reference pictures show it: broad at the shoulders,
    smooth over the chest with no chest in it, drawn in to the belted waist, out again at the hips. At each height
    it is the body's outline pulled taut; between the chest and the hips it is then pulled taut up
    and down as well (straight: how far, 1 being a plain barrel, which reads as fat; a little keeps the waist). Coats, their skirts and their
    belts all take their shape from the one outline, so they meet."""
    COUNT = 48
    STEP = 0.02

    def __init__(self, points, centre, low=0.94, high=1.44, straight=0.2):
        self.points = points
        self.centre = centre
        self._own = {}
        self.k_low = int(round(low / self.STEP))
        self.k_high = int(round(high / self.STEP))
        own = np.array([self.own(k) for k in range(self.k_low, self.k_high + 1)])
        hull = own.copy()
        for i in range(self.COUNT):   # each direction's radii up the trunk, pulled taut
            column = own[:, i]
            keep = []
            for k in range(len(column)):
                while len(keep) >= 2 and (column[keep[-1]] - column[keep[-2]]) * (k - keep[-2]) <= (column[k] - column[keep[-2]]) * (keep[-1] - keep[-2]):
                    keep.pop()
                keep.append(k)
            hull[:, i] = np.interp(np.arange(len(column)), keep, column[keep])
        # the hollow just under the chest is always bridged, whatever the waist does
        local = own.copy()
        for k in range(len(own)):
            for reach in (3, 5):
                if k - reach >= 0 and k + reach < len(own):
                    local[k] = np.maximum(local[k], (own[k - reach] + own[k + reach]) / 2.0)
        self._full = np.maximum(own + straight * (hull - own), local)

    def own(self, k):
        if k not in self._own:
            self._own[k] = envelope(self.points, k * self.STEP, self.centre, self.COUNT)
        return self._own[k]

    def _row(self, k):
        return self._full[k - self.k_low] if self.k_low <= k <= self.k_high else self.own(k)

    def reach(self, z, a):
        """How far the outline stands from the trunk's axis at a height, in a direction (radians)."""
        k = z / self.STEP
        k0 = int(math.floor(k))
        t = k - k0
        at = (a % (2 * math.pi)) / (2 * math.pi) * self.COUNT - 0.5
        i0 = int(math.floor(at))
        u = at - i0
        value = 0.0
        for kk, share in ((k0, 1 - t), (k0 + 1, t)):
            row = self._row(kk)
            value += share * (row[i0 % self.COUNT] * (1 - u) + row[(i0 + 1) % self.COUNT] * u)
        return value

    def ring(self, z, extra, count=48, span=None):
        """A ring round the outline at a height, extra metres outside it (a number or a function of
        the direction). span: (from, to) direction indexes of count, for an open panel."""
        out = []
        for i in (range(count) if span is None else range(span[0], span[1] + 1)):
            a = 2 * math.pi * ((i % count) + 0.5) / count
            r = self.reach(z, a) + (extra(a) if callable(extra) else extra)
            out.append(Vector((self.centre[0] + r * math.cos(a), self.centre[1] + r * math.sin(a), z)))
        return out


def hang(obj, outline, ease, low=0.98, high=1.43, wide=0.22):
    """Makes a shell hang in the outline and not cling to the body: each point between low and high
    is moved out to the outline plus ease. It fades out toward the arms (beyond wide from the
    middle) and at low and high, so the shell still meets what it joins."""
    cx, cy = outline.centre
    for v in obj.data.vertices:
        p = v.co
        if not (low < p.z < high):
            continue
        fade = min(1.0, (p.z - low) / 0.04, (high - p.z) / 0.04, max(0.0, (wide - abs(p.x)) / 0.04))
        if fade <= 0.0:
            continue
        dx, dy = p.x - cx, p.y - cy
        r = math.hypot(dx, dy)
        if r < 1e-6:
            continue
        # above the belt only the front and the back hang: at the sides, under the arms, it stays
        # close on the ribs, or it bulges out past an arm that hangs down
        facing = min(1.0, max(0.0, (abs(dy) / r - 0.3) / 0.35))
        above_belt = min(1.0, max(0.0, (p.z - 1.1) / 0.06))
        fade *= 1.0 - above_belt * (1.0 - facing)
        want = outline.reach(p.z, math.atan2(dy, dx)) + ease
        if want > r:
            grow = 1.0 + fade * (want / r - 1.0)
            v.co = Vector((cx + dx * grow, cy + dy * grow, p.z))
