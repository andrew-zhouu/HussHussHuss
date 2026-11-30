"""Schematic venue sets for film renders: what will be behind the performer, in root space.

    import huss_venue
    huss_venue.party()        # or huss_venue.overtime()

Root space is the show-off origin: x = the performer's right, y = up from the stage's top, z =
behind him (he faces -z, the dance floor). Nothing here is exported; it only exists to look at.
The numbers come from the game's source:

    ReplicatedStorage/Shared/WorldSpec.luau            Party, Club records
    ServerScriptService/Server/WorldBuilder.luau       party stage, gate, sky (MoonAngularSize 13)
    ServerScriptService/Server/ClubBuilder.luau        buildShell (ceiling, oculus, gold ring),
                                                       buildRig (trusses), buildStage

    party root    = world - Party.stage (0, 0.7, -104); the stage faces -z in both
    overtime root = club frame with the stage at the origin: x same, y - 1.3, z + 40

Both venues also get key_light(): the light the game puts on a performer in a clip.

A few party pieces were placed from a survey of the running game (the string of bulbs, the disco
ball, the palms); they are schematic. The moon is drawn 12 degrees across, as the game draws it
(the source asks for 13).
"""
import math

import bmesh
import bpy
from mathutils import Matrix, Vector

import huss_rig

COLLECTION = "HUSS_Venue"
MOON_DIAMETER = 12.0                   # degrees, as drawn in the game
MOON_DISTANCE = 1500.0
MOON = {"party": (-0.104, 0.991, 0.078), "overtime": (0.078, 0.991, 0.104)}


# ---- materials and primitives -------------------------------------------------------------------
def _material(name, color, emission=0.0):
    mat = bpy.data.materials.get("venue_" + name)
    if mat is None:
        mat = bpy.data.materials.new("venue_" + name)
        mat.use_nodes = True
    shader = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    shader.inputs["Base Color"].default_value = color
    shader.inputs["Roughness"].default_value = 0.8
    if emission > 0:
        shader.inputs["Emission Color"].default_value = color
        shader.inputs["Emission Strength"].default_value = emission
    mat.diffuse_color = color
    return mat


def _object(name, build, material, shadow=True):
    huss_rig.remove(name)
    mesh = bpy.data.meshes.new(name)
    obj = bpy.data.objects.new(name, mesh)
    huss_rig.collection(COLLECTION).objects.link(obj)
    bm = bmesh.new()
    build(bm)
    bm.to_mesh(mesh)
    bm.free()
    mesh.materials.append(material)
    obj.visible_shadow = shadow
    obj.hide_select = True
    return obj


def _box(bm, centre, size, turn=0.0):
    """A box in root space: centre (x, y, z), size (x, y, z), turned `turn` degrees about y."""
    made = bmesh.ops.create_cube(bm, size=1.0)
    spin = Matrix.Rotation(math.radians(turn), 3, "Y")
    for v in made["verts"]:
        local = Vector((v.co.x * size[0], v.co.z * size[1], v.co.y * size[2]))      # bmesh cube: z is up
        v.co = huss_rig.to_bl(Vector(centre) + spin @ local)


def _disc(bm, centre, radius, height, segments=64):
    made = bmesh.ops.create_cone(bm, cap_ends=True, segments=segments, radius1=radius, radius2=radius, depth=height)
    for v in made["verts"]:
        v.co = v.co + huss_rig.to_bl(centre)


def _ring(bm, centre, radius, thickness, segments=64):
    """A flat ring (torus of square section) round the vertical axis."""
    for i in range(segments):
        a0, a1 = 2 * math.pi * i / segments, 2 * math.pi * (i + 1) / segments
        mid = (a0 + a1) / 2
        chord = 2 * radius * math.sin((a1 - a0) / 2) + thickness * 0.3
        _box(bm, (centre[0] + radius * math.cos(mid), centre[1], centre[2] + radius * math.sin(mid)),
             (thickness, thickness, chord), turn=-math.degrees(mid))


def _strut(bm, a, b, width):
    a, b = Vector(a), Vector(b)
    d = b - a
    made = bmesh.ops.create_cube(bm, size=1.0)
    turn = Vector((0, 0, 1)).rotation_difference(d.normalized()).to_matrix()
    for v in made["verts"]:
        local = Vector((v.co.x * width, v.co.y * width, v.co.z * d.length))
        v.co = huss_rig.to_bl((a + b) / 2 + turn @ local)


