import bpy, sys, math
from mathutils import Vector
argv = sys.argv[sys.argv.index("--") + 1:]
glb, frame, png = argv[0], int(argv[1]), argv[2]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=glb)
for a in bpy.data.actions:
    print("ACTION IN GLB:", a.name, tuple(a.frame_range))
scene = bpy.context.scene
scene.frame_set(frame)
bpy.context.view_layer.update()
# sanity: print thigh bone world positions
for o in scene.objects:
    if o.type == 'ARMATURE':
        for bn in ("thigh_l", "thigh_r", "calf_l", "upperarm_l"):
            pb = o.pose.bones.get(bn)
            if pb:
                print("POSE", bn, tuple(round(v, 3) for v in pb.head))
scene.render.engine = 'CYCLES'
scene.cycles.samples = 24
scene.cycles.device = 'CPU'
scene.render.resolution_x = 360
scene.render.resolution_y = 540
scene.render.filepath = png
world = bpy.data.worlds.new("W")
scene.world = world
world.use_nodes = True
bg = world.node_tree.nodes["Background"]
bg.inputs[0].default_value = (0.55, 0.5, 0.45, 1)
bg.inputs[1].default_value = 0.7
cam_data = bpy.data.cameras.new("cam")
cam = bpy.data.objects.new("cam", cam_data)
scene.collection.objects.link(cam)
cam.location = (0.85, -2.9, 1.12)
direction = Vector((0.0, 0.0, 0.92)) - Vector(cam.location)
cam.rotation_euler = direction.to_track_quat('-Z', 'Y').to_euler()
scene.camera = cam
sun_data = bpy.data.lights.new("sun", 'SUN')
sun_data.energy = 3.0
sun = bpy.data.objects.new("sun", sun_data)
scene.collection.objects.link(sun)
sun.rotation_euler = (math.radians(50), math.radians(10), math.radians(30))
bpy.ops.render.render(write_still=True)
print("RENDERED", png, "frame", frame)
