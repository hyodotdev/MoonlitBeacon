"""The one joke of every figure, laid on with the solids of `charm.py`.

Numbers are read off the front view of the untouched model: across, down, 0 to 1.
"""

import math

from mathutils import Vector

import charm

UP, RIGHT, OUT = Vector((0, 0, 1)), Vector((1, 0, 0)), Vector((0, -1, 0))


def top_of(view, across, down, back=0.0):
    """A point of the surface seen from above, `back` behind the front of the face."""
    x, z = view.place(across, down)
    y = view.depth(x, z) + back * view.side
    hit = view.tree.ray_cast(Vector((x, y, 10.0)), Vector((0, 0, -1)))[0]
    return hit or Vector((x, y, z))


# --- the six heroes -------------------------------------------------------------


def warden(view):
    """An eager beginner: a gap in the teeth, a plaster on the nose, one hair that will not lie down."""
    s = view.side
    middle, right, up, out = view.seat(0.5, 0.645, 0.04, 0.02)
    view.box(middle + out * 0.012 * s, (right, up, out), (0.085 * s, 0.032 * s, 0.022 * s), "skin")
    view.box(middle + out * 0.016 * s, (right, up, out), (0.030 * s, 0.026 * s, 0.022 * s), "white")
    view.grin(0.5, 0.715, 0.062, 0.042, "gap")
    foot = top_of(view, 0.5, 0.12, 0.13) - UP * 0.02 * s
    path = [foot + UP * z * s + OUT * y * s + RIGHT * x * s for x, y, z in (
        (0, 0, 0), (0.01, -0.03, 0.07), (0.03, -0.02, 0.14), (0.06, 0.05, 0.17), (0.075, 0.12, 0.14),
        (0.07, 0.15, 0.09))]
    view.tube(path, [n * s for n in (0.026, 0.024, 0.021, 0.018, 0.012, 0.003)], "silver", 7)


def dancer(view):
    """Never impressed: a cat's mouth and two pompoms."""
    s = view.side
    view.blush(0.27, 0.60, 0.042)
    view.blush(0.73, 0.60, 0.042)
    view.smirk(0.5, 0.605, 0.046, cat=True, bend=0.8)
    for across in (0.12, 0.88):
        x, z = view.place(across, 0.06)
        at = top_of(view, across, 0.1, 0.1)
        view.ball(Vector((x, at.y, at.z + 0.035 * s)), (0.054 * s,) * 3, "red", None, (10, 7))


def keeper(view):
    """Everything he builds almost works: two teeth and a propeller."""
    s = view.side
    view.grin(0.5, 0.665, 0.075, 0.036, "two", tongue=False)
    foot = top_of(view, 0.5, 0.06, 0.25)
    view.drum(foot + UP * 0.005 * s, UP, 0.10 * s, 0.05 * s, 0.05 * s, "steel", 12)
    view.drum(foot + UP * 0.07 * s, UP, 0.012 * s, 0.012 * s, 0.12 * s, "brown", 6)
    view.ball(foot + UP * 0.13 * s, (0.028 * s,) * 3, "red", None, (8, 5))
    for sign in (-1, 1):
        axes = (Vector((0.9, 0.43, 0.0)), Vector((-0.4, 0.85, 0.34 * sign)).normalized(), UP)
        view.ball(foot + UP * 0.125 * s + axes[0] * sign * 0.115 * s, (0.115 * s, 0.040 * s, 0.012 * s), "gold",
                  axes, (10, 5))


def knight(view):
    """Nobody has the heart to say that the helmet is a saucepan."""
    s = view.side
    view.grin(0.5, 0.655, 0.058, 0.032, "two", tongue=False)
    middle, right, up, out = view.seat(0.725, 0.60, 0.03, 0.02)
    for turn in (0.6, -0.6):
        axis = right * math.cos(turn) + up * math.sin(turn)
        view.box(middle + out * 0.008 * s, (axis, out.cross(axis), out), (0.075 * s, 0.024 * s, 0.014 * s), "white")
    tilt = Vector((0.16, 0.05, 1.0)).normalized()
    x, z = view.place(0.5, 0.17)
    seat = Vector((x, view.depth(x, z) + 0.40 * s, z + 0.02 * s))
    view.drum(seat + tilt * 0.06 * s, tilt, 0.435 * s, 0.375 * s, 0.24 * s, "steel", 20)
    side = tilt.cross(Vector((0, 1, 0))).normalized()
    front = side.cross(tilt)
    view.ring(seat - tilt * 0.055 * s, side, front, 0.44 * s, 0.44 * s, 0.022 * s, "silver", 20)
    root = seat + side * 0.40 * s + tilt * 0.10 * s
    view.tube([root, root + side * 0.17 * s + tilt * 0.03 * s, root + side * 0.38 * s + tilt * 0.075 * s],
              [0.026 * s, 0.026 * s, 0.032 * s], "brown", 8)
    view.ball(seat + tilt * 0.20 * s, (0.04 * s,) * 3, "red", None, (8, 5))


def eclipse(view):
    """Believes in the darkness within: a star on the eyepatch, one fang, two stars on springs."""
    s = view.side
    middle, right, up, out = view.seat(0.385, 0.525, 0.08, 0.08)
    view.ball(middle, (0.092 * s, 0.10 * s, 0.03 * s), "coal", (right, up, out), (14, 6))
    view.star(middle + out * 0.034 * s, right, up, 0.060 * s, "gold")
    view.tube([middle + right * x * s + up * y * s + out * d * s for x, y, d in (
        (0.06, 0.07, 0.02), (0.14, 0.12, 0.03), (0.2, 0.16, 0.01))], 0.010 * s, "coal", 5)
    view.grin(0.51, 0.655, 0.058, 0.032, "fang")
    for sign in (-1, 1):
        foot = top_of(view, 0.5 + sign * 0.12, 0.12, 0.22) - UP * 0.015 * s
        end = view.spring(foot, UP, 0.15 * s, 0.022 * s, 0.009 * s, "coal", 3, Vector((sign * 0.07 * s, -0.02 * s, 0)))
        view.star(end + UP * 0.055 * s, RIGHT, UP, 0.085 * s, "gold", deep=0.4)


