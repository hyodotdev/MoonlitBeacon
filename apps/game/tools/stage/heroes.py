"""Put a hero's weapon into the hero's hand and write both as one GLB. Runs inside Blender:

    blender -b --factory-startup -P apps/game/tools/stage/heroes.py -- <rigged folder> <weapon folder> <out folder> <hero>

The rigged folder holds the seven characters with all their clips in one FBX; the weapon folder
is where `props.py` wrote `w_*.glb`. The weapon hangs on the bone of the right hand, so hand and
weapon are one body in every clip.
"""

import glob
import os
import sys

import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import jokes  # noqa: E402 (Blender does not look beside the script by itself)

# Hero: (word of the source name, weapon length, grip along the weapon from -.5 to .5,
#        height of the grip, kind of weapon).
HEROES = {
    "warden": ("Lantern_Keeper", 0.80, -0.36, 0.0, "blade"),
    "dancer": ("Kimono", 0.72, -0.34, 0.0, "blade"),
    "eclipse": ("Sun_Mage", 1.55, -0.12, -0.09, "scythe"),
    "keeper": ("Gogglebeard", 0.95, -0.36, -0.10, "gun"),
    "knight": ("Moon_Knight", 0.85, -0.34, -0.17, "gun"),
    "sage": ("Jade_Star", 1.25, -0.24, -0.05, "gun"),
    "lumi": ("Maiden", 0, 0, 0, ""),
}
CLIPS = {
    "Charged_Slash": "attack",
    "Charged_Upward_Slash": "attack2",
    "Right_Hand_Sword_Slash": "attack",
    "Left_Slash": "attack2",
    "Thrust_Slash": "attack2",
    "Side_Shot": "attack",
    "Run_and_Shoot": "attack_run",
    "Agree_Gesture": "talk",
    "Dead": "dead",
    "Hit_Reaction": "hit",
    "Idle": "idle",
    "Running": "run",
    "Walking": "walk",
}
# Only these frames of a clip are of use.
CUTS = {"idle": (1, 20), "hit": (1, 18), "attack2": (1, 70)}
# These clips stay on the spot by themselves; from the others the drift is taken out.
STEADY = ("dead", "attack", "attack2", "idle", "run", "walk", "talk")
BONE = "mixamorig:"


def paint(thing, image, name):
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


def read(path, hero):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=path)
    rig = next(thing for thing in bpy.data.objects if thing.type == "ARMATURE")
    body = next(thing for thing in bpy.data.objects if thing.type == "MESH")
    for thing in list(bpy.data.objects):
        if thing not in (rig, body):
            bpy.data.objects.remove(thing)
    image = bpy.data.images.load(path[:-4] + ".png")
    image.scale(1024, 1024)
    paint(body, image, hero)
    body.name, rig.name = "Body", "Rig"
    for action in list(bpy.data.actions):
        clip = action.name.split("|")[1] if "|" in action.name else action.name
        action.name = next((ours for theirs, ours in CLIPS.items()
                            if theirs.lower() == clip.lower()), clip)
    return rig


def arm(rig, path, length, grip, height, kind):
    """Lay the grip into the right palm, the weapon pointing where the arm or the body does."""
    bpy.ops.import_scene.gltf(filepath=path)
    weapon = next(thing for thing in bpy.context.selected_objects if thing.type == "MESH")
    placed = weapon.matrix_world.copy()
    weapon.parent = None
    weapon.data.transform(placed)
    weapon.matrix_world = Matrix()
    weapon.name = "Weapon"
    bones, world = rig.data.bones, rig.matrix_world
    hand = bones[BONE + "RightHand"]
    finger = bones.get(BONE + "RightHandMiddle1")
    wrist = world @ hand.head_local
    tip = world @ (finger.head_local if finger else hand.tail_local)
    along = (tip - world @ bones[BONE + "RightForeArm"].head_local).normalized()
    ahead = Vector((0, -1, 0))
    across = (ahead - along * ahead.dot(along)).normalized()
    x, z = (along, across) if kind == "gun" else (across, along)
    turned = Matrix((x, z.cross(x), z)).transposed().to_4x4()
    weapon.data.transform(Matrix.Scale(length, 4) @ Matrix.Translation((-grip, 0, -height)))
    weapon.parent = rig
    weapon.parent_type = "BONE"
    weapon.parent_bone = hand.name
    bpy.context.view_layer.update()
    weapon.matrix_world = Matrix.Translation(wrist.lerp(tip, 0.85)) @ turned


def cut(action):
    frames = CUTS.get(action.name, tuple(int(frame) for frame in action.frame_range))
    action.use_frame_range = True
    action.frame_start, action.frame_end = frames
    if action.name in STEADY:
        return
    for curve in action.layers[0].strips[0].channelbags[0].fcurves:
        if curve.data_path != f'pose.bones["{BONE}Hips"].location':
            continue
        keys = curve.keyframe_points
        first, last = keys[0].co.x, keys[-1].co.x
        drift = (keys[-1].co.y - keys[0].co.y) / max(1, last - first)
        for key in keys:
            back = drift * (key.co.x - first)
            key.co.y -= back
            key.handle_left.y -= back
            key.handle_right.y -= back


def main():
    source, weapons, out, hero = sys.argv[sys.argv.index("--") + 1:]
    word, length, grip, height, kind = HEROES[hero]
    path = next(path for path in glob.glob(source + "/*/*All_animation.fbx") if word in path)
    rig = read(path, hero)
    rig.data.pose_position = "REST"
    bpy.context.view_layer.update()
    body = bpy.data.objects["Body"]
    jokes.tell("hero_" + hero, body, next(node.image for node in body.data.materials[0].node_tree.nodes
                                          if node.type == "TEX_IMAGE"), rig)
    if length:
        arm(rig, f"{weapons}/w_{hero}.glb", length, grip, height, kind)
    rig.data.pose_position = "POSE"
    for action in bpy.data.actions:
        cut(action)
    bpy.ops.object.select_all(action="SELECT")
    target = f"{out}/hero_{hero}.glb"
    bpy.ops.export_scene.gltf(filepath=target, use_selection=True, export_image_format="JPEG",
                              export_jpeg_quality=90, export_animation_mode="ACTIONS",
                              export_frame_range=False, export_force_sampling=True,
                              export_optimize_animation_size=True)
    print("OK", hero, os.path.getsize(target) // 1024, "KB")


main()