def _sphere(bm, centre, radius):
    made = bmesh.ops.create_uvsphere(bm, u_segments=12, v_segments=8, radius=radius)
    for v in made["verts"]:
        v.co = v.co + huss_rig.to_bl(centre)


# ---- shared pieces -----------------------------------------------------------------------------
def clear():
    coll = bpy.data.collections.get(COLLECTION)
    if coll is not None:
        for obj in list(coll.objects):
            huss_rig.remove(obj.name)
    for name in ("Stage_Floor", "Stage_Pad"):            # the preview stage gives way to the venue's
        obj = bpy.data.objects.get(name)
        if obj is not None:
            obj.hide_render = True


def _night(color=(0.010, 0.012, 0.030)):
    world = bpy.context.scene.world
    background = next((n for n in world.node_tree.nodes if n.type == "BACKGROUND"), None)
    if background is not None:
        background.inputs["Color"].default_value = (*color, 1)
        background.inputs["Strength"].default_value = 1.0


def moon(venue):
    """The moon as the game draws it: a pale grey disc about 12 degrees across with a few darker
    patches (maria), in that venue's direction, facing the stage. Dim enough that a burning ball
    is the brightest thing in front of it."""
    direction = Vector(MOON[venue]).normalized()
    radius = MOON_DISTANCE * math.tan(math.radians(MOON_DIAMETER / 2))
    face_bl = huss_rig.to_bl(direction)
    turn = Vector((0, 0, 1)).rotation_difference(-face_bl).to_matrix()

    def disc(bm, centre_uv, r, distance):
        made = bmesh.ops.create_circle(bm, cap_ends=True, segments=48, radius=r)
        for v in made["verts"]:
            v.co = turn @ (v.co + Vector((centre_uv[0], centre_uv[1], 0))) + face_bl * distance

    patches = [((-0.30, 0.25), 0.28), ((0.22, 0.30), 0.20), ((0.05, -0.12), 0.24), ((-0.18, -0.38), 0.15), ((0.38, -0.22), 0.12)]
    _object("Venue_MoonPatches", lambda bm: [disc(bm, (u * radius, v * radius), r * radius, MOON_DISTANCE - 2.0) for (u, v), r in patches],
            _material("moon_dark", (0.42, 0.42, 0.44, 1), 0.9), shadow=False)
    return _object("Venue_Moon", lambda bm: disc(bm, (0, 0), radius, MOON_DISTANCE), _material("moon", (0.70, 0.70, 0.68, 1), 1.4), shadow=False)


def stage(top=0.0, base=-0.8, glow_y=None):
    """The show-off stage: a disc of radius 12, its orange ring (diameter 21) and a glow rim."""
    _object("Venue_Stage", lambda bm: _disc(bm, (0, (top + base) / 2, 0), 12.0, top - base), _material("stage", (0.10, 0.10, 0.15, 1)))
    _object("Venue_StageRing", lambda bm: _ring(bm, (0, top + 0.02, 0), 10.5, 0.25), _material("orange", (1.0, 0.45, 0.08, 1), 4.0), shadow=False)
    if glow_y is not None:
        _object("Venue_StageGlow", lambda bm: _disc(bm, (0, glow_y, 0), 12.6, 0.3), _material("glow", (0.78, 0.38, 0.09, 1), 2.0), shadow=False)


def dance_floor(centre_z, size_x, size_z, y):
    def build(bm):
        tiles = 6.0
        nx, nz = int(size_x / tiles), int(size_z / tiles)
        for i in range(nx):
            for j in range(nz):
                if (i + j) % 2 == 0:
                    _box(bm, (-size_x / 2 + (i + 0.5) * tiles, y, centre_z - size_z / 2 + (j + 0.5) * tiles), (tiles - 0.2, 0.1, tiles - 0.2))
    _object("Venue_FloorLit", build, _material("floor_lit", (0.55, 0.15, 0.65, 1), 1.5), shadow=False)
    _object("Venue_Floor", lambda bm: _box(bm, (0, y - 0.1, centre_z), (size_x, 0.1, size_z)), _material("floor_dark", (0.06, 0.05, 0.10, 1)))


