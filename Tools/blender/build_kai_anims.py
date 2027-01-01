"""NEON BREAKERS – Kai (VRoid/VRM) Animation Bake in Blender.

Erzeugt Action-Clips (Idle, Run, Block, Hit, Down, Dash, Jab, Cross, Heavy, Kick,
Throw) auf dem VRoid-Skelett und exportiert sie als GLB (nur Armature + Clips).
Zusaetzlich bekommen Haare und Hoodie-Baender eine traege Sekundaerbewegung
(Lag gegen die Kopfdrehung + Flattern).

Aufruf:
  blender -b --python Tools/blender/build_kai_anims.py
"""
import bpy, os, math
from mathutils import Quaternion, Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SRC = os.path.join(ROOT, "Godot", "models", "vroid", "Kai.vrm.glb")
OUT = os.path.join(ROOT, "Godot", "models", "vroid", "Kai_anims.glb")

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
for obj in list(bpy.data.objects):
    if obj.name.startswith("Icosphere"):
        bpy.data.objects.remove(obj, do_unlink=True)
arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
arm.animation_data_create()
scene = bpy.context.scene
scene.render.fps = 60

SHORT = {
    "hips": "J_Bip_C_Hips", "spine": "J_Bip_C_Spine", "chest": "J_Bip_C_Chest",
    "upperchest": "J_Bip_C_UpperChest", "neck": "J_Bip_C_Neck", "head": "J_Bip_C_Head",
    "l_shoulder": "J_Bip_L_Shoulder", "r_shoulder": "J_Bip_R_Shoulder",
    "l_up": "J_Bip_L_UpperArm", "r_up": "J_Bip_R_UpperArm",
    "l_lo": "J_Bip_L_LowerArm", "r_lo": "J_Bip_R_LowerArm",
    "l_leg": "J_Bip_L_UpperLeg", "r_leg": "J_Bip_R_UpperLeg",
    "l_knee": "J_Bip_L_LowerLeg", "r_knee": "J_Bip_R_LowerLeg",
}
HAIR_BONES = [f"J_Sec_Hair{s}_{i:02d}" for s in (1, 2, 3) for i in range(1, 18)]
STRING_BONES = ["J_Sec_L_HoodString1_01", "J_Sec_L_HoodString2_01",
                "J_Sec_R_HoodString1_01", "J_Sec_R_HoodString2_01"]
ALL_BONES = list(SHORT.values()) + HAIR_BONES + STRING_BONES
REST = {}
for bn in ALL_BONES:
    b = arm.data.bones.get(bn)
    if b is not None:
        REST[bn] = b.matrix_local.to_quaternion()

STAND = {
    "l_up": (0, 0, -64), "r_up": (0, 0, 64),
    "l_lo": (-18, 0, 0), "r_lo": (-18, 0, 0),
    "l_leg": (0, 0, 2.5), "r_leg": (0, 0, -2.5),
}


def M(base, **over):
    out = dict(base)
    for k, v in over.items():
        out[k] = v
    return out


def gquat(e):
    rx, ry, rz = [math.radians(v) for v in e]
    qx = Quaternion((1.0, 0.0, 0.0), rx)
    qy = Quaternion((0.0, 0.0, 1.0), ry)
    qz = Quaternion((0.0, -1.0, 0.0), rz)
    return qy @ qx @ qz


def gquat_inv(e):
    rx, ry, rz = [math.radians(-v) for v in e]
    qx = Quaternion((1.0, 0.0, 0.0), rx)
    qy = Quaternion((0.0, 0.0, 1.0), ry)
    qz = Quaternion((0.0, -1.0, 0.0), rz)
    return qy @ qx @ qz


def smooth(u):
    u = max(0.0, min(1.0, u))
    return u * u * (3.0 - 2.0 * u)


def lerp_pose(a, b, u):
    out = {}
    for k in set(list(a.keys()) + list(b.keys())):
        va = a.get(k, (0, 0, 0))
        vb = b.get(k, (0, 0, 0))
        out[k] = tuple(va[i] + (vb[i] - va[i]) * u for i in range(3))
    return out


def sample(keys, frame):
    if frame <= keys[0][0]:
        return keys[0][1]
    if frame >= keys[-1][0]:
        return keys[-1][1]
    for i in range(len(keys) - 1):
        f0, p0 = keys[i]
        f1, p1 = keys[i + 1]
        if f0 <= frame <= f1:
            u = smooth((frame - f0) / max(f1 - f0, 0.001))
            return lerp_pose(p0, p1, u)
    return keys[-1][1]


