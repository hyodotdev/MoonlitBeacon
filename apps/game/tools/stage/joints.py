"""Give an animal that came as one lump its joints, and teach it to jump.

    blender -b --factory-startup -P apps/game/tools/stage/joints.py -- marsh=<in.glb>=<out.glb> rabbit=<in.glb>=<out.glb> [look=<folder>]

Runs on models that `split_glb.py` has already taken the pictures out of, as the last step before
the import. The bones are laid by hand from the side and front views below (Blender's axes: the
animal looks towards -y, z is up); the skin follows them by heat, and what no bone reaches, such as
a mushroom on the back, goes along with the nearest skin.

The one clip, `leap`, is a whole jump from sitting to sitting: crouch, push off with the long
hind legs, fly stretched out, reach for the ground and gather the legs again. How high and how far
the animal flies is up to whoever plays it; between `UP` and `DOWN` it is in the air.
"""

import math
import sys
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

MODELS = Path(__file__).resolve().parents[2] / "assets/custom/models"
PIXELS = {}
# Twice as many as a second of film needs: a knee that opens fast would push the toes through the floor
# between two frames.
FRAMES = 60
# In the air between these parts of a leap (`StageModel.LEAP_UP`, `LEAP_DOWN`).
UP, DOWN = 0.3, 0.82

# name: (parent, head, tail). A name that ends in `.L` is made for the other side as well.
BONES = {
    "marsh": {
        "hips": (None, (0, 0.28, 0.24), (0, 0.02, 0.36)),
        "chest": ("hips", (0, 0.02, 0.36), (0, -0.16, 0.45)),
        "head": ("chest", (0, -0.16, 0.47), (0, -0.40, 0.60)),
        "arm.L": ("chest", (0.25, -0.17, 0.31), (0.26, -0.19, 0.16)),
        "fore.L": ("arm.L", (0.26, -0.19, 0.16), (0.18, -0.24, 0.05)),
        "hand.L": ("fore.L", (0.18, -0.24, 0.05), (0.14, -0.35, 0.01)),
        "thigh.L": ("hips", (0.30, 0.26, 0.17), (0.42, -0.05, 0.22)),
        "shank.L": ("thigh.L", (0.42, -0.05, 0.22), (0.36, 0.21, 0.05)),
        "foot.L": ("shank.L", (0.36, 0.21, 0.05), (0.42, -0.18, 0.01)),
    },
    "rabbit": {
        "hips": (None, (0, 0.23, 0.31), (0, 0.02, 0.33)),
        "chest": ("hips", (0, 0.02, 0.33), (0, -0.16, 0.33)),
        "head": ("chest", (0, -0.16, 0.38), (0, -0.44, 0.44)),
        "ear.L": ("head", (0.10, -0.24, 0.58), (0.18, -0.11, 0.82)),
        "ear.R": ("head", (-0.07, -0.25, 0.58), (-0.13, -0.11, 0.82)),
        "arm.L": ("chest", (0.09, -0.17, 0.25), (0.09, -0.15, 0.15)),
        "fore.L": ("arm.L", (0.09, -0.15, 0.15), (0.09, -0.23, 0.02)),
        "thigh.L": ("hips", (0.12, 0.20, 0.26), (0.14, 0.05, 0.17)),
        "shank.L": ("thigh.L", (0.14, 0.05, 0.17), (0.13, 0.21, 0.09)),
        "foot.L": ("shank.L", (0.13, 0.21, 0.09), (0.13, -0.01, 0.02)),
        "tail": ("hips", (0, 0.33, 0.33), (0, 0.48, 0.38)),
    },
}

