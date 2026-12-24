"""Make a model funny: a silly thing on the head, big head and feet. The painted face stays.

Used by `heroes.py` and `props.py` inside Blender. The models come from paintings that are pretty but
all behave alike. Seen from the distance of the game only strong shapes tell one from another, so
every figure gets one joke of its own, built from plain solids in plain colours. The ink line of
the game draws itself around each of them.

Places are given as they are read off a front view of the model: `(across, down)` from 0 to 1 in a
square picture, lengths as a part of its side. `View` turns them into the model's own space. The
colours sit in a narrow strip that is added below the model's picture.
"""

import math

import bmesh
import bpy
import numpy
from mathutils import Matrix, Quaternion, Vector
from mathutils.bvhtree import BVHTree
from mathutils.geometry import barycentric_transform

COLOURS = {
    "white": (1.0, 1.0, 0.98), "ink": (0.09, 0.07, 0.12), "red": (0.93, 0.22, 0.24),
    "pink": (1.0, 0.56, 0.62), "gold": (1.0, 0.78, 0.22), "skin": (0.99, 0.80, 0.68),
    "steel": (0.72, 0.78, 0.88), "sky": (0.62, 0.88, 1.0), "mint": (0.42, 0.86, 0.72),
    "brown": (0.42, 0.24, 0.16), "silver": (0.86, 0.87, 0.95), "violet": (0.55, 0.45, 0.82),
    "coal": (0.24, 0.22, 0.30), "orange": (1.0, 0.55, 0.18), "leaf": (0.45, 0.75, 0.30),
    "mouth": (0.42, 0.10, 0.16), "tan": (0.93, 0.68, 0.55), "lilac": (0.74, 0.70, 0.86),
}
ORDER = list(COLOURS)