# ---------------------------------------------------------------- Clip-Definitionen (Modelraum, Grad)
s = STAND
CLIPS = {}
CLIPS["Jab"] = (18, [
    (0, s),
    (4, M(s, r_up=(-12, -14, 54), r_lo=(-98, 0, 0), l_up=(-25, 0, -50), l_lo=(-95, 0, 0),
           spine=(0, -8, 0), chest=(0, -8, 0), hips=(2, -5, 0))),
    (7, M(s, r_up=(-6, 88, 0), r_lo=(-4, 0, 0), l_up=(-30, 0, -50), l_lo=(-105, 0, 0),
           chest=(2, 22, 0), spine=(4, 10, 0), hips=(4, 8, 0), head=(0, -14, 0),
           l_leg=(-12, 0, 2.5), r_leg=(10, 0, -2.5))),
    (10, M(s, r_up=(-8, 92, 0), r_lo=(-4, 0, 0), l_up=(-30, 0, -50), l_lo=(-105, 0, 0),
            chest=(3, 24, 0), spine=(5, 11, 0), hips=(5, 9, 0), head=(0, -16, 0),
            l_leg=(-14, 0, 2.5), r_leg=(12, 0, -2.5))),
    (18, s),
])
CLIPS["Cross"] = (22, [
    (0, s),
    (5, M(s, l_up=(-12, 14, -54), l_lo=(-98, 0, 0), r_up=(-20, 0, 50), r_lo=(-95, 0, 0),
           spine=(0, 10, 0), chest=(0, 10, 0), hips=(2, 6, 0))),
    (9, M(s, l_up=(-6, -88, 0), l_lo=(-4, 0, 0), r_up=(-30, 0, 50), r_lo=(-105, 0, 0),
           chest=(3, -24, 0), spine=(5, -12, 0), hips=(5, -10, 0), head=(0, 14, 0),
           r_leg=(-12, 0, -2.5), l_leg=(10, 0, 2.5))),
    (12, M(s, l_up=(-8, -92, 0), l_lo=(-4, 0, 0), r_up=(-30, 0, 50), r_lo=(-105, 0, 0),
            chest=(4, -26, 0), spine=(6, -13, 0), hips=(6, -11, 0), head=(0, 16, 0),
            r_leg=(-14, 0, -2.5), l_leg=(12, 0, 2.5))),
    (22, s),
])
CLIPS["Heavy"] = (34, [
    (0, s),
    (10, M(s, l_up=(-150, 0, -30), r_up=(-150, 0, 30), l_lo=(-25, 0, 0), r_lo=(-25, 0, 0),
            spine=(-18, 0, 0), chest=(-8, 0, 0), hips=(-8, 0, 0), head=(10, 0, 0),
            l_leg=(8, 0, 3), r_leg=(-12, 0, -3), r_knee=(18, 0, 0), l_knee=(8, 0, 0))),
    (16, M(s, l_up=(-158, 0, -28), r_up=(-158, 0, 28), l_lo=(-22, 0, 0), r_lo=(-22, 0, 0),
            spine=(-20, 0, 0), chest=(-9, 0, 0), hips=(-9, 0, 0), head=(12, 0, 0),
            l_leg=(8, 0, 3), r_leg=(-12, 0, -3), r_knee=(18, 0, 0), l_knee=(8, 0, 0))),
    (23, M(s, l_up=(-52, 0, -8), r_up=(-52, 0, 8), l_lo=(-8, 0, 0), r_lo=(-8, 0, 0),
            spine=(38, 0, 0), chest=(14, 0, 0), hips=(16, 0, 0), head=(-25, 0, 0),
            l_leg=(-48, 0, 3), l_knee=(55, 0, 0), r_leg=(32, 0, -3), r_knee=(20, 0, 0))),
    (26, M(s, l_up=(-44, 0, -6), r_up=(-44, 0, 6), l_lo=(-4, 0, 0), r_lo=(-4, 0, 0),
            spine=(42, 0, 0), chest=(16, 0, 0), hips=(18, 0, 0), head=(-28, 0, 0),
            l_leg=(-52, 0, 3), l_knee=(60, 0, 0), r_leg=(34, 0, -3), r_knee=(22, 0, 0))),
    (30, M(s, l_up=(-30, 0, -20), r_up=(-30, 0, 20), l_lo=(-15, 0, 0), r_lo=(-15, 0, 0),
            spine=(30, 0, 0), chest=(10, 0, 0), hips=(12, 0, 0),
            l_leg=(-38, 0, 3), l_knee=(42, 0, 0), r_leg=(24, 0, -3), r_knee=(16, 0, 0))),
    (34, s),
])
CLIPS["Kick"] = (28, [
    (0, s),
    (6, M(s, r_leg=(-55, 0, -14), r_knee=(95, 0, 0), l_leg=(4, 0, 2), hips=(-6, -8, 0), spine=(-8, -8, 0),
           l_up=(-10, 0, -48), r_up=(10, 0, 48), l_lo=(-70, 0, 0), r_lo=(-70, 0, 0))),
    (12, M(s, r_leg=(-96, 0, -18), r_knee=(6, 0, 0), l_leg=(6, 0, 2), l_knee=(10, 0, 0),
            hips=(-24, -14, 0), spine=(-22, -12, 0), chest=(-6, -10, 0),
            l_up=(18, 0, -42), r_up=(18, 0, 44), l_lo=(-40, 0, 0), r_lo=(-40, 0, 0))),
    (16, M(s, r_leg=(-92, 0, -18), r_knee=(10, 0, 0), l_leg=(6, 0, 2), l_knee=(10, 0, 0),
            hips=(-20, -12, 0), spine=(-18, -10, 0),
            l_up=(14, 0, -46), r_up=(14, 0, 48), l_lo=(-45, 0, 0), r_lo=(-45, 0, 0))),
    (28, s),
])
CLIPS["Throw"] = (30, [
    (0, s),
    (8, M(s, r_up=(-165, 0, 20), r_lo=(-30, 0, 0), l_up=(-40, -55, -30), l_lo=(-20, 0, 0),
           spine=(-10, -16, 0), chest=(-6, -14, 0), hips=(-4, -8, 0),
           r_leg=(12, 0, -3), l_leg=(-10, 0, 3))),
    (13, M(s, r_up=(-68, 62, 4), r_lo=(-4, 0, 0), l_up=(10, 20, -52), l_lo=(-85, 0, 0),
            spine=(16, 20, 0), chest=(8, 18, 0), hips=(10, 12, 0), head=(0, -12, 0),
            l_leg=(-28, 0, 3), r_leg=(18, 0, -3))),
    (18, M(s, r_up=(-30, 40, 30), r_lo=(-20, 0, 0), l_up=(5, 10, -56), l_lo=(-60, 0, 0),
            spine=(10, 10, 0), hips=(6, 6, 0))),
    (30, s),
])