# ---- the key light ------------------------------------------------------------------------------
# The game lights a performer in a clip with a point light about 6 studs from his chest toward the
# camera and 3 up, range about 20, warm white. key_light() puts the same light in the scene and
# moves it on every frame change: toward the camera the frame is seen through (the shot camera
# bound to the latest marker), or along a fixed direction when one is given (review cameras that
# are re-aimed after the frame changes, such as huss_review.sheet's).
KEY = {"direction": None, "distance": 6.0, "lift": 3.0, "range": 20.0, "energy": 900.0, "color": (1.0, 0.92, 0.80)}


def _key_follow(scene, depsgraph=None):
    light = bpy.data.objects.get("Venue_KeyLight")
    rig = bpy.data.objects.get("R15")
    if light is None or rig is None:
        return
    chest = huss_rig.to_rbx(rig.matrix_world @ rig.pose.bones["UpperTorso"].head)
    if KEY["direction"] is not None:
        toward = Vector(KEY["direction"])
    else:
        camera = huss_rig.camera_at(scene, scene.frame_current)
        if camera is None:
            return
        toward = huss_rig.to_rbx(camera.matrix_world.translation) - chest
    if toward.length < 1e-6:
        toward = Vector((0, 0, -1))
    light.location = huss_rig.to_bl(chest + toward.normalized() * KEY["distance"] + Vector((0, KEY["lift"], 0)))


def key_light(direction=None):
    """Adds (or re-aims) the game's performer light. direction: None = toward the camera of the
    frame; or a root-space vector to hold it on one side."""
    KEY["direction"] = direction
    light = bpy.data.objects.get("Venue_KeyLight")
    if light is None:
        data = bpy.data.lights.new("Venue_KeyLight", "POINT")
        light = bpy.data.objects.new("Venue_KeyLight", data)
        huss_rig.collection("HUSS_Key").objects.link(light)
    light.data.energy = KEY["energy"]
    light.data.color = KEY["color"]
    light.data.shadow_soft_size = 0.5
    if hasattr(light.data, "use_custom_distance"):
        light.data.use_custom_distance = True
        light.data.cutoff_distance = KEY["range"]
    handlers = bpy.app.handlers.frame_change_post
    if not any(getattr(h, "__name__", "") == "_key_follow" for h in handlers):
        handlers.append(_key_follow)
    _key_follow(bpy.context.scene)
    return light