class View:
    """The front of a model as a square picture, and the solids that are put on it."""

    def __init__(self, points, faces, centre, side, yaw=0.0):
        self.turn = Matrix.Rotation(yaw, 3, "Z")
        self.points = [self.turn @ point for point in points]
        self.tree = BVHTree.FromPolygons(self.points, faces)
        self.centre, self.side = centre, side
        self.mesh = bmesh.new()
        self.colour = self.mesh.faces.layers.int.new("colour")
        self.brushes = []
        self.warmth, self.hair = 0.0, None

    def place(self, across, down):
        return self.centre[0] + (across - 0.5) * self.side, self.centre[1] + (0.5 - down) * self.side

    def depth(self, x, z, otherwise=0.0):
        hit = self.tree.ray_cast(Vector((x, -10.0, z)), Vector((0, 1, 0)))[0]
        return hit.y if hit else otherwise

    def seat(self, across, down, wide, high):
        """A frame lying on the surface there: its middle, and right, up and out of the face."""
        x, z = self.place(across, down)
        wide, high = wide * self.side, high * self.side
        rows, depths = [], []
        middle = self.depth(x, z)
        for i in (-0.7, 0, 0.7):
            for j in (-0.7, 0, 0.7):
                y = self.depth(x + i * wide, z + j * high, middle)
                if abs(y - middle) < max(wide, high) * 1.6:
                    rows.append((1.0, i * wide, j * high))
                    depths.append(y)
        fit = numpy.linalg.lstsq(numpy.array(rows), numpy.array(depths), rcond=None)[0]
        over = [depth - float(numpy.dot(fit, row)) for row, depth in zip(rows, depths)]
        slope = (max(-0.7, min(0.7, float(fit[1]))), max(-0.35, min(0.35, float(fit[2]))))
        front = float(fit[0]) + min(over) * 0.6
        right = Vector((1, slope[0], 0)).normalized()
        out = right.cross(Vector((0, slope[1], 1))).normalized()
        if out.y > 0:
            out = -out
        up = out.cross(right).normalized()
        if up.z < 0:
            up = -up
        return Vector((x, front, z)), right, up, out

    def paint(self, box, brush):
        """Draw on the model's own picture, as if through the front view. `brush(across, down)` gives a
        colour name and how much it covers; `box` is left, top, right and bottom of what it touches."""
        self.brushes.append((box, brush))

    # --- solids ---------------------------------------------------------------

    def keep(self, made, colour, matrix):
        vertices = [part for part in made["verts"]]
        for vertex in vertices:
            vertex.co = matrix @ vertex.co
        for face in {face for vertex in vertices for face in vertex.link_faces}:
            face[self.colour] = ORDER.index(colour)
            face.smooth = True
            if matrix.to_3x3().determinant() < 0:
                face.normal_flip()

    def ball(self, middle, sizes, colour, axes=None, fine=(12, 7)):
        axes = axes or (Vector((1, 0, 0)), Vector((0, 0, 1)), Vector((0, -1, 0)))
        matrix = Matrix((axes[0] * sizes[0], axes[1] * sizes[1], axes[2] * sizes[2])).transposed().to_4x4()
        matrix.translation = middle
        made = bmesh.ops.create_uvsphere(self.mesh, u_segments=fine[0], v_segments=fine[1], radius=1.0)
        self.keep(made, colour, matrix)

    def tube(self, path, thick, colour, around=7):
        """A round bar along points; `thick` is one radius or one for every point."""
        count = len(path)
        thick = thick if isinstance(thick, (list, tuple)) else [thick] * count
        rings = []
        side = None
        for index, point in enumerate(path):
            ahead = (path[min(index + 1, count - 1)] - path[max(index - 1, 0)]).normalized()
            if side is None:
                side = ahead.orthogonal().normalized()
            side = (side - ahead * side.dot(ahead)).normalized()
            other = ahead.cross(side)
            rings.append([self.mesh.verts.new(point + (side * math.cos(turn) + other * math.sin(turn))
                                              * thick[index])
                          for turn in (math.tau * step / around for step in range(around))])
        faces = [rings[0][::-1], rings[-1]]
        for low, high in zip(rings, rings[1:]):
            for step in range(around):
                after = (step + 1) % around
                faces.append([low[step], low[after], high[after], high[step]])
        for corner in faces:
            face = self.mesh.faces.new(corner)
            face[self.colour] = ORDER.index(colour)
            face.smooth = True

    def ring(self, middle, right, up, wide, high, thick, colour, steps=16):
        path = [middle + right * (math.cos(turn) * wide) + up * (math.sin(turn) * high)
                for turn in (math.tau * step / steps for step in range(steps + 1))]
        self.tube(path, thick, colour, 6)

    def drum(self, middle, up, low, high, tall, colour, steps=18):
        """A cylinder or cone, closed at both ends."""
        made = bmesh.ops.create_cone(self.mesh, cap_ends=True, segments=steps, radius1=low,
                                     radius2=high, depth=tall)
        matrix = Vector((0, 0, 1)).rotation_difference(up).to_matrix().to_4x4()
        matrix.translation = middle
        self.keep(made, colour, matrix)

    def box(self, middle, axes, sizes, colour):
        made = bmesh.ops.create_cube(self.mesh, size=1.0)
        matrix = Matrix([axis * size for axis, size in zip(axes, sizes)]).transposed().to_4x4()
        matrix.translation = middle
        self.keep(made, colour, matrix)

    # --- parts of a face ------------------------------------------------------

    def grin(self, across, down, wide, high, teeth="", tongue=True, out_tongue=0.0):
        """An open laughing mouth. `teeth`: `two` buck teeth, `gap` with one missing, `fang`, `row`."""
        middle, right, up, out = self.seat(across, down, wide, high)
        w, h = wide * self.side, high * self.side
        flat = min(w, h) * 0.3
        made = bmesh.ops.create_uvsphere(self.mesh, u_segments=16, v_segments=8, radius=1.0)
        for vertex in made["verts"]:
            vertex.co.y = min(vertex.co.y, 0.12 + 0.18 * vertex.co.x ** 2)
        matrix = Matrix((right * w, up * h, out * flat)).transposed().to_4x4()
        matrix.translation = middle
        self.keep(made, "mouth", matrix)
        axes = (right, up, out)
        if tongue:
            self.ball(middle - up * h * 0.62 + out * flat * 0.55, (w * 0.55, h * 0.34, flat * 0.6), "pink", axes,
                      (10, 5))
        if out_tongue:
            long = out_tongue * self.side
            self.ball(middle - up * (h * 0.6 + long * 0.5) + out * flat * 1.15,
                      (w * 0.42, long * 0.75, flat * 0.7), "pink", axes, (10, 6))
        size = w * 0.24
        spots = {"two": (-0.27, 0.27), "gap": (-0.62, -0.14), "fang": (-0.5,), "fangs": (-0.55, 0.55),
                 "row": (-0.66, -0.22, 0.22, 0.66), "one": (0.12,)}.get(teeth, ())
        for spot in spots:
            top = middle + right * spot * w + up * h * 0.02 + out * flat * 0.95
            if "fang" in teeth:
                self.drum(top - up * h * 0.16, -up, size * 0.62, 0.001, h * 0.62, "white", 7)
            else:
                self.box(top - up * h * 0.1, axes, (size * 1.7, h * 0.5, flat * 0.5), "white")

    def smirk(self, across, down, wide, colour="ink", cat=False, bend=0.35):
        """A mouth that is one line, or the two bows of a cat."""
        middle, right, up, out = self.seat(across, down, wide, wide * 0.5)
        w = wide * self.side
        thick = self.side * 0.009
        bows = ((-0.5, 0.5), (0.5, 0.5)) if cat else ((0.0, 1.0),)
        for shift, part in bows:
            path = [middle + right * ((shift + step * part) * w) + out * thick * 0.6
                    - up * (w * bend * part * (1 - step * step)) for step in (-1, -0.6, -0.2, 0.2, 0.6, 1)]
            self.tube(path, thick, colour, 5)

    def blush(self, across, down, wide, colour="pink"):
        middle, right, up, out = self.seat(across, down, wide, wide * 0.7)
        w = wide * self.side
        self.ball(middle, (w, w * 0.72, w * 0.22), colour, (right, up, out), (10, 5))

    def spring(self, foot, up, tall, wide, thick, colour, turns=3, bend=Vector((0, 0, 0))):
        """A coil standing on `foot`. Gives back where it ends."""
        right = up.orthogonal().normalized()
        other = up.cross(right)
        steps = turns * 8
        path = [foot + up * (tall * step / steps) + bend * (step / steps) ** 2
                + (right * math.cos(math.tau * step / 8) + other * math.sin(math.tau * step / 8)) * wide
                for step in range(steps + 1)]
        self.tube(path, thick, colour, 5)
        return path[-1]

    def star(self, middle, right, up, size, colour, points=5, inner=0.48, deep=0.3):
        out = right.cross(up).normalized()
        corners = []
        for step in range(points * 2):
            turn = math.tau * step / (points * 2)
            reach = size if step % 2 == 0 else size * inner
            corners.append(middle + right * math.sin(turn) * reach + up * math.cos(turn) * reach)
        rim = [self.mesh.verts.new(corner) for corner in corners]
        for sign in (1, -1):
            tip = self.mesh.verts.new(middle + out * size * deep * sign)
            for step in range(len(rim)):
                pair = [rim[step], rim[(step + 1) % len(rim)]]
                face = self.mesh.faces.new([tip] + (pair[::-1] if sign > 0 else pair))
                face[self.colour] = ORDER.index(colour)