def pose_for(clip_name, frame):
    if clip_name == "Idle":
        ph = math.tau * frame / 120.0
        breath = math.sin(ph)
        return M(STAND, spine=(1.6 * breath, 0, 0), chest=(1.4 * math.sin(ph + 0.4), 0, 0),
                 head=(-1.6 * breath, 0, 0), l_up=(2.0 * breath, 0, -64), r_up=(2.0 * breath, 0, 64))
    if clip_name == "Run":
        p = math.tau * frame / 33.0
        return M(STAND, hips=(7, 0, 0), spine=(8, 5 * math.sin(p), 0), head=(-7, 0, 0),
                 l_leg=(-36 * math.sin(p) + 3, 0, 2), r_leg=(36 * math.sin(p) + 3, 0, -2),
                 l_knee=(14 + 43 * max(0.0, math.sin(p + 0.5)), 0, 0),
                 r_knee=(14 + 43 * max(0.0, -math.sin(p + 0.5)), 0, 0),
                 l_up=(-32 * math.sin(p), 0, -64), r_up=(32 * math.sin(p), 0, 64),
                 l_lo=(-32, 0, 0), r_lo=(-32, 0, 0))
    if clip_name == "Block":
        k = 1.5 * math.sin(math.tau * frame / 60.0)
        return M(STAND, hips=(6, 0, 0), spine=(7 + k * 0.4, 0, 0),
                 l_up=(0, -49, -20), r_up=(0, 49, 20), l_lo=(0, -72, 0), r_lo=(0, 72, 0),
                 l_leg=(-14, 0, 4.5), r_leg=(-14, 0, -4.5), l_knee=(28, 0, 0), r_knee=(28, 0, 0))
    if clip_name == "Hit":
        sh = 3.0 * math.sin(frame * 2.2)
        return M(STAND, hips=(-10, 0, sh * 0.4), spine=(-15, 0, sh * 0.6), head=(-18, 0, sh),
                 l_up=(20, 0, -42), r_up=(20, 0, 42), l_lo=(-26, 0, 0), r_lo=(-26, 0, 0),
                 l_leg=(6, 0, 4), r_leg=(6, 0, -4))
    if clip_name == "Down":
        return M(STAND, l_up=(0, 0, -28), r_up=(0, 0, 28), l_lo=(-10, 0, 0), r_lo=(-10, 0, 0),
                 l_leg=(0, 0, 10), r_leg=(0, 0, -10), l_knee=(12, 0, 0), r_knee=(12, 0, 0))
    if clip_name == "Dash":
        return M(STAND, hips=(32, 0, 0), spine=(20, 0, 0), head=(-28, 0, 0),
                 l_up=(55, 0, -55), r_up=(55, 0, 55), l_lo=(-35, 0, 0), r_lo=(-35, 0, 0),
                 l_leg=(-68, 0, 2), r_leg=(52, 0, -2), l_knee=(18, 0, 0), r_knee=(48, 0, 0))
    dur, keys = CLIPS[clip_name]
    return sample(keys, frame)