# ---- the venues --------------------------------------------------------------------------------
def party():
    """The house party: open sky, the gate behind him, a ring of fire 44.5 up that stands in for
    OVERTIME's oculus (shown 48 to 77 only), the strings of bulbs, the disco ball, the palms."""
    clear()
    _night()
    lift = 0.7                                          # Party.stage.Y: world y - lift = root y
    _object("Venue_Lawn", lambda bm: _box(bm, (0, 0.2 - lift, -60), (190, 0.4, 300)), _material("lawn", (0.07, 0.16, 0.06, 1)))
    stage(top=0.0, base=0.4 - lift, glow_y=0.45 - lift)
    dance_floor(-34.0, 60.0, 42.0, 0.45 - lift)         # Party.floorCenter (0, 0.45, -138)
    # The gate, 18 behind him (gateZ -86): pillars, the beam across, the sign above it.
    stone, gold, pink = _material("stone", (0.55, 0.52, 0.48, 1)), _material("gold", (1.0, 0.75, 0.25, 1), 3.0), _material("pink", (1.0, 0.2, 0.6, 1), 4.0)
    gate_z = -86 + 104

    def gate(bm):
        for side in (-1, 1):
            _box(bm, (side * 13.5, 9 - lift, gate_z), (3.4, 18, 3.4))
        _box(bm, (0, 19.3 - lift, gate_z), (31, 2.6, 3))
        _box(bm, (0, 24.2 - lift, gate_z + 0.4), (24, 6.5, 0.6))
    _object("Venue_Gate", gate, stone)
    _object("Venue_GateNeon", lambda bm: [_box(bm, (0, y - lift, gate_z + 0.4), (24.8, 0.35, 0.8)) for y in (27.6, 20.8)], pink, shadow=False)
    _object("Venue_GateTrim", lambda bm: [_box(bm, (s * 13.5, 18.2 - lift, gate_z), (3.8, 0.5, 3.8)) for s in (-1, 1)], gold, shadow=False)
    # Palms at x +-40, z about 10, 18 high.
    _object("Venue_PalmTrunks", lambda bm: [_box(bm, (s * 40, 9 - lift, 10), (1.2, 18, 1.2)) for s in (-1, 1)], _material("trunk", (0.35, 0.24, 0.14, 1)))

    def fronds(bm):
        for s in (-1, 1):
            for k in range(6):
                a = math.radians(k * 60)
                _strut(bm, (s * 40, 18 - lift, 10), (s * 40 + 6 * math.cos(a), 15.5 - lift, 10 + 6 * math.sin(a)), 0.9)
    _object("Venue_PalmFronds", fronds, _material("frond", (0.10, 0.35, 0.12, 1)))
    # Strings of bulbs: one across, 9 in front of the mark, sagging from 20.7 to 16.7; two out to
    # the disco ball over the dance floor.
    a, b, ball = Vector((-35, 20.7, -9)), Vector((35, 20.7, -9)), Vector((0, 22.3, -34))

    def sag(p, q, depth, u):
        return p + (q - p) * u - Vector((0, depth * 4 * u * (1 - u), 0))
    strings = [(a, b, 4.0), (b, ball, 1.5), (a, ball, 1.5)]

    def wires(bm):
        for p, q, d in strings:
            points = [sag(p, q, d, i / 24) for i in range(25)]
            for u, v in zip(points, points[1:]):
                _strut(bm, u, v, 0.12)
    _object("Venue_Wires", wires, _material("wire", (0.05, 0.05, 0.05, 1)), shadow=False)
    _object("Venue_Bulbs", lambda bm: [_sphere(bm, sag(p, q, d, i / 24) - Vector((0, 0.35, 0)), 0.3) for p, q, d in strings for i in range(1, 24)],
            _material("bulb", (1.0, 0.85, 0.5, 1), 8.0), shadow=False)
    _object("Venue_DiscoBall", lambda bm: _sphere(bm, ball - Vector((0, 1.5, 0)), 1.5), _material("disco", (0.85, 0.85, 0.95, 1), 1.0), shadow=False)
    # The ring of fire, radius 13 at 44.5, on frames 48 to 77 only.
    fire = _object("Venue_RingOfFire", lambda bm: _ring(bm, (0, 44.5, 0), 13.0, 0.5), _material("fire", (1.0, 0.42, 0.05, 1), 10.0), shadow=False)
    for frame, hidden in ((0, True), (48, False), (78, True)):
        fire.hide_render = hidden
        fire.keyframe_insert("hide_render", frame=frame)
    for curve in fire.animation_data.action.layers[0].strips[0].channelbag(fire.animation_data.action_slot).fcurves:
        for point in curve.keyframe_points:
            point.interpolation = "CONSTANT"
    moon("party")
    key_light()


def overtime():
    """OVERTIME: the club's shell round the stage, the ceiling slab with the 26 x 26 oculus over
    the mark and its corner fillers, the gold ring round the hole, the trusses, the moon above."""
    clear()
    _night((0.004, 0.005, 0.012))
    dy, dz = -1.3, 40.0                                 # club local -> root
    height, hx, depth, wall, hole = 46.0, 56.0, 125.0, 3.0, 13.0
    shell = _material("shell", (0.06, 0.06, 0.09, 1))
    ceiling = _material("ceiling", (0.05, 0.05, 0.07, 1))
    _object("Venue_ClubFloor", lambda bm: _box(bm, (0, 0.25 + dy, -(depth + wall) / 2 + dz), (2 * (hx + wall), 0.5, depth + wall)), _material("club_floor", (0.09, 0.09, 0.12, 1)))
    stage(top=0.0, base=0.5 + dy, glow_y=0.65 + dy)
    dance_floor(-80 + dz, 66.0, 48.0, 0.7 + dy)

    def walls(bm):
        top = height + 4
        _box(bm, (0, top / 2 + dy, -depth - wall / 2 + dz), (2 * (hx + wall), top, wall))
        for side in (-1, 1):
            _box(bm, (side * (hx + wall / 2), top / 2 + dy, -depth / 2 + dz), (wall, top, depth))
        _box(bm, (0, top / 2 + dy, -wall / 2 + dz), (2 * (hx + wall), top, wall))
    _object("Venue_Walls", walls, shell, shadow=False)
    cy = height + 1 + dy
    stage_z = -40 + dz

    def slab(bm):
        front = -(-40 + hole) - wall
        _box(bm, (0, cy, -wall - front / 2 + dz), (2 * hx, 2, front))
        back = depth + (-40 - hole)
        _box(bm, (0, cy, -40 - hole - back / 2 + dz), (2 * hx, 2, back))
        for side in (-1, 1):
            _box(bm, (side * (hole + (hx - hole) / 2), cy, stage_z), (hx - hole, 2, 2 * hole))
        for sx in (-1, 1):
            for sz in (-1, 1):
                _box(bm, (sx * (hole - 1.9), cy, stage_z + sz * (hole - 1.9)), (7.6, 1.9, 7.6), turn=45)
    _object("Venue_Ceiling", slab, ceiling, shadow=False)
    _object("Venue_GoldRing", lambda bm: _ring(bm, (0, height - 0.2 + dy, stage_z), hole, 0.5), _material("gold_ring", (1.0, 0.72, 0.2, 1), 8.0), shadow=False)
    truss_y = height - 6 + dy

    def trusses(bm):
        for side in (-1, 1):
            _box(bm, (side * 22, truss_y, -82 + dz), (1.4, 1.4, 70))
        for z in (-80 + 32.3, -80 - 36.3):
            _box(bm, (0, truss_y, z + dz), (45.4, 1.4, 1.4))
    _object("Venue_Trusses", trusses, _material("metal", (0.35, 0.36, 0.40, 1)), shadow=False)
    # A little light from the room itself (the sun is above the roof).
    for name, location, energy in (("Venue_RoomA", (0, 30, -20), 30000.0), ("Venue_RoomB", (0, 20, 20), 15000.0)):
        old = bpy.data.objects.get(name)
        if old is not None:
            bpy.data.objects.remove(old, do_unlink=True)
        light = bpy.data.objects.new(name, bpy.data.lights.new(name, "POINT"))
        light.data.energy = energy
        light.location = huss_rig.to_bl(location)
        huss_rig.collection(COLLECTION).objects.link(light)
    moon("overtime")
    key_light()


