"""Retarget Mixamo walk (caminar-james.fbx) onto Jesus' game_engine rig via
world-space delta transfer, add as action 'caminar', re-export jesus.glb."""
import bpy, sys, os
from mathutils import Matrix, Vector

argv = sys.argv[sys.argv.index("--") + 1:]
BLEND, FBX, GLB_OUT = argv[0], argv[1], argv[2]

bpy.ops.wm.open_mainfile(filepath=BLEND)

# find dst rig + basemesh
dst = None
for o in bpy.context.scene.objects:
    if o.type == 'ARMATURE':
        dst = o
        break
print("DST RIG", dst.name)

# import fbx into separate collection
before = set(bpy.context.scene.objects)
bpy.ops.import_scene.fbx(filepath=FBX)
new_objs = [o for o in bpy.context.scene.objects if o not in before]
src = next((o for o in new_objs if o.type == 'ARMATURE'), None)
print("SRC RIG", src.name if src else None)
if src is None or dst is None:
    print("RETARGET ABORT: rig missing")
    sys.exit(0)
src_meshes = [o for o in new_objs if o.type == 'MESH']
action = src.animation_data.action if src.animation_data else None
if action is None and src_meshes:
    for m in src_meshes:
        if m.animation_data and m.animation_data.action:
            action = m.animation_data.action
            src.animation_data_create()
            src.animation_data.action = action
            break
print("SRC ACTION", action.name if action else None,
      action.frame_range if action else None)
if action is None:
    print("RETARGET ABORT: no action")
    sys.exit(0)

# detect mixamo prefix (mixamorig:, mixamorig9:, ...)
_prefix = "mixamorig:"
for b in src.data.bones:
    if ":" in b.name and b.name.endswith(":Hips"):
        _prefix = b.name.split(":")[0] + ":"
        break
print("MIXAMO PREFIX", _prefix)
MAP_RAW = {
    "Hips": "pelvis",
    "Spine": "spine_01",
    "Spine1": "spine_02",
    "Spine2": "spine_03",
    "Neck": "neck_01",
    "Head": "head",
    "LeftShoulder": "clavicle_l",
    "LeftArm": "upperarm_l",
    "LeftForeArm": "lowerarm_l",
    "LeftHand": "hand_l",
    "RightShoulder": "clavicle_r",
    "RightArm": "upperarm_r",
    "RightForeArm": "lowerarm_r",
    "RightHand": "hand_r",
    "LeftUpLeg": "thigh_l",
    "LeftLeg": "calf_l",
    "LeftFoot": "foot_l",
    "LeftToeBase": "ball_l",
    "RightUpLeg": "thigh_r",
    "RightLeg": "calf_r",
    "RightFoot": "foot_r",
    "RightToeBase": "ball_r",
}
MAP = {_prefix + k: v for k, v in MAP_RAW.items()}
pairs = [(s, d) for s, d in MAP.items()
         if s in src.data.bones and d in dst.data.bones]
print("PAIRS", len(pairs), "of", len(MAP))
if len(pairs) < 15:
    print("RETARGET ABORT: too few pairs")
    sys.exit(0)
missing = [s for s in MAP if s not in src.data.bones]
if missing:
    print("SRC BONE NAMES SAMPLE:", [b.name for b in src.data.bones][:12], "missing:", missing[:6])

src_rest = {s: src.data.bones[s].matrix_local.copy() for s, _ in pairs}
dst_rest = {d: dst.data.bones[d].matrix_local.copy() for _, d in pairs}

def depth(bone):
    n = 0
    while bone.parent:
        bone = bone.parent
        n += 1
    return n

pairs.sort(key=lambda sd: depth(dst.data.bones[sd[1]]))

# height scale for root translation
def rig_height(rig):
    return max(b.head_local.z + b.length for b in rig.data.bones) if rig.data.bones else 1.0
scale_t = 1.0
try:
    sh = (src.data.bones[_prefix + "Hips"].head_local.z)
    dh = (dst.data.bones["pelvis"].head_local.z)
    if sh > 0.1:
        scale_t = dh / sh
except Exception as e:
    print("scale_t fallback", e)
print("TRANSLATION SCALE", scale_t)

f0, f1 = int(action.frame_range[0]), int(action.frame_range[1])
f1 = min(f1, f0 + 72)
print("FRAMES", f0, f1)

dst.animation_data_create()
new_action = bpy.data.actions.new("caminar")
dst.animation_data.action = new_action

scene = bpy.context.scene
for f in range(f0, f1 + 1):
    scene.frame_set(f)
    bpy.context.view_layer.update()
    # current dst armature-space finals (start from rest)
    finals = {}
    for s, d in pairs:
        src_world = src.matrix_world @ src.pose.bones[s].matrix
        src_rest_world = src.matrix_world @ src_rest[s]
        delta = src_world @ src_rest_world.inverted()
        # translation scaling for root bone only
        if d == "pelvis":
            t = delta.translation.copy()
            delta.translation = t * scale_t
        target = delta @ (dst.matrix_world @ dst_rest[d])
        target_arm = dst.matrix_world.inverted() @ target
        finals[d] = target_arm
        pb = dst.pose.bones[d]
        parent = dst.data.bones[d].parent
        if parent is not None and parent.name in finals:
            parent_final = finals[parent.name]
        elif parent is not None:
            parent_final = parent.matrix_local.copy()
        else:
            parent_final = Matrix.Identity(4)
        pb.matrix_basis = parent_final.inverted() @ target_arm
        pb.keyframe_insert(data_path="location", frame=f)
        pb.keyframe_insert(data_path="rotation_quaternion", frame=f)
        pb.keyframe_insert(data_path="scale", frame=f)
    bpy.context.view_layer.update()

print("ACTION DONE", new_action.name, new_action.frame_range)

# remove imported src rig/meshes
for o in new_objs:
    bpy.data.objects.remove(o, do_unlink=True)

# reset pose to rest for export frame 1? keep frame f0 pose; set scene frame
scene.frame_set(f0)
bpy.context.view_layer.update()

# save blend (with action) and export GLB with animation
bpy.ops.wm.save_as_mainfile(filepath=BLEND)
print("BLEND SAVED WITH ACTION")

# select dst hierarchy
bpy.ops.object.select_all(action='DESELECT')
stack = [dst]
count = 0
while stack:
    o = stack.pop()
    o.select_set(True)
    count += 1
    stack.extend(o.children)
bpy.context.view_layer.objects.active = dst
bpy.ops.export_scene.gltf(filepath=GLB_OUT, export_format='GLB',
                          use_selection=True, export_apply=False,
                          export_yup=True, export_animations=True,
                          export_animation_mode='ACTIONS')
print("GLB WITH WALK EXPORTED", GLB_OUT, os.path.getsize(GLB_OUT), "objects:", count)