# Moments of the leap: how far the hind legs are stretched, and degrees about the side axis.
# A plus turns the nose down and swings a leg that hangs down to the back.
#   when: (stretch, pitch, chest, head, arm, fore, ear, rise)
LEAPS = {
    "marsh": [
        (0.00, 0.00, 0, 0, 0, 0, 0, 0, 0.0),
        (0.14, -0.05, 7, 2, -7, 6, -4, 0, -0.045),
        (0.30, 0.80, -8, -10, 0, 42, -18, 0, 0.0),
        (0.42, 0.92, 22, -14, -18, 34, -30, 0, 0.0),
        (0.58, 0.50, 26, -8, -20, -14, -40, 0, 0.0),
        (0.74, 0.12, 14, 0, -14, -46, -14, 0, 0.0),
        (0.86, 0.02, 9, 5, -10, -12, 6, 0, -0.03),
        (1.00, 0.00, 0, 0, 0, 0, 0, 0, 0.0),
    ],
    "rabbit": [
        (0.00, 0.10, 10, 8, -12, -14, 4, 4, -0.01),
        (0.13, -0.30, -4, 16, -8, 34, 10, -6, -0.05),
        (0.30, 0.95, -26, -4, 14, 30, -50, -34, 0.05),
        (0.44, 1.00, -16, -8, 12, -34, -34, -42, 0.04),
        (0.60, 0.80, 0, -6, 4, -58, -6, -20, 0.02),
        (0.80, 0.38, 14, 2, -12, -42, 8, 12, 0.0),
        (1.00, 0.10, 10, 8, -12, -14, 4, 4, -0.01),
    ],
}
# Degrees that lay thigh, shank and foot out in one line to the back and down.
STRETCHED = {"marsh": (128, -132, 148), "rabbit": (92, -116, 130)}
# Hind legs that grew together with a big belly are taken off, or the skin between them would be
# drawn out like a skirt, and made anew. Nearer to the middle than the first number nothing is leg.
# What was behind them is closed with a round piece: its middle and half sizes.
PARTED = {"marsh": (0.31, (0, 0.09, 0.235), (0.355, 0.285, 0.195))}
# How far from its bone the old leg goes; then the new one: thick at its start, at its end, and by
# how much more in the middle.
LIMB = {"thigh": (0.17, 0.105, 0.075, 0.022), "shank": (0.13, 0.066, 0.045, 0.012),
        "foot": (0.13, 0.052, 0.036, 0.0)}
TOES = ((0.29, -0.24, 0.022), (0.375, -0.29, 0.022), (0.46, -0.28, 0.022), (0.53, -0.21, 0.022))