# ---- solids: the venue as named boxes, for sight checks ------------------------------------------
# Root space, (name, centre, size, turn about y in degrees). Without a dump of the real venue these
# are the numbers above and in review/showoff-advanced/meteor/DESIGN_V4.md section 1 (the gate is
# placed as that section gives it: pillars to y 18, beam 18 to 20.6, sign board 20.3 to 26.8). When
# review/showoff-advanced/venues/<venue>.json exists, solids_from_dump() reads it instead.
def _ring_boxes(name, centre, radius, thickness, segments=32):
    out = []
    for i in range(segments):
        mid = 2 * math.pi * (i + 0.5) / segments
        chord = 2 * radius * math.sin(math.pi / segments) + thickness * 0.3
        out.append((name, (centre[0] + radius * math.cos(mid), centre[1], centre[2] + radius * math.sin(mid)),
                    (thickness, thickness, chord), -math.degrees(mid)))
    return out


def solids_schematic(venue):
    if venue == "party":
        gz = 18.0
        out = [("GatePillar", (-13.5, 9.0, gz), (3.4, 18.0, 3.4), 0.0), ("GatePillar", (13.5, 9.0, gz), (3.4, 18.0, 3.4), 0.0),
               ("GateBeam", (0.0, 19.3, gz), (31.0, 2.6, 3.0), 0.0),
               ("GateSign", (0.0, 23.55, gz + 0.4), (24.0, 6.5, 0.6), 0.0),
               ("SignFrame", (0.0, 27.0, gz + 0.4), (24.8, 0.35, 0.8), 0.0), ("SignFrame", (0.0, 20.2, gz + 0.4), (24.8, 0.35, 0.8), 0.0),
               ("PalmTrunk", (-40.0, 8.3, 10.0), (1.2, 18.0, 1.2), 0.0), ("PalmTrunk", (40.0, 8.3, 10.0), (1.2, 18.0, 1.2), 0.0),
               ("DiscoBall", (0.0, 20.8, -34.0), (3.0, 3.0, 3.0), 0.0)]
        a, b, ball = Vector((-35, 20.7, -9)), Vector((35, 20.7, -9)), Vector((0, 22.3, -34))
        for p, q, depth in ((a, b, 4.0), (b, ball, 1.5), (a, ball, 1.5)):
            pts = [p + (q - p) * (i / 12) - Vector((0, depth * 4 * (i / 12) * (1 - i / 12), 0)) for i in range(13)]
            for u, v in zip(pts, pts[1:]):
                mid, d = (u + v) / 2, v - u
                turn = -math.degrees(math.atan2(d.z, d.x))
                out.append(("BulbString", tuple(mid), (math.hypot(d.x, d.z) + 0.2, abs(d.y) + 0.7, 0.7), turn))
        return out
    dy, dz = -1.3, 40.0
    height, hx, depth, wall, hole = 46.0, 56.0, 125.0, 3.0, 13.0
    top = height + 4
    cy = height + 1 + dy
    out = [("Wall", (0, top / 2 + dy, -depth - wall / 2 + dz), (2 * (hx + wall), top, wall), 0.0),
           ("Wall", (-(hx + wall / 2), top / 2 + dy, -depth / 2 + dz), (wall, top, depth), 0.0),
           ("Wall", (hx + wall / 2, top / 2 + dy, -depth / 2 + dz), (wall, top, depth), 0.0),
           ("Wall", (0, top / 2 + dy, -wall / 2 + dz), (2 * (hx + wall), top, wall), 0.0)]
    front = -(-40 + hole) - wall
    back = depth + (-40 - hole)
    out += [("Ceiling", (0, cy, -wall - front / 2 + dz), (2 * hx, 2, front), 0.0),
            ("Ceiling", (0, cy, -40 - hole - back / 2 + dz), (2 * hx, 2, back), 0.0)]
    for side in (-1, 1):
        out.append(("Ceiling", (side * (hole + (hx - hole) / 2), cy, 0.0), (hx - hole, 2, 2 * hole), 0.0))
    for sx in (-1, 1):
        for sz in (-1, 1):
            out.append(("CeilingCorner", (sx * (hole - 1.9), cy, sz * (hole - 1.9)), (7.6, 1.9, 7.6), 45.0))
    out += _ring_boxes("GoldRing", (0, height - 0.2 + dy, 0), hole, 0.5)
    truss_y = height - 6 + dy
    for side in (-1, 1):
        out.append(("Truss", (side * 22, truss_y, -82 + dz), (1.4, 1.4, 70), 0.0))
    for z in (-80 + 32.3, -80 - 36.3):
        out.append(("Truss", (0, truss_y, z + dz), (45.4, 1.4, 1.4), 0.0))
    return out


