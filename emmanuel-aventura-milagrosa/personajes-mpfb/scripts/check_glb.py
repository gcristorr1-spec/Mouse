import bpy, sys, os, math
argv = sys.argv[sys.argv.index("--") + 1:]
glb, png = argv[0], argv[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=glb)
for o in bpy.context.scene.objects:
    vg = len(o.vertex_groups) if o.type == 'MESH' else '-'
    mods = [m.type for m in o.modifiers] if o.type == 'MESH' else []
    print("OBJ", o.name, o.type, "vgroups:", vg, "mods:", mods,
          "parent:", o.parent.name if o.parent else None,
          "loc:", tuple(round(v, 2) for v in o.location),
          "dim:", tuple(round(v, 2) for v in o.dimensions) if o.type == 'MESH' else '')
    if o.type == 'ARMATURE':
        print("  BONES:", len(o.data.bones), "ANIM:", o.animation_data)
for a in bpy.data.actions:
    print("ACTION", a.name, a.frame_range)
# render control: front (+Y looking toward -Y... character faces +Y so camera at +Y)
scene = bpy.context.scene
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
from mathutils import Vector
cam.location = (0.85, -2.9, 1.12)
target = Vector((0.0, 0.0, 0.92))
direction = target - Vector(cam.location)
cam.rotation_euler = direction.to_track_quat('-Z', 'Y').to_euler()
scene.camera = cam
sun_data = bpy.data.lights.new("sun", 'SUN')
sun_data.energy = 3.0
sun = bpy.data.objects.new("sun", sun_data)
scene.collection.objects.link(sun)
sun.rotation_euler = (math.radians(50), math.radians(10), math.radians(30))
area_data = bpy.data.lights.new("fill", 'AREA')
area_data.energy = 250
area = bpy.data.objects.new("fill", area_data)
scene.collection.objects.link(area)
area.location = (-1.5, 2.5, 1.6)
area.rotation_euler = (math.radians(70), 0, math.radians(-30))
bpy.ops.render.render(write_still=True)
print("RENDERED", png)