def skeleton(kind):
    data = bpy.data.armatures.new("joints")
    rig = bpy.data.objects.new("joints", data)
    bpy.context.scene.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    for name, (parent, head, tail) in BONES[kind].items():
        both = name.endswith(".L") and name[:-1] + "R" not in BONES[kind]
        for side in ("L", "R") if both else ("",):
            flip = Vector((-1 if side == "R" else 1, 1, 1))
            bone = data.edit_bones.new(name[:-1] + side if side else name)
            bone.head, bone.tail = Vector(head) * flip, Vector(tail) * flip
            if parent:
                bone.parent = data.edit_bones[parent[:-1] + side if side and parent.endswith(".L")
                                              else parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    return rig


def clothe(rig, skin):
    """Weights by heat on one closed shell round the skin, then carried over by place."""
    twin = skin.copy()
    twin.data = skin.data.copy()
    bpy.context.scene.collection.objects.link(twin)
    bpy.ops.object.select_all(action="DESELECT")
    twin.select_set(True)
    bpy.context.view_layer.objects.active = twin
    shell = twin.modifiers.new("shell", "REMESH")
    shell.mode, shell.voxel_size = "VOXEL", 0.012
    bpy.ops.object.modifier_apply(modifier=shell.name)
    rig.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.parent_set(type="ARMATURE_AUTO")
    names = {group.index: group.name for group in twin.vertex_groups}
    known = []
    for vert in twin.data.vertices:
        held = {names[g.group]: g.weight for g in vert.groups if g.weight > 0.01}
        if held:
            known.append((vert.co.copy(), held))
    print("KNOWN", len(known), "of", len(twin.data.vertices))
    from mathutils.kdtree import KDTree
    tree = KDTree(len(known))
    for index, (at, _) in enumerate(known):
        tree.insert(at, index)
    tree.balance()
    skin.vertex_groups.clear()
    groups = {bone.name: skin.vertex_groups.new(name=bone.name) for bone in rig.data.bones}
    for vert in skin.data.vertices:
        _, index, _ = tree.find(vert.co)
        held = dict(known[index][1])
        held = sorted(held.items(), key=lambda pair: -pair[1])[:4]
        total = sum(weight for _, weight in held)
        for name, weight in held:
            groups[name].add([vert.index], weight / total, "REPLACE")
    bpy.data.objects.remove(twin)
    skin.parent = rig
    skin.modifiers.new("joints", "ARMATURE").object = rig


def part_legs(rig, skin, kind):
    """Take the grown-on hind legs off and give the animal a pair of whole ones, in its own skin."""
    from mathutils.bvhtree import BVHTree
    from mathutils.geometry import barycentric_transform
    from mathutils.kdtree import KDTree
    least, middle, half = PARTED[kind]
    mesh = skin.data
    names = {group.index: group.name for group in skin.vertex_groups}
    bones = {name: (LIMB[name[:-2]][0], Vector(head), Vector(tail))
             for name, (_, head, tail) in BONES[kind].items() if name[:-2] in LIMB}

    def is_leg(vert):
        at = Vector((abs(vert.co.x), vert.co.y, vert.co.z))
        if at.x < (least if at.z > 0.06 else least - 0.04):
            return False
        for reach, head, tail in bones.values():
            along = max(0.0, min(1.0, (at - head).dot(tail - head) / (tail - head).length_squared))
            if (head.lerp(tail, along) - at).length < reach:
                held = sum(g.weight for g in vert.groups if names[g.group][:-2] in LIMB)
                return held > 0.35
        return False

    leg = [is_leg(vert) for vert in mesh.vertices]
    faces = [face for face in mesh.polygons if sum(leg[v] for v in face.vertices) > len(face.vertices) / 2]
    layer = mesh.uv_layers.active
    old = [vert.co.copy() for vert in mesh.vertices]
    skinned = [(tuple(face.vertices), [layer.data[loop].uv.copy() for loop in face.loop_indices])
               for face in faces]
    skinned = [one for one in skinned if painted(kind, one[1])]
    tree = BVHTree.FromPolygons(old, [corners for corners, _ in skinned])
    print("LEGS", len(skinned), "to paint from,", len(faces), "of", len(mesh.polygons), "faces")
    gone = {face.index for face in faces}
    gone_corners = [tuple(face.vertices) for face in faces]
    for face in mesh.polygons:
        face.select = face.index in gone
    bpy.ops.object.select_all(action="DESELECT")
    skin.select_set(True)
    bpy.context.view_layer.objects.active = skin
    bpy.context.tool_settings.mesh_select_mode = (False, False, True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.delete(type="FACE")
    bpy.ops.object.mode_set(mode="OBJECT")
    sew(mesh, [old[v] for face in gone_corners for v in face], tree, skinned)
    # What is left of the body does not listen to the legs any more.
    groups = {group.name: group for group in skin.vertex_groups}
    for vert in mesh.vertices:
        held = {names[g.group]: g.weight for g in vert.groups}
        kept = {name: weight for name, weight in held.items() if name[:-2] not in LIMB}
        total = sum(kept.values())
        if total < 0.05:
            kept, total = {"hips": 1.0}, 1.0
        for name in held:
            groups[name].remove([vert.index])
        for name, weight in kept.items():
            groups[name].add([vert.index], weight / total, "REPLACE")

    def lump(balls, fine):
        """Balls and the skin round all of them."""
        bpy.ops.object.select_all(action="DESELECT")
        made = []
        for at, size in balls:
            bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=10, location=at)
            made.append(bpy.context.object)
            made[-1].scale = size
        for one in made:
            one.select_set(True)
        bpy.context.view_layer.objects.active = made[0]
        bpy.ops.object.transform_apply(location=True, scale=True, rotation=True)
        bpy.ops.object.join()
        lump_ = bpy.context.object
        for kind_, settings in (("REMESH", {"mode": "VOXEL", "voxel_size": fine}),
                                ("SMOOTH", {"factor": 0.6, "iterations": 7}),
                                ("DECIMATE", {"ratio": 0.14})):
            changed = lump_.modifiers.new(kind_, kind_)
            for name, value in settings.items():
                setattr(changed, name, value)
            bpy.ops.object.modifier_apply(modifier=changed.name)
        return lump_

    def between(start, end, thick, thin, belly=0.0):
        """Balls along a line, fatter in the middle by `belly`."""
        balls = []
        for step in range(19):
            along = step / 18
            wide = thick + (thin - thick) * along + belly * math.sin(math.pi * along)
            balls.append((start.lerp(end, along), (wide, wide, wide)))
        return balls

    pieces = []
    hip = belly_piece(skin, middle, half, kind)
    pieces.append(hip)
    for name, (_, head, tail) in bones.items():
        for side in (1, -1):
            flip = Vector((side, 1, 1))
            start, end = head * flip, tail * flip
            _, thick, thin, belly = LIMB[name[:-2]]
            balls = between(start, end, thick, thin, belly)
            if name[:-2] == "foot":
                ball = start.lerp(end, 0.62)
                for toe in TOES:
                    tip = Vector(toe) * flip
                    balls += between(ball, tip, 0.032, 0.02)
                    balls.append((tip, (0.034, 0.036, 0.024)))
            piece = lump(balls, 0.0085 if name[:-2] == "foot" else 0.013)
            piece.vertex_groups.new(name=name[:-1] + ("L" if side > 0 else "R")).add(
                range(len(piece.data.vertices)), 1.0, "REPLACE")
            pieces.append(piece)
    unit = [Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))]
    for piece in pieces:
        if not piece.data.uv_layers:
            piece.data.uv_layers.new(name=layer.name)
        mine = piece.data.uv_layers.active
        mine.name = mesh.uv_layers.active.name
        for face in piece.data.polygons:
            face.use_smooth = True
            _, _, near, _ = tree.find_nearest(face.center)
            corners, spots = skinned[near]
            a, b, c = (old[v] for v in corners[:3])
            for loop in face.loop_indices:
                at = piece.data.vertices[piece.data.loops[loop].vertex_index].co
                # Never outside that face, or the ink of another part shows.
                parts = barycentric_transform(at, a, b, c, *unit)
                parts = [max(part, 0.04) for part in parts]
                mine.data[loop].uv = sum((uv * part for uv, part in zip(spots, parts)),
                                         spots[0] * 0) / sum(parts)
        piece.data.materials.clear()
        piece.data.materials.append(mesh.materials[0])
    bpy.ops.object.select_all(action="DESELECT")
    for piece in pieces:
        piece.select_set(True)
    skin.select_set(True)
    bpy.context.view_layer.objects.active = skin
    bpy.ops.object.join()