# The game keeps a show-off camera inside these limits (root space); None = no limit.
CAMERA_LIMITS = {"party": None, "overtime": ((-53.5, 0.4, -82.5), (53.5, 42.7, 34.5))}
DUMP = {"party": "review/showoff-advanced/venues/party.json", "overtime": "review/showoff-advanced/venues/overtime.json"}


def solids(venue):
    """The venue's solid boxes for sight checks: from the dump when it exists, else schematic.
    Returns (boxes, source)."""
    import os
    path = os.path.join(huss_rig.REPO, DUMP[venue])
    if os.path.exists(path):
        made = solids_from_dump(path)
        if made:
            return made, path
    return solids_schematic(venue), "schematic (DESIGN_V4 section 1 and huss_venue)"


def solids_from_dump(path, crowd=False):
    """The visible parts of a venue dump (format sight-venue/1) as boxes in root space:
    (name, centre, size, rotation) with rotation the part's 3x3 (rows, Roblox order R00..R22), so
    world = centre + rotation @ local. Visible = Transparency < 0.95, as tools/lab/sight.py. The crowd
    (ClientFX.Crowd: where the guests stood at the dump, not during a show-off) is left out unless
    asked, as sight.py does by default. Balls and cylinders are taken as their boxes (a little
    conservative)."""
    import json
    with open(path, encoding="utf-8") as fh:
        data = json.load(fh)
    out = []
    for part in data["parts"]:
        if part.get("transparency", 0) >= 0.95 or "invisible" in (part.get("fx") or []):
            continue
        if part.get("category") == "crowd" and not crowd:
            continue
        cf = part["local_cf"]
        out.append((part["name"], tuple(cf[:3]), tuple(part["size"]), tuple(cf[3:12])))
    return out


def dump_parts(venue):
    """The dump's raw part records (for building a Blender set), or None."""
    import json
    import os
    path = os.path.join(huss_rig.REPO, DUMP[venue])
    if not os.path.exists(path):
        return None
    with open(path, encoding="utf-8") as fh:
        return json.load(fh)


# ---- the real venue, from the dump --------------------------------------------------------------
NAMED = ("GateSign", "SignFrame", "GateBeam", "GatePillar", "GateTrim", "Balloon", "BalloonString", "Ceiling", "OculusRing", "OculusCorner", "Truss")


