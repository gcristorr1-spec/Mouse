import bpy, sys
argv = sys.argv[sys.argv.index("--") + 1:]
bpy.ops.wm.open_mainfile(filepath=argv[0])
for o in bpy.context.scene.objects:
    if o.type == 'MESH':
        print("MESH", o.name, "loc", tuple(round(v, 3) for v in o.location),
              "dim", tuple(round(v, 3) for v in o.dimensions),
              "vgroups", len(o.vertex_groups),
              "mods", [m.type for m in o.modifiers],
              "parent", o.parent.name if o.parent else None)
    else:
        print("OBJ", o.name, o.type, "loc", tuple(round(v, 3) for v in o.location))
# face direction: eyes object vs head center
import mathutils
eyes = None
human = None
for o in bpy.context.scene.objects:
    if 'low-poly' in o.name:
        eyes = o
    if o.name == 'Human':
        human = o
if eyes and human:
    ec = sum((v.co for v in eyes.data.vertices), mathutils.Vector()) / len(eyes.data.vertices)
    hv = [v.co for v in human.data.vertices if v.co.z > 1.45]
    hc = sum(hv, mathutils.Vector()) / len(hv)
    print("EYES CENTER", tuple(round(v, 3) for v in ec), "HEAD CENTER", tuple(round(v, 3) for v in hc))