def sage(view):
    """Has read every star and wears the best one."""
    s = view.side
    view.grin(0.455, 0.685, 0.034, 0.022, "")
    view.blush(0.26, 0.61, 0.036)
    view.blush(0.70, 0.61, 0.036)
    foot = top_of(view, 0.49, 0.2, 0.12)
    view.star(foot + UP * 0.05 * s, RIGHT, UP, 0.10 * s, "gold", deep=0.42)


# --- the spirits ----------------------------------------------------------------


def stalker(view):
    """A puppy that takes itself for a wolf."""
    view.grin(0.49, 0.515, 0.085, 0.045, "fangs", out_tongue=0.09)


def swarm(view):
    view.grin(0.5, 0.63, 0.05, 0.03, "fangs", tongue=False)


def ember(view):
    """In a rage about something it has already forgotten."""
    view.grin(0.505, 0.725, 0.105, 0.05, "row", tongue=False)


def wisp(view):
    view.grin(0.5, 0.625, 0.026, 0.032, "", tongue=False)
    view.blush(0.32, 0.625, 0.03)
    view.blush(0.68, 0.625, 0.03)


def weaver(view):
    """A moth that finds everything a little funny."""
    view.smirk(0.5, 0.625, 0.032, bend=0.7)


def wraith(view):
    """Sticks its tongue out and hides again."""
    view.grin(0.5, 0.445, 0.05, 0.026, "", out_tongue=0.085)


def sprite(view):
    """Its mask is painted on crooked."""
    view.grin(0.505, 0.465, 0.05, 0.022, "one", tongue=False)


# --- the guardians --------------------------------------------------------------


def forest(view):
    """A solemn old stag with a cold."""
    s = view.side
    x, z = view.place(0.5, 0.455)
    view.ball(Vector((x, view.depth(x, z) - 0.012 * s, z)), (0.042 * s, 0.036 * s, 0.036 * s), "red", None, (12, 7))


def field(view):
    view.grin(0.5, 0.485, 0.036, 0.022, "two", tongue=False)


def camp(view):
    """One tooth left, and proud of it."""
    view.grin(0.5, 0.61, 0.06, 0.024, "one", tongue=False)


def frost(view):
    """Never got over its cold."""
    s = view.side
    middle, right, up, out = view.seat(0.57, 0.33, 0.02, 0.02)
    view.ball(middle + out * 0.05 * s + right * 0.045 * s, (0.05 * s, 0.054 * s, 0.05 * s), "sky", None, (12, 8))


def marsh(view):
    """Too lazy to put its tongue back."""
    view.grin(0.5, 0.365, 0.13, 0.034, "", out_tongue=0.13)


def ruins(view):
    """A thousand years on guard, and somebody has planted a flower on it."""
    s = view.side
    view.grin(0.495, 0.335, 0.075, 0.028, "two", tongue=False)
    foot = top_of(view, 0.42, 0.06, 0.12)
    view.tube([foot - UP * 0.01 * s, foot + UP * 0.05 * s, foot + UP * 0.10 * s + RIGHT * 0.01 * s], 0.009 * s, "leaf", 6)
    head = foot + UP * 0.125 * s + RIGHT * 0.01 * s
    for step in range(5):
        turn = math.tau * step / 5
        view.ball(head + (RIGHT * math.cos(turn) + UP * math.sin(turn)) * 0.038 * s, (0.027 * s, 0.027 * s, 0.014 * s), "pink", None, (8, 5))
    view.ball(head, (0.024 * s,) * 3, "gold", None, (8, 5))


# Name of the model: (its joke, from which height the front picture starts, turn to the front).
JOKES = {
    "hero_warden": (warden, 0.42, 0.0), "hero_dancer": (dancer, 0.42, 0.0),
    "hero_keeper": (keeper, 0.42, 0.0), "hero_knight": (knight, 0.42, 0.0),
    "hero_eclipse": (eclipse, 0.42, 0.0), "hero_sage": (sage, 0.42, 0.0),
    "mob_stalker": (stalker, 0.0, 0.0), "mob_swarm": (swarm, 0.0, 0.0), "mob_ember": (ember, 0.0, 0.0),
    "mob_wisp": (wisp, 0.0, 0.0), "mob_weaver": (weaver, 0.0, 0.0), "mob_wraith": (wraith, 0.0, 0.0),
    "mob_sprite": (sprite, 0.0, 0.0),
    "guard_forest": (forest, 0.0, math.pi / 2), "guard_field": (field, 0.0, 0.0),
    "guard_camp": (camp, 0.0, 0.0), "guard_frost": (frost, 0.0, 0.0), "guard_marsh": (marsh, 0.0, 0.0),
    "guard_ruins": (ruins, 0.0, 0.0),
}


def tell(name, thing, image, rig=None):
    """Lay the joke of `name` on a model whose picture is `image`. Unknown names stay as they are."""
    if name not in JOKES:
        return
    joke, bottom, yaw = JOKES[name]
    view = charm.view_of(thing, bottom, yaw)
    joke(view)
    charm.put_on(thing, view, image)
    if rig is not None:
        charm.big_parts(thing, rig)