def _hex(color):
    return tuple(int(color[i:i + 2], 16) / 255 for i in (0, 2, 4)) + (1.0,)


def real(venue, crowd=True):
    """The venue as the game builds it: every visible part of the dump (review/showoff-advanced/
    venues/<venue>.json, format sight-venue/1) as a box, ball or cylinder in its colour, neon parts
    glowing; the gate's and roof's parts in objects of their own name (Venue_GateSign ...). Plus
    the night, the moon, the performer's key light and, at the party, the ring of fire stand-in
    (shown 48 to 77). Returns False if there is no dump (use party() / overtime())."""
    data = dump_parts(venue)
    if data is None:
        return False
    clear()
    _night((0.010, 0.012, 0.030) if venue == "party" else (0.004, 0.005, 0.012))
    groups = {}
    for part in data["parts"]:
        if part.get("transparency", 0) >= 0.95 or "invisible" in (part.get("fx") or []):
            continue
        if part.get("category") == "crowd" and not crowd:
            continue
        neon = "neon" in (part.get("fx") or [])
        key = part["name"] if part["name"] in NAMED else ("neon_" if neon else "") + part.get("color", "888888")
        groups.setdefault(key, []).append(part)
    for key, parts in groups.items():
        color = _hex(parts[0].get("color", "888888"))

        def build(bm, parts=parts):
            for part in parts:
                cf, size = part["local_cf"], part["size"]
                rot = Matrix((cf[3:6], cf[6:9], cf[9:12]))
                centre = Vector(cf[:3])
                shape = part.get("shape") or "Block"
                if shape == "Ball":
                    made = bmesh.ops.create_uvsphere(bm, u_segments=12, v_segments=8, radius=0.5)
                    local = lambda v: Vector((v.x * size[0], v.z * size[1], v.y * size[2]))      # noqa: E731
                elif shape == "Cylinder":
                    made = bmesh.ops.create_cone(bm, cap_ends=True, segments=16, radius1=0.5, radius2=0.5, depth=1.0)
                    local = lambda v: Vector((v.z * size[0], v.x * size[1], v.y * size[2]))      # noqa: E731
                else:
                    made = bmesh.ops.create_cube(bm, size=1.0)
                    local = lambda v: Vector((v.x * size[0], v.z * size[1], v.y * size[2]))      # noqa: E731
                for v in made["verts"]:
                    v.co = huss_rig.to_bl(centre + rot @ local(v.co))
        neon = key.startswith("neon_") or any("neon" in (p.get("fx") or []) for p in parts)
        _object("Venue_" + key, build, _material("dump_" + key, color, 3.0 if neon else 0.0), shadow=not neon)
    if venue == "party":
        fire = _object("Venue_RingOfFire", lambda bm: _ring(bm, (0, 44.5, 0), 13.0, 0.5), _material("fire", (1.0, 0.42, 0.05, 1), 10.0), shadow=False)
        for frame, hidden in ((0, True), (48, False), (78, True)):
            fire.hide_render = hidden
            fire.keyframe_insert("hide_render", frame=frame)
        for curve in fire.animation_data.action.layers[0].strips[0].channelbag(fire.animation_data.action_slot).fcurves:
            for point in curve.keyframe_points:
                point.interpolation = "CONSTANT"
    moon(venue)
    if venue == "overtime":
        for name, location, energy in (("Venue_RoomA", (0, 30, -20), 30000.0), ("Venue_RoomB", (0, 20, 20), 15000.0)):
            old = bpy.data.objects.get(name)
            if old is not None:
                bpy.data.objects.remove(old, do_unlink=True)
            light = bpy.data.objects.new(name, bpy.data.lights.new(name, "POINT"))
            light.data.energy = energy
            light.location = huss_rig.to_bl(location)
            huss_rig.collection(COLLECTION).objects.link(light)
    else:
        for name, location, energy in (("Venue_PartyFill", (0, 25, -15), 20000.0),):
            old = bpy.data.objects.get(name)
            if old is not None:
                bpy.data.objects.remove(old, do_unlink=True)
            light = bpy.data.objects.new(name, bpy.data.lights.new(name, "POINT"))
            light.data.energy = energy
            light.location = huss_rig.to_bl(location)
            huss_rig.collection(COLLECTION).objects.link(light)
    key_light()
    return True