def sew(mesh, edge_of, tree, skinned):
    """Close the holes the legs leave, or one looks into the hollow body from below."""
    import bmesh
    from mathutils.kdtree import KDTree
    near = KDTree(len(edge_of))
    for index, at in enumerate(edge_of):
        near.insert(at, index)
    near.balance()
    body = bmesh.new()
    body.from_mesh(mesh)
    bmesh.ops.remove_doubles(body, verts=body.verts, dist=1e-5)
    rim = [edge for edge in body.edges if edge.is_boundary
           and all(near.find(vert.co)[2] < 1e-4 for vert in edge.verts)]
    made = []
    left = set(rim)
    while left:
        # One torn edge from end to end, and a fan from its middle to all of it.
        patch, more = [], [left.pop()]
        while more:
            edge = more.pop()
            patch.append(edge)
            for vert in edge.verts:
                for other in vert.link_edges:
                    if other in left:
                        left.discard(other)
                        more.append(other)
        if len(patch) < 3:
            continue
        spots = [vert.co for edge in patch for vert in edge.verts]
        heart = body.verts.new(sum(spots, Vector()) / len(spots))
        for edge in patch:
            loop = edge.link_loops[0]
            made.append(body.faces.new((loop.link_loop_next.vert, loop.vert, heart)))
    layer = body.loops.layers.uv.active
    for face in made:
        face.smooth = True
        _, spots = skinned[tree.find_nearest(face.calc_center_median())[2]]
        for loop, spot in zip(face.loops, spots):
            loop[layer].uv = spot
    print("SEWN", len(rim), "edges,", len(made), "faces")
    body.to_mesh(mesh)
    body.free()


