"""Grow the trees, bushes and grass of the 3D stage. Runs inside Blender:

    blender -b --factory-startup -P apps/game/tools/stage/plants.py -- apps/game/assets/custom/models/plants

A crown is a dark core with leaf cards standing round it; the cards take the light as if the
crown were one soft ball. Vertex colour: red 1 for leaves and 0 for wood, green a dice roll per
card, blue the height inside the plant. The game gives each place its own colours.
"""

import math
import random
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector, noise

OUT = sys.argv[sys.argv.index("--") + 1]
ROUND, NEEDLE, BLADE, BLOSSOM = range(4)


class Plant:
    def __init__(self, seed):
        self.rng = random.Random(seed)
        self.bm = bmesh.new()
        self.colour = self.bm.loops.layers.float_color.new("Color")
        self.uv = self.bm.loops.layers.uv.new("UVMap")
        self.normals = {}

    def card(self, at, out, size, cell, height, normal=None, roll=None, tall=1.0, root=False):
        """One leaf picture. `out` is where it faces, `normal` how it takes the light."""
        out = out.normalized()
        side = out.cross(Vector((0, 0, 1)))
        side = side.normalized() if side.length > 0.01 else Vector((1, 0, 0))
        up = side.cross(out).normalized()
        roll = self.rng.uniform(-0.7, 0.7) if roll is None else roll
        turn = Matrix.Rotation(roll, 3, out)
        side, up = turn @ side, turn @ up
        low = 0.0 if root else -0.5
        corners = [(-0.5, low), (0.5, low), (0.5, low + 1.0), (-0.5, low + 1.0)]
        dice = self.rng.random()
        verts = []
        for x, y in corners:
            vert = self.bm.verts.new(at + side * x * size + up * y * size * tall)
            self.normals[vert] = (normal or out).normalized()
            verts.append(vert)
        face = self.bm.faces.new(verts)
        u0, v0 = (cell % 2) * 0.5, 0.5 - (cell // 2) * 0.5
        for loop, (x, y) in zip(face.loops, corners):
            loop[self.uv].uv = (u0 + (x + 0.5) * 0.5, v0 + (y - low) * 0.5)
            loop[self.colour] = (1, dice, max(0, min(1, height + (y - low - 0.5) * 0.12)), 1)

    def solid(self, verts, leaf, low, high, middle=None):
        faces = {face for vert in verts for face in vert.link_faces}
        for vert in verts:
            self.normals[vert] = (vert.co - middle).normalized() if middle else None
        for face in faces:
            face.smooth = True
            for loop in face.loops:
                t = (loop.vert.co.z - low) / max(high - low, 0.01)
                loop[self.colour] = (leaf, 0.5, max(0, min(1, t)), 0)
                loop[self.uv].uv = (0.25, 0.75)

    def trunk(self, height, base, top, lean=(0.0, 0.0), roots=4):
        parts = [((0, 0, 0), base, top, height, lean)]
        for index in range(roots):
            turn = math.tau * index / roots + self.rng.uniform(-0.3, 0.3)
            parts.append(((math.cos(turn) * base * 0.8, math.sin(turn) * base * 0.8, -0.03),
                          base * 0.5, base * 0.12, height * 0.3, (-math.cos(turn) * base * 0.5,
                                                                -math.sin(turn) * base * 0.5)))
        for at, r1, r2, h, tilt in parts:
            verts = bmesh.ops.create_cone(self.bm, cap_ends=False, segments=7, radius1=r1,
                                          radius2=r2, depth=h)["verts"]
            for vert in verts:
                t = vert.co.z / h + 0.5
                vert.co += Vector((at[0] + tilt[0] * t, at[1] + tilt[1] * t, at[2] + h / 2))
            self.solid(verts, 0, 0, height)

    def crown(self, balls, cards, size, cell, low, high):
        """`balls` are (middle, radius); the cards are shared out by area."""
        area = sum(radius ** 2 for _, radius in balls)
        heart = sum((m * r for m, r in balls), Vector()) / sum(r for _, r in balls)
        for middle, radius in balls:
            verts = bmesh.ops.create_icosphere(self.bm, subdivisions=1, radius=radius * 0.8)["verts"]
            for vert in verts:
                vert.co = vert.co * (1 + 0.2 * noise.noise(vert.co * 3)) + middle
            self.solid(verts, 0.75, low - 0.4, high + 0.5, middle)
            count = max(6, round(cards * radius ** 2 / area))
            for index in range(count):
                # Evenly round the ball, but few underneath: nobody sees them from above.
                z = 1.0 - 1.72 * (index + 0.5) / count
                turn = index * 2.39996 + self.rng.uniform(-0.25, 0.25)
                flat = math.sqrt(max(0, 1 - z * z))
                out = Vector((math.cos(turn) * flat, math.sin(turn) * flat, z))
                at = middle + out * radius * self.rng.uniform(0.84, 1.02)
                if any(other is not middle and (at - other).length < reach * 0.72
                       for other, reach in balls):
                    continue
                light = (out * 0.55 + (at - heart).normalized() * 0.8).normalized()
                facing = (out + Vector((0, 0, 0.35)) + Vector([self.rng.uniform(-0.35, 0.35)
                                                              for _ in range(3)]))
                self.card(at, facing, size * self.rng.uniform(0.85, 1.2), cell,
                          (at.z - low) / (high - low), light, self.rng.uniform(0, math.tau))

    def save(self, name):
        mesh = bpy.data.meshes.new(name)
        self.bm.verts.index_update()
        wanted = {vert.index: normal for vert, normal in self.normals.items() if vert.is_valid}
        self.bm.to_mesh(mesh)
        self.bm.free()
        for polygon in mesh.polygons:
            polygon.use_smooth = True
        plain = [tuple(vert.normal) for vert in mesh.vertices]
        mesh.normals_split_custom_set_from_vertices(
            [tuple(wanted[i]) if wanted.get(i) else plain[i] for i in range(len(plain))])
        for old in list(bpy.context.scene.collection.objects):
            bpy.data.objects.remove(old)
        thing = bpy.data.objects.new(name, mesh)
        mesh.materials.append(MATERIAL)
        bpy.context.scene.collection.objects.link(thing)
        bpy.ops.object.select_all(action="SELECT")
        bpy.ops.export_scene.gltf(
            filepath=f"{OUT}/{name}.glb", use_selection=True, export_vertex_color="ACTIVE",
            export_all_vertex_colors=True, export_animations=False)
        print("OK", name, sum(len(p.vertices) - 2 for p in mesh.polygons), "triangles")


bpy.ops.wm.read_factory_settings(use_empty=True)
MATERIAL = bpy.data.materials.new("plant")
MATERIAL.use_nodes = True
_nodes = MATERIAL.node_tree
_paint = _nodes.nodes.new("ShaderNodeVertexColor")
_paint.layer_name = "Color"
_nodes.links.new(_paint.outputs["Color"], _nodes.nodes["Principled BSDF"].inputs["Base Color"])

# Broad crowns of a few balls. The first is an oak, the second taller, the third leans.
for index, (height, spread, lift) in enumerate(((1.15, 0.62, 0.42), (1.5, 0.52, 0.62), (1.2, 0.66, 0.36))):
    plant = Plant(index + 3)
    lean = Vector((plant.rng.uniform(-0.18, 0.18), plant.rng.uniform(-0.1, 0.1), 0))
    plant.trunk(height, 0.2, 0.11, lean)
    top = Vector((lean.x, lean.y, height + 0.42))
    balls = [(top, 0.78)]
    for side in range(5):
        turn = math.tau * side / 5 + index
        balls.append((top + Vector((math.cos(turn) * spread, math.sin(turn) * spread,
                                    plant.rng.uniform(-0.3, 0.02))), plant.rng.uniform(0.44, 0.56)))
    balls.append((top + Vector((0.08, -0.05, lift)), 0.5))
    plant.crown(balls, 100, 0.62, ROUND, height - 0.2, height + 1.35)
    plant.save(f"tree{index}")

# Firs: skirts of hanging needles, wide at the foot.
for index, (skirts, reach) in enumerate(((5, 0.86), (6, 0.74))):
    plant = Plant(index + 21)
    height = 2.35 + 0.4 * index
    plant.trunk(0.7, 0.15, 0.1, roots=3)
    for skirt in range(skirts):
        t = skirt / (skirts - 1)
        z = 0.62 + (height - 0.95) * t
        radius = reach * (1 - t) ** 0.85 + 0.12
        verts = bmesh.ops.create_cone(plant.bm, cap_ends=False, segments=8, radius1=radius * 0.78,
                                      radius2=0.03, depth=0.62)["verts"]
        for vert in verts:
            vert.co.z += z + 0.12
        plant.solid(verts, 0.75, 0.0, height + 0.9, Vector((0, 0, z - 0.3)))
        count = max(5, round(12 * (1 - t * 0.6)))
        for card in range(count):
            turn = math.tau * (card + 0.5 * (skirt % 2)) / count + plant.rng.uniform(-0.12, 0.12)
            out = Vector((math.cos(turn), math.sin(turn), 0))
            size = 0.62 * (1 - 0.4 * t) * plant.rng.uniform(0.92, 1.12)
            at = Vector((0, 0, z + 0.1)) + out * radius * 0.62
            plant.card(at, out + Vector((0, 0, 0.62)), size, NEEDLE, (z - 0.2) / height,
                       out + Vector((0, 0, 0.75)), plant.rng.uniform(-0.15, 0.15), 1.15)
    plant.card(Vector((0, 0, height)), Vector((0, -1, 0.3)), 0.4, NEEDLE, 1.0, Vector((0, 0, 1)), 0.0)
    plant.card(Vector((0, 0, height)), Vector((1, 0, 0.3)), 0.4, NEEDLE, 1.0, Vector((0, 0, 1)), 0.0)
    plant.save(f"pine{index}")

for name, cell in (("bush", ROUND), ("bloom", BLOSSOM)):
    plant = Plant(40)
    balls = [(Vector((0, 0, 0.3)), 0.36)]
    for side in range(4):
        turn = math.tau * side / 4 + 0.5
        balls.append((Vector((math.cos(turn) * 0.27, math.sin(turn) * 0.27, 0.2)), 0.25))
    plant.crown(balls, 34, 0.4, cell, 0.0, 0.72)
    plant.save(name)

plant = Plant(50)
for blade in range(3):
    turn = math.pi * blade / 3 + 0.3
    out = Vector((math.cos(turn), math.sin(turn), 0.0))
    plant.card(Vector((0, 0, -0.02)), out, 0.52, BLADE, 0.5, Vector((0, 0, 1)), 0.0, 0.8, True)
plant.save("grass")
