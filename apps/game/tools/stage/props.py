"""Turn the downloaded still models into light GLB files. Runs inside Blender:

    blender -b --factory-startup -P apps/game/tools/stage/props.py -- <source folder> <out folder> [part parts [names]]

The source folder holds one folder per model with `*_texture.fbx` and its picture beside it. Every
model comes out standing on the ground (a weapon: centred), its longest side 1 long, with one
picture and no more triangles than the table says. `part parts` lets several Blenders share the
work, and `names` (`mob_wisp,guard_camp`) makes only those. Spirits and guardians get their joke here
(`jokes.py`). `split_glb.py` then sorts the result into the game.
"""

import glob
import math
import os
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import jokes  # noqa: E402 (Blender does not look beside the script by itself)

# A word of the source name: (name here, triangles, picture size).
MODELS = {
    "Crimson_Wolf_Cub": ("mob_stalker", 2200, 512),
    "Moonshade_Sprite": ("mob_sprite", 2000, 512),
    "Ember_Imp": ("mob_ember", 1900, 512),
    "Frost_Wraith": ("mob_wraith", 2000, 512),
    "Moonlit_Bat": ("mob_swarm", 1400, 256),
    "Moonlit_Moth_": ("mob_weaver", 2000, 512),
    "Azure_Wisp": ("mob_wisp", 1500, 256),
    "Lanternshell_Tortoise": ("guard_camp", 1800, 1024),
    "Moonlit_Mothling": ("guard_field", 5000, 1024),
    "Lantern_Antler_Fawn": ("guard_forest", 5000, 1024),
    "Scarfy_the_Snow_Owl": ("guard_frost", 2600, 1024),
    "Mushroom_Grove_Frog": ("guard_marsh", 5000, 1024),
    "Moonlit_Moss_Golem": ("guard_ruins", 5400, 1024),
    "Arcane_Blunderbuss": ("w_knight", 1500, 256),
    "Lantern_Blunderbuss": ("w_keeper", 2000, 256),
    "Crimson_Moon_Scythe": ("w_eclipse", 1800, 256),
    "Moonlit_Amethyst_Dagger": ("w_dancer", 1400, 256),
    "Crescentblade": ("w_warden", 1400, 256),
    "Emerald_Starshot": ("w_sage", 1800, 256),
    "Moonstone_Arch": ("arch_gate", 800, 512),
    "Ivybound_Ruins": ("arch", 2500, 512),
    "Moonmoss_Hare": ("statue", 2000, 512),
    "Glowing_Teal": ("mushroom", 1600, 512),
    "Lantern_Scarecrow": ("scarecrow", 2500, 512),
    "Moonlit_Ruin_": ("shrine", 4000, 512),
    "Fisherman": ("hut", 4500, 512),
    "Chompy": ("mimic", 2600, 512),
    "Moonlit_Altar": ("altar", 2200, 512),
    "Ashen_Altar": ("beacon", 2500, 512),
    "Ember_Bunny": ("rabbit", 2200, 512),
    "Potion_Cart": ("cart", 3000, 512),
    "Windmill": ("windmill", 4500, 512),
    "Wishing_Well": ("well", 3000, 512),
    "Snowfall_Lodge": ("inn", 5000, 1024),
    "Carnival_Tent": ("tent", 3500, 512),
    "Moonlit_Treasure": ("chest", 2000, 512),
    "Wanderlight": ("caravan", 4400, 512),
    "Whispering_Oak": ("house_tree", 1900, 512),
    "AI_model_": ("lantern_stone", 1800, 512),
}


def triangles(mesh):
    return sum(len(face.vertices) - 2 for face in mesh.polygons)


def read(path):
    """The whole model as one mesh with nothing left to apply."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=path)
    meshes = [thing for thing in bpy.data.objects if thing.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for thing in meshes:
        thing.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    if len(meshes) > 1:
        bpy.ops.object.join()
    whole = bpy.context.view_layer.objects.active
    bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    return whole


def thin_out(thing, wanted):
    have = triangles(thing.data)
    if have <= wanted * 1.05:
        return
    # The seams of the picture split the points; weld them first or the reduction tears holes.
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.remove_doubles(threshold=1e-5)
    bpy.ops.object.mode_set(mode="OBJECT")
    fewer = thing.modifiers.new("fewer", "DECIMATE")
    fewer.ratio = wanted / have
    fewer.use_collapse_triangulate = True
    bpy.ops.object.modifier_apply(modifier="fewer")


def stand(thing, centred):
    points = [vertex.co for vertex in thing.data.vertices]
    low = [min(point[axis] for point in points) for axis in range(3)]
    high = [max(point[axis] for point in points) for axis in range(3)]
    scale = 1 / max(high[axis] - low[axis] for axis in range(3))
    foot = low[2] + (high[2] - low[2]) * (0.5 if centred else 0.0)
    middle = Vector(((low[0] + high[0]) / 2, (low[1] + high[1]) / 2, foot))
    for vertex in thing.data.vertices:
        vertex.co = (vertex.co - middle) * scale
    for face in thing.data.polygons:
        face.use_smooth = True


def paint(thing, picture, size, name):
    image = bpy.data.images.load(picture)
    image.scale(size, size)
    thing.data.materials.clear()
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    tree = material.node_tree
    surface = tree.nodes["Principled BSDF"]
    texture = tree.nodes.new("ShaderNodeTexImage")
    texture.image = image
    tree.links.new(texture.outputs[0], surface.inputs["Base Color"])
    surface.inputs["Roughness"].default_value = 1
    surface.inputs["Metallic"].default_value = 0
    thing.data.materials.append(material)


def picture_of(thing):
    return next(node.image for node in thing.data.materials[0].node_tree.nodes if node.type == "TEX_IMAGE")


def main():
    given = sys.argv[sys.argv.index("--") + 1:]
    source, out = given[0], given[1]
    part, parts = (int(given[2]), int(given[3])) if len(given) > 3 else (0, 1)
    only = given[4].split(",") if len(given) > 4 else []
    for index, path in enumerate(sorted(glob.glob(source + "/*/*_texture.fbx"))):
        if index % parts != part:
            continue
        found = [entry for word, entry in MODELS.items() if word in path]
        if not found:
            print("SKIP", os.path.basename(path))
            continue
        name, wanted, size = found[0]
        if only and name not in only:
            continue
        thing = read(path)
        thin_out(thing, wanted)
        stand(thing, name.startswith("w_"))
        paint(thing, path[:-4] + ".png", size, name)
        jokes.tell(name, thing, picture_of(thing))
        thing.name = thing.data.name = name
        bpy.ops.object.select_all(action="DESELECT")
        thing.select_set(True)
        target = f"{out}/{name}.glb"
        bpy.ops.export_scene.gltf(filepath=target, use_selection=True, export_image_format="JPEG",
                                  export_jpeg_quality=88, export_animations=False)
        print("OK", name, triangles(thing.data), "triangles", math.ceil(os.path.getsize(target) / 1024), "KB")


main()