def painted(kind, spots):
    """Whether a face carries the light green of the outside, not the dark of a fold."""
    picture = bpy.data.images.get(kind) or bpy.data.images.load(
        str(MODELS / f"guardians/{kind}.jpg"))
    picture.name = kind
    if kind not in PIXELS:
        PIXELS[kind] = list(picture.pixels)
    wide, high = picture.size
    heart = sum(spots, spots[0] * 0) / len(spots)
    shades = []
    # Over the whole face and a little past it, so that no line of ink is missed.
    for start, end in zip(spots, spots[1:] + spots[:1]):
        for along in (0.0, 0.33, 0.67):
            for out in (0.35, 0.75, 1.1):
                u, v = heart + (start.lerp(end, along) - heart) * out
                at = 4 * (min(int(v % 1 * high), high - 1) * wide + min(int(u % 1 * wide), wide - 1))
                red, green, blue = PIXELS[kind][at:at + 3]
                if green < 0.38 or green < max(red, blue) * 1.04:
                    return False
                shades.append(green)
    return max(shades) - min(shades) < 0.16


def belly_piece(skin, middle, half, kind):
    """A round piece behind the legs. It moves as the belly before it does."""
    from mathutils.kdtree import KDTree
    names = {group.index: group.name for group in skin.vertex_groups}
    belly = [vert for vert in skin.data.vertices if vert.co.z > 0.02]
    tree = KDTree(len(belly))
    for index, vert in enumerate(belly):
        tree.insert(vert.co, index)
    tree.balance()
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=14, location=middle)
    plug = bpy.context.object
    plug.scale = half
    bpy.ops.object.transform_apply(location=True, scale=True, rotation=False)
    for vert in plug.data.vertices:
        for group in belly[tree.find(vert.co)[1]].groups:
            name = names[group.group]
            (plug.vertex_groups.get(name) or plug.vertex_groups.new(name=name)).add(
                [vert.index], group.weight, "REPLACE")
    return plug


def turn(rig, name, degrees):
    bone = rig.pose.bones.get(name)
    if bone is None:
        return
    rest = bone.bone.matrix_local.to_3x3()
    bone.rotation_mode = "QUATERNION"
    bone.rotation_quaternion = (rest.inverted() @ Matrix.Rotation(math.radians(degrees), 3, "X")
                                @ rest).to_quaternion()
    bone.keyframe_insert("rotation_quaternion")


def teach(rig, kind):
    rig.animation_data_create()
    rig.animation_data.action = bpy.data.actions.new("leap")
    scene = bpy.context.scene
    scene.render.fps = 30
    scene.frame_start, scene.frame_end = 0, FRAMES
    for when, stretch, pitch, chest, head, arm, fore, ear, rise in LEAPS[kind]:
        scene.frame_set(round(when * FRAMES))
        hips = rig.pose.bones["hips"]
        rest = hips.bone.matrix_local.to_3x3()
        hips.location = rest.inverted() @ Vector((0, 0, rise))
        hips.keyframe_insert("location")
        turn(rig, "hips", pitch)
        turn(rig, "chest", chest)
        turn(rig, "head", head)
        turn(rig, "tail", -pitch)
        for side, late in (("L", 1.0), ("R", 0.86)):
            turn(rig, f"arm.{side}", arm * late)
            turn(rig, f"fore.{side}", fore)
            turn(rig, f"hand.{side}", -0.4 * (arm + fore))
            turn(rig, f"ear.{side}", ear * late)
            for part, far in zip(("thigh", "shank", "foot"), STRETCHED[kind]):
                turn(rig, f"{part}.{side}", far * stretch)