# --- the picture --------------------------------------------------------------------


def add_strip(image):
    """Squeeze the picture upwards and lay the plain colours under it. Gives the strip's height."""
    wide, tall = image.size
    strip = max(tall // 16, 32)
    image.scale(wide, tall - strip)
    painted = numpy.empty(wide * (tall - strip) * 4, dtype=numpy.float32)
    image.pixels.foreach_get(painted)
    whole = numpy.ones((tall, wide, 4), dtype=numpy.float32)
    whole[strip:] = painted.reshape(tall - strip, wide, 4)
    step = wide / len(ORDER)
    for index, name in enumerate(ORDER):
        whole[:strip, round(index * step):round((index + 1) * step), :3] = COLOURS[name]
    image.scale(wide, tall)
    image.pixels.foreach_set(whole.ravel())
    image.update()
    image.pack()
    return strip / tall


def draw(thing, view, image, fine=1400):
    """Carry the strokes of the brushes over to the picture that is wrapped round the model."""
    if not view.brushes and not view.warmth:
        return
    wide, tall = image.size
    pixels = numpy.empty(wide * tall * 4, dtype=numpy.float32)
    image.pixels.foreach_get(pixels)
    pixels = pixels.reshape(tall, wide, 4)
    red, green, blue = (pixels[..., index].copy() for index in range(3))
    # Pale skin turns lilac in the blue light of the night. Silver hair is the same lilac.
    skin = numpy.clip((red - blue - 0.05) * 14, 0, 1) * numpy.clip((red - 0.72) * 8, 0, 1) \
        * numpy.clip((0.36 - (red - blue)) * 10, 0, 1) * numpy.clip((red - green - 0.015) * 40, 0, 1)
    pixels[..., :3] *= 1 + skin[..., None] * view.warmth * (numpy.array((1.06, 0.95, 0.84)) - 1)
    if view.hair:
        grey = numpy.clip((0.13 - (numpy.maximum(numpy.maximum(red, green), blue)
                                   - numpy.minimum(numpy.minimum(red, green), blue))) * 20, 0, 1) \
            * numpy.clip((blue - red + 0.03) * 40, 0, 1)
        pixels[..., :3] *= 1 + grey[..., None] * (numpy.array(view.hair) - 1)
    uv = thing.data.uv_layers.active.data
    done = {}
    for (left, top, right, bottom), brush in view.brushes:
        for row in range(int(top * fine), int(bottom * fine)):
            for column in range(int(left * fine), int(right * fine)):
                colour, cover = brush(column / fine, row / fine)
                if cover <= 0.0:
                    continue
                x, z = view.place(column / fine, row / fine)
                hit, _, index, _ = view.tree.ray_cast(Vector((x, -10.0, z)), Vector((0, 1, 0)))
                if hit is None:
                    continue
                loops = thing.data.polygons[index].loop_indices[:3]
                corners = [view.points[thing.data.loops[loop].vertex_index] for loop in loops]
                shares = barycentric_transform(hit, *corners, *(Vector((*uv[loop].uv, 0)) for loop in loops))
                spot = (min(int(shares.y * tall), tall - 1), min(int(shares.x * wide), wide - 1))
                if cover > done.get(spot, (0.0, ""))[0]:
                    done[spot] = (cover, colour)
    for spot, (cover, colour) in done.items():
        pixels[spot][:3] += (numpy.array(COLOURS[colour]) - pixels[spot][:3]) * cover
    image.pixels.foreach_set(pixels.ravel())
    image.update()


def put_on(thing, view, image):
    """Join what the view holds to the model. Each solid follows the bones of the face under it."""
    draw(thing, view, image)
    part = add_strip(image)
    for loop in thing.data.uv_layers.active.data:
        loop.uv.y = part + min(max(loop.uv.y, 0.0), 1.0) * (1 - part)
    back = thing.matrix_world.inverted() @ view.turn.inverted().to_4x4()
    bmesh.ops.recalc_face_normals(view.mesh, faces=view.mesh.faces)
    colours = [face[view.colour] for face in view.mesh.faces]
    middles = [vertex.co.copy() for vertex in view.mesh.verts]
    for vertex in view.mesh.verts:
        vertex.co = back @ vertex.co
    if back.to_3x3().determinant() < 0:
        bmesh.ops.reverse_faces(view.mesh, faces=view.mesh.faces)
    mesh = bpy.data.meshes.new("Charm")
    view.mesh.to_mesh(mesh)
    view.mesh.free()
    layer = mesh.uv_layers.new(name=thing.data.uv_layers.active.name)
    for face, colour in zip(mesh.polygons, colours):
        for loop in face.loop_indices:
            layer.data[loop].uv = ((colour + 0.5) / len(ORDER), part * 0.5)
    mesh.materials.append(thing.data.materials[0])
    charm = bpy.data.objects.new("Charm", mesh)
    bpy.context.collection.objects.link(charm)
    charm.matrix_world = thing.matrix_world.copy()
    heads = [group for group in thing.vertex_groups if group.name.split(":")[-1] in ("Head", "Neck")]
    if heads:
        name = max(heads, key=lambda group: sum(
            each.weight for vertex in thing.data.vertices for each in vertex.groups
            if each.group == group.index)).name
        charm.vertex_groups.new(name=name).add(range(len(middles)), 1.0, "REPLACE")
    bpy.ops.object.select_all(action="DESELECT")
    charm.select_set(True)
    thing.select_set(True)
    bpy.context.view_layer.objects.active = thing
    bpy.ops.object.join()


def big_parts(thing, rig, head=1.2, hand=1.22, foot=1.28):
    """Larger head, hands and shoes, grown about their own joints so that every clip still fits."""
    world, back = thing.matrix_world, thing.matrix_world.inverted()
    joint = {bone.name.split(":")[-1]: rig.matrix_world @ bone.head_local for bone in rig.data.bones}
    names = {group.index: group.name.split(":")[-1] for group in thing.vertex_groups}
    neck = joint["Neck"]
    kinds = [(("Head", "HeadTop_End", "Neck"), neck, head)]
    for side in ("Left", "Right"):
        kinds.append(((side + "Hand",), joint[side + "Hand"], hand))
        kinds.append(((side + "Foot", side + "ToeBase"), joint[side + "Foot"], foot))
    for vertex in thing.data.vertices:
        at = world @ vertex.co
        moved = at.copy()
        for parts, pivot, scale in kinds:
            pull = min(1.0, sum(each.weight for each in vertex.groups
                                if names[each.group].startswith(parts)))
            if pull <= 0.0:
                continue
            step = (at - pivot) * (scale - 1.0) * pull
            if "Foot" in parts[0]:
                step.z = at.z * 0.12 * pull
            moved += step
        vertex.co = back @ moved


def view_of(thing, bottom=0.0, yaw=0.0):
    """The square front picture of a model, from `bottom` of its height upwards, as the measuring
    pictures were taken."""
    world = thing.matrix_world
    points = [world @ vertex.co for vertex in thing.data.vertices]
    turn = Matrix.Rotation(yaw, 3, "Z")
    seen = [turn @ point for point in points]
    low = [min(point[axis] for point in seen) for axis in range(3)]
    high = [max(point[axis] for point in seen) for axis in range(3)]
    foot = low[2] + (high[2] - low[2]) * bottom
    side = (high[2] - foot) * 1.05 if bottom else max(high[0] - low[0], high[2] - low[2]) * 1.04
    centre = ((low[0] + high[0]) / 2, (foot + high[2]) / 2)
    return View(points, [tuple(face.vertices) for face in thing.data.polygons], centre, side, yaw)