DURATIONS = {"Idle": 120, "Run": 33, "Block": 60, "Hit": 12, "Down": 2, "Dash": 2,
             "Jab": 18, "Cross": 22, "Heavy": 34, "Kick": 28, "Throw": 30}


def bake_action(name):
    total = DURATIONS[name]
    act = bpy.data.actions.new(name)
    arm.animation_data.action = act
    lag = Quaternion((1, 0, 0, 0))
    for f in range(0, total + 1):
        pose = pose_for(name, f)
        # Sekundaerbewegung: Haare/Baender laufen der Kopfdrehung traege nach
        head_pose = pose.get("head", (0, 0, 0))
        chest_pose = pose.get("chest", (0, 0, 0))
        target_lag = Quaternion((1, 0, 0, 0)).slerp(gquat_inv(head_pose), 0.42)
        lag = lag.slerp(target_lag, 0.45)
        flutter = Quaternion((0, 0, 1), math.radians(1.6 * math.sin(f * 0.45)))
        hair_delta = lag @ flutter
        string_lag = Quaternion((1, 0, 0, 0)).slerp(gquat_inv(chest_pose), 0.3)
        string_delta = string_lag @ Quaternion((1, 0, 0), math.radians(1.2 * math.sin(f * 0.4 + 1.0)))
        for bn in ALL_BONES:
            pb = arm.pose.bones.get(bn)
            if pb is None or bn not in REST:
                continue
            pb.rotation_mode = 'QUATERNION'
            if bn in HAIR_BONES:
                dg = hair_delta
            elif bn in STRING_BONES:
                dg = string_delta
            else:
                short = next((k for k, v in SHORT.items() if v == bn), None)
                e = pose.get(short, (0, 0, 0)) if short else (0, 0, 0)
                dg = gquat(e)
            B = REST[bn]
            pb.rotation_quaternion = B.inverted() @ dg @ B
            pb.keyframe_insert("rotation_quaternion", frame=f, group=bn)
    return act


actions = []
for clip_name in DURATIONS:
    actions.append(bake_action(clip_name))
    print("BAKED", clip_name, DURATIONS[clip_name])
# Alle Actions als NLA-Strips sichern (fuer Export)
arm.animation_data.action = None
for act in actions:
    track = arm.animation_data.nla_tracks.new()
    track.name = act.name
    track.strips.new(act.name, 0, act)
blend_path = os.path.join(ROOT, "Tools", "blender", "Kai_anims.blend")
bpy.ops.wm.save_as_mainfile(filepath=blend_path)
print("BLEND", blend_path)
bpy.ops.object.select_all(action='DESELECT')
arm.select_set(True)
bpy.context.view_layer.objects.active = arm
bpy.ops.export_scene.gltf(
    filepath=OUT, export_format='GLB', use_selection=True,
    export_animations=True, export_animation_mode='ACTIONS',
    export_force_sampling=True, export_frame_range=False,
    export_anim_slide_to_zero=True,
)
print("EXPORTED", OUT, os.path.getsize(OUT))