def lowest(skin):
    """The height of the lowest point of the skin as it is bent now."""
    seen = skin.evaluated_get(bpy.context.evaluated_depsgraph_get())
    mesh = seen.to_mesh()
    low = min((seen.matrix_world @ vertex.co).z for vertex in mesh.vertices)
    seen.to_mesh_clear()
    return low


def stand(rig, skin):
    """Feet that were laid lower than the body sat would be cut off by the ground: lift it all."""
    floor = lowest(skin)
    if floor < 0.0:
        up = Matrix.Translation((0, 0, -floor))
        skin.data.transform(up)
        rig.data.transform(up)
        bpy.context.view_layer.update()
    print(f"STANDS {floor:.3f}")


def plant(rig, skin):
    """Lift the body so that the toes push off the ground instead of going into it.

    While it stands, the lowest point of the skin stays exactly on the floor. In the air the lift
    fades from what the take-off needed to what the landing needs, and never lets a foot through."""
    scene = bpy.context.scene
    hips = rig.pose.bones["hips"]
    up = hips.bone.matrix_local.to_3x3().inverted() @ Vector((0, 0, 1))
    rig.data.pose_position = "REST"
    bpy.context.view_layer.update()
    floor = lowest(skin)
    rig.data.pose_position = "POSE"
    places, needs = [], []
    for frame in range(FRAMES + 1):
        scene.frame_set(frame)
        places.append(hips.location.copy())
        needs.append(floor - lowest(skin))
    first, last = round(UP * FRAMES), round(DOWN * FRAMES)
    for frame, need in enumerate(needs):
        lift = need
        if first < frame < last:
            part = (frame - first) / (last - first)
            lift = max(need, needs[first] * (1 - part) + needs[last] * part)
        hips.location = places[frame] + up * lift
        hips.keyframe_insert("location", frame=frame)
    print("PLANTED", " ".join(f"{need:.3f}" for need in needs))


def look(rig, folder, kind):
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.render.resolution_x = scene.render.resolution_y = 420
    camera = bpy.data.objects.new("eye", bpy.data.cameras.new("eye"))
    camera.data.type, camera.data.ortho_scale = "ORTHO", 1.7
    scene.collection.objects.link(camera)
    scene.camera = camera
    aside = Vector((1, -0.45, 0.35)).normalized()
    camera.location = Vector((0, 0, 0.35)) + aside * 10
    camera.rotation_euler = (-aside).to_track_quat("-Z", "Y").to_euler()
    for step in range(10):
        scene.frame_set(round(FRAMES * step / 10))
        scene.render.filepath = f"{folder}/{kind}_{step}.png"
        bpy.ops.render.render(write_still=True)


def main():
    jobs = [word.split("=") for word in sys.argv[sys.argv.index("--") + 1:]]
    folder = next((job[1] for job in jobs if job[0] == "look"), None)
    for kind, source, target in (job for job in jobs if job[0] != "look"):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=source)
        skin = next(thing for thing in bpy.data.objects if thing.type == "MESH")
        matrix = skin.matrix_world.copy()
        skin.parent = None
        skin.data.transform(matrix)
        skin.matrix_world = Matrix()
        for thing in list(bpy.data.objects):
            if thing is not skin:
                bpy.data.objects.remove(thing)
        for old in list(bpy.data.actions):
            bpy.data.actions.remove(old)
        skin.vertex_groups.clear()
        skin.modifiers.clear()
        rig = skeleton(kind)
        clothe(rig, skin)
        if kind in PARTED:
            part_legs(rig, skin, kind)
        stand(rig, skin)
        teach(rig, kind)
        plant(rig, skin)
        if folder:
            look(rig, folder, kind)
        bpy.context.scene.frame_set(0)
        bpy.ops.export_scene.gltf(filepath=target, export_animations=True,
                                  export_animation_mode="ACTIONS", export_yup=True)
        print("OK", kind)


main()
