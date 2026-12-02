"""Build one MPFB character with modeled biblical garments. Usage:
blender --background --python build_character.py -- <char_id> <outdir>
"""
import bpy, sys, os, math, importlib, random
from mathutils import Vector, kdtree

argv = sys.argv[sys.argv.index("--") + 1:]
CHAR_ID = argv[0]
OUTDIR = argv[1]
os.makedirs(OUTDIR, exist_ok=True)
os.makedirs(os.path.join(OUTDIR, "fuentes"), exist_ok=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
try:
    bpy.ops.preferences.addon_enable(module="bl_ext.user_default.mpfb")
except Exception as e:
    print("addon enable warn:", e)

def dyn(pkg, key):
    for amod in sys.modules:
        if amod.endswith(pkg):
            m = importlib.import_module(amod)
            if hasattr(m, key):
                return getattr(m, key)
    raise ValueError(pkg)

HumanService = dyn("mpfb.services.humanservice", "HumanService")
TargetService = dyn("mpfb.services.targetservice", "TargetService")
HumanObjectProperties = dyn("mpfb.entities.objectproperties", "HumanObjectProperties")
AssetService = dyn("mpfb.services.assetservice", "AssetService")
LocationService = dyn("mpfb.services.locationservice", "LocationService")

CHARS = {
    "jesus": dict(gender=1.0, age=0.52, caucasian=0.65, african=0.35, asian=0.0,
                  muscle=0.5, weight=0.45, height=0.58,
                  skin_pref=["young_caucasian_male", "middleage_caucasian_male", "young_african_male"],
                  skin_tint=(0.71, 0.53, 0.38),
                  hair="long", hair_color=(0.10, 0.06, 0.03), beard="long", beard_color=(0.10, 0.06, 0.03),
                  tunic=(0.87, 0.82, 0.70), mantle=(0.55, 0.10, 0.08), belt=(0.30, 0.20, 0.10),
                  headcloth=None, staff=False),
    "bartimeo": dict(gender=1.0, age=0.85, caucasian=0.60, african=0.40, asian=0.0,
                  muscle=0.32, weight=0.40, height=0.48,
                  skin_pref=["middleage_caucasian_male", "old_caucasian_male", "young_caucasian_male"],
                  skin_tint=(0.64, 0.49, 0.36),
                  hair="short", hair_color=(0.55, 0.52, 0.48), beard="long", beard_color=(0.58, 0.55, 0.50),
                  tunic=(0.36, 0.28, 0.19), mantle=(0.22, 0.16, 0.11), belt=(0.25, 0.18, 0.10),
                  headcloth=None, staff=False),
    "aldeano": dict(gender=1.0, age=0.48, caucasian=0.62, african=0.38, asian=0.0,
                  muscle=0.62, weight=0.52, height=0.52,
                  skin_pref=["young_caucasian_male", "young_african_male", "middleage_caucasian_male"],
                  skin_tint=(0.66, 0.49, 0.34),
                  hair="short", hair_color=(0.08, 0.05, 0.02), beard="short", beard_color=(0.08, 0.05, 0.02),
                  tunic=(0.55, 0.38, 0.17), mantle=(0.30, 0.33, 0.18), belt=(0.28, 0.19, 0.09),
                  headcloth=None, staff=False),
    "aldeana": dict(gender=0.0, age=0.50, caucasian=0.65, african=0.35, asian=0.0,
                  muscle=0.42, weight=0.50, height=0.45,
                  skin_pref=["young_caucasian_female", "middleage_caucasian_female", "young_african_female"],
                  skin_tint=(0.70, 0.53, 0.38),
                  hair="long", hair_color=(0.07, 0.04, 0.02), beard=None, beard_color=None,
                  tunic=(0.62, 0.53, 0.40), mantle=(0.20, 0.30, 0.50), belt=(0.35, 0.25, 0.14),
                  headcloth=(0.35, 0.45, 0.62), staff=False),
    "anciano": dict(gender=1.0, age=0.97, caucasian=0.62, african=0.38, asian=0.0,
                  muscle=0.28, weight=0.42, height=0.44,
                  skin_pref=["old_caucasian_male", "middleage_caucasian_male", "young_caucasian_male"],
                  skin_tint=(0.66, 0.51, 0.38),
                  hair="short", hair_color=(0.62, 0.60, 0.56), beard="long", beard_color=(0.65, 0.63, 0.58),
                  tunic=(0.24, 0.20, 0.17), mantle=(0.35, 0.16, 0.12), belt=(0.22, 0.16, 0.09),
                  headcloth=(0.45, 0.40, 0.33), staff=True),
}
cfg = CHARS[CHAR_ID]
random.seed(hash(CHAR_ID) % 1000)

# ---------- human ----------
human = HumanService.create_human()
for k in ("gender", "age", "muscle", "weight", "height", "caucasian", "african", "asian"):
    HumanObjectProperties.set_value(k, float(cfg[k]), entity_reference=human)
TargetService.reapply_macro_details(human)
print("MACRO APPLIED")

# ---------- skin ----------
skin_path = None
for pref in cfg["skin_pref"]:
    p = AssetService.find_asset_absolute_path(pref + ".mhmat", asset_subdir="skins")
    if p:
        skin_path = p
        break
print("SKIN:", skin_path)
if skin_path:
    HumanService.set_character_skin(skin_path, human, skin_type="MAKESKIN")
    tint = cfg["skin_tint"]
    for mat in human.data.materials:
        if mat is None:
            continue
        try:
            nt = mat.node_tree
        except Exception:
            continue
        if nt is None:
            continue
        bsdf = next((n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED'), None)
        if bsdf is None:
            continue
        inp = bsdf.inputs['Base Color']
        if inp.links:
            src = inp.links[0].from_socket
            mix = nt.nodes.new('ShaderNodeMixRGB')
            mix.blend_type = 'MULTIPLY'
            mix.inputs[0].default_value = 1.0
            mix.inputs[2].default_value = (*tint, 1.0)
            nt.links.new(src, mix.inputs[1])
            nt.links.new(mix.outputs[0], inp)
        else:
            inp.default_value = (*tint, 1.0)
print("SKIN DONE")

# ---------- rig ----------
rig = HumanService.add_builtin_rig(human, "game_engine")
BONE_NAMES = {b.name for b in rig.data.bones}
print("RIG:", rig.name, len(BONE_NAMES), "bones")

# ---------- eyes / brows / teeth ----------
def add_asset(subdir, candidates, atype, material_type=None):
    for c in candidates:
        p = AssetService.find_asset_absolute_path(c, asset_subdir=subdir)
        if p:
            try:
                kw = {}
                if material_type:
                    kw["material_type"] = material_type
                obj = HumanService.add_mhclo_asset(p, human, asset_type=atype, **kw)
                print("ASSET OK", atype, c)
                return obj
            except Exception as e:
                print("ASSET FAIL", atype, c, e)
    print("ASSET MISSING", atype, candidates)
    return None

eyes_obj = add_asset("eyes", ["low-poly.mhclo", "brown_eye.mhclo", "eyes.mhclo"], "Eyes")
add_asset("eyebrows", ["eyebrow001.mhclo", "eyebrow002.mhclo"], "Eyebrows")
teeth_obj = add_asset("teeth", ["teeth_base.mhclo"], "Teeth")
add_asset("tongue", ["tongue01.mhclo"], "Tongue")

# ---------- hair (mhclo) ----------
hair_candidates = {
    "long": ["long01.mhclo", "long02.mhclo", "long.mhclo"],
    "short": ["short01.mhclo", "short02.mhclo", "short04.mhclo", "short.mhclo"],
}
hair_obj = None
if cfg["hair"]:
    hair_obj = add_asset("hair", hair_candidates[cfg["hair"]], "Hair", material_type="GAMEENGINE")
    if hair_obj is not None:
        hc = cfg["hair_color"]
        gray = max(hc) > 0.4
        if gray:
            # gray hair: plain material (mixing toward gray over dark strands proved unreliable)
            gm = bpy.data.materials.new(CHAR_ID + "_hair_gray")
            gm.use_nodes = True
            gbsdf = gm.node_tree.nodes["Principled BSDF"]
            gbsdf.inputs["Base Color"].default_value = (*hc, 1.0)
            gbsdf.inputs["Roughness"].default_value = 1.0
            hair_obj.data.materials.clear()
            hair_obj.data.materials.append(gm)
            print("HAIR GRAY PLAIN MATERIAL")
            gray = "plain"
        # tint the original strand material (keeps alpha texture): dark -> multiply
        for mat in (hair_obj.data.materials if gray != "plain" else []):
            if mat is None:
                continue
            try:
                nt = mat.node_tree
            except Exception:
                continue
            if nt is None:
                continue
            bsdf = next((n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED'), None)
            if bsdf is None:
                continue
            inp = bsdf.inputs['Base Color']
            mix = nt.nodes.new('ShaderNodeMixRGB')
            mix.blend_type = 'MULTIPLY'
            mix.inputs[0].default_value = 1.0
            mix.inputs[2].default_value = (min(1, hc[0] * 2.4), min(1, hc[1] * 2.4), min(1, hc[2] * 2.4), 1.0)
            if inp.links:
                src = inp.links[0].from_socket
                nt.links.new(src, mix.inputs[1])
            else:
                mix.inputs[1].default_value = (0.35, 0.25, 0.18, 1.0)
            nt.links.new(mix.outputs[0], inp)
        print("HAIR TINTED gray=", gray)

# ---------- evaluated (shape-key applied) body positions ----------
def evaluated_positions(obj):
    mesh = obj.data
    pos = [v.co.copy() for v in mesh.vertices]
    if mesh.shape_keys:
        blocks = mesh.shape_keys.key_blocks
        basis = blocks.get("Basis")
        if basis is not None:
            for kb in blocks:
                if kb.name == "Basis" or abs(kb.value) < 1e-6:
                    continue
                for i, d in enumerate(kb.data):
                    pos[i] += (d.co - basis.data[i].co) * kb.value
    return pos

verts = evaluated_positions(human)
H = max(v.z for v in verts)
print("HEIGHT EVAL", H)

# face forward from eyes vs head center (fallback -Y)
head_pts = [v for v in verts if v.z > 0.86 * H]
hx = sum(p.x for p in head_pts) / len(head_pts)
hy = sum(p.y for p in head_pts) / len(head_pts)
FWD = Vector((0.0, -1.0, 0.0))
if eyes_obj is not None and len(eyes_obj.data.vertices):
    ec = sum((v.co for v in eyes_obj.data.vertices), Vector()) / len(eyes_obj.data.vertices)
    d = Vector((ec.x - hx, ec.y - hy, 0.0))
    if d.length > 0.005:
        FWD = d.normalized()
print("FORWARD", FWD, "head center", round(hx, 3), round(hy, 3))

def band_pts(zc, band=0.035):
    return [v for v in verts if abs(v.z - zc) < band and abs(v.x - hx) < 0.27]

def center_xy(zc, band=0.04):
    pts = band_pts(zc, band)
    if not pts:
        return hx, hy
    return (sum(p.x for p in pts) / len(pts), sum(p.y for p in pts) / len(pts))

def radii(zc, band=0.035):
    pts = [v for v in verts if abs(v.z - zc) < band and abs(v.x - hx) < 0.235]
    if not pts:
        return 0.16, 0.12
    cx = sum(p.x for p in pts) / len(pts)
    cy = sum(p.y for p in pts) / len(pts)
    xs = sorted(abs(p.x - cx) for p in pts)
    ys = sorted(abs(p.y - cy) for p in pts)
    k = min(len(xs) - 1, int(0.96 * len(xs)))
    return max(xs[k], 0.05), max(ys[k], 0.04)

def cloth_material(name, color, rough=0.95):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Roughness"].default_value = rough
    noise = m.node_tree.nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 90.0
    noise.inputs["Detail"].default_value = 2.0
    bump = m.node_tree.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.15
    bump.inputs["Distance"].default_value = 0.02
    m.node_tree.links.new(noise.outputs["Fac"], bump.inputs["Height"])
    m.node_tree.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    return m

def lathe(name, profile, mat, theta_start=0.0, theta_len=math.tau, cx=0.0, cy=0.0,
          yratio=0.82, segs=24, fwd=None):
    """profile: list of (z, x-radius). theta measured so that 0 = +X; if fwd given,
    theta is rotated so partial shells are placed relative to facing direction."""
    import bmesh
    base_rot = 0.0
    if fwd is not None:
        base_rot = math.atan2(fwd.y, fwd.x)  # angle of forward in XY
    mesh = bpy.data.meshes.new(name)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    bm = bmesh.new()
    rings = []
    for (z, r) in profile:
        ring = []
        for i in range(segs):
            a = base_rot + theta_start + theta_len * i / segs
            rr = r * (1.0 + random.uniform(-0.015, 0.015))
            v = bm.verts.new((cx + rr * math.cos(a), cy + rr * math.sin(a) * yratio, z))
            ring.append(v)
        rings.append(ring)
    closed = abs(theta_len - math.tau) < 0.01
    for j in range(len(profile) - 1):
        for i in range(segs):
            if not closed and i == segs - 1:
                continue
            i2 = (i + 1) % segs if closed else i + 1
            bm.faces.new((rings[j][i], rings[j][i2], rings[j + 1][i2], rings[j + 1][i]))
    bm.to_mesh(mesh)
    bm.free()
    obj.data.materials.append(mat)
    for p in obj.data.polygons:
        p.use_smooth = True
    return obj

garments = []

# landmarks
z_ankle, z_knee, z_hip, z_waist, z_chest, z_shoulder, z_neck = \
    0.10, 0.44 * H, 0.55 * H, 0.60 * H, 0.76 * H, 0.84 * H, 0.88 * H
cxT, cyT = center_xy(z_chest, 0.05)
rx_ch, ry_ch = radii(z_chest)
YR = max(0.68, min(0.95, (ry_ch + 0.045) / max(0.01, rx_ch + 0.045)))
print("YRATIO", YR, "chest radii", rx_ch, ry_ch, "center", cxT, cyT)

def RX(z, extra):
    rx, ry = radii(z)
    return rx + extra

# ---------- tunic ----------
tunic_mat = cloth_material(CHAR_ID + "_tunic", cfg["tunic"])
prof = [
    (0.06, RX(z_hip, 0.115)),
    (z_ankle, RX(z_hip, 0.105)),
    (0.25 * H, RX(z_knee, 0.075)),
    (z_knee, RX(z_knee, 0.055)),
    (z_hip, RX(z_hip, 0.045)),
    (z_waist, RX(z_waist, 0.038)),
    (z_chest, RX(z_chest, 0.042)),
    (z_shoulder, RX(z_shoulder, 0.045)),
    (z_neck, 0.088),
]
tunic = lathe(CHAR_ID + "_tunic", prof, tunic_mat, cx=cxT, cy=cyT, yratio=YR, segs=28)
garments.append(tunic)

def radius_at(profile, z):
    pts = sorted(profile)
    if z <= pts[0][0]:
        return pts[0][1]
    if z >= pts[-1][0]:
        return pts[-1][1]
    for i in range(len(pts) - 1):
        (z0, r0), (z1, r1) = pts[i], pts[i + 1]
        if z0 <= z <= z1:
            t = (z - z0) / max(1e-6, z1 - z0)
            return r0 + (r1 - r0) * t
    return pts[-1][1]

# ---------- mantle: shell covering back + one side (open at front) ----------
# radii derived from the tunic profile (+ offset) so the mantle always sits outside
mantle_mat = cloth_material(CHAR_ID + "_mantle", cfg["mantle"])
mprof = [(z, radius_at(prof, z) + 0.018) for z in
         (z_hip - 0.17, z_hip - 0.08, z_waist, z_chest, z_shoulder - 0.035)]
# theta 0 = forward; cover from +52deg around the back to +312deg (opening at front)
mantle = lathe(CHAR_ID + "_mantle", mprof, mantle_mat,
               theta_start=math.radians(52), theta_len=math.radians(260),
               cx=cxT, cy=cyT, yratio=YR, fwd=FWD, segs=36)
garments.append(mantle)

# diagonal sash across chest (front), from one shoulder to opposite hip
z_sash_mid = (z_shoulder + z_waist) / 2
rt_mid = radius_at(prof, z_sash_mid)
bpy.ops.mesh.primitive_cube_add(size=1.0)
sash = bpy.context.active_object
sash.name = CHAR_ID + "_sash"
sash.dimensions = (0.105, 0.011, 0.30 * H)
sash_front_y = cyT + FWD.y * (YR * rt_mid + 0.010)
sash.location = (cxT - 0.01, sash_front_y, z_sash_mid - 0.02)
sash.rotation_euler = (0, math.radians(-31), 0)
sash.data.materials.append(mantle_mat)
garments.append(sash)

# ---------- belt ----------
belt_mat = cloth_material(CHAR_ID + "_belt", cfg["belt"], rough=0.85)
bpy.ops.mesh.primitive_torus_add(major_radius=RX(z_waist, 0.042), minor_radius=0.02,
                                 major_segments=24, minor_segments=8,
                                 location=(cxT, cyT, z_waist))
belt = bpy.context.active_object
belt.name = CHAR_ID + "_belt"
belt.scale = (1.0, YR, 0.8)
belt.data.materials.append(belt_mat)
garments.append(belt)

# ---------- sleeves ----------
for side in ("l", "r"):
    ub = None
    for b in rig.data.bones:
        n = b.name.lower()
        if "upperarm" in n and n.endswith("_" + side):
            ub = b
            break
    if ub is None:
        print("NO UPPER ARM BONE", side)
        continue
    a = Vector(ub.head_local)
    bpt = Vector(ub.tail_local)
    if ub.children:
        fb = ub.children[0]
        bpt = a + (Vector(fb.tail_local) - a) * 0.45
    mid = (a + bpt) / 2
    direction = (bpt - a)
    length = direction.length * 1.05
    bpy.ops.mesh.primitive_cone_add(vertices=16, radius1=0.056, radius2=0.080, depth=length,
                                    location=mid)
    sl = bpy.context.active_object
    sl.name = CHAR_ID + "_sleeve_" + side
    sl.rotation_mode = 'QUATERNION'
    sl.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(direction.normalized())
    sl.data.materials.append(tunic_mat)
    garments.append(sl)
    print("SLEEVE", side, tuple(round(v, 2) for v in a), tuple(round(v, 2) for v in bpt))

# ---------- sandals (from foot bones; toes point forward) ----------
leather = cloth_material(CHAR_ID + "_leather", (0.36, 0.24, 0.13), rough=0.8)
for side in ("l", "r"):
    fb = None
    for b in rig.data.bones:
        if b.name.lower() == "foot_" + side:
            fb = b
            break
    if fb is None:
        print("NO FOOT BONE", side)
        continue
    ank = Vector(fb.head_local)
    sole_c = ank + FWD * 0.045
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(sole_c.x, sole_c.y, 0.012))
    sole = bpy.context.active_object
    sole.name = CHAR_ID + "_sandal_" + side
    sole.dimensions = (0.095, 0.27, 0.02)
    if abs(FWD.x) > abs(FWD.y):
        sole.dimensions = (0.27, 0.095, 0.02)
    sole.data.materials.append(leather)
    garments.append(sole)
    strap_c = ank + FWD * 0.105
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(strap_c.x, strap_c.y, 0.042))
    strap = bpy.context.active_object
    strap.name = CHAR_ID + "_sandal_strap_" + side
    strap.dimensions = (0.085, 0.02, 0.012)
    if abs(FWD.x) > abs(FWD.y):
        strap.dimensions = (0.02, 0.085, 0.012)
    strap.data.materials.append(leather)
    garments.append(strap)

# ---------- head cloth ----------
if cfg["headcloth"]:
    hc_mat = cloth_material(CHAR_ID + "_headcloth", cfg["headcloth"])
    hz = sum(p.z for p in head_pts) / len(head_pts)
    head_top = max(p.z for p in head_pts)
    if eyes_obj is not None and len(eyes_obj.data.vertices):
        eye_z = sum(v.co.z for v in eyes_obj.data.vertices) / len(eyes_obj.data.vertices)
    else:
        eye_z = 0.945 * H
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=12, radius=0.133,
                                         location=(hx - FWD.x * 0.020, hy - FWD.y * 0.020, head_top - 0.052))
    hc = bpy.context.active_object
    hc.name = CHAR_ID + "_headcloth"
    hc.scale = (1.03, 1.07, 1.03)
    bpy.context.view_layer.objects.active = hc
    hc.select_set(True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    hc.select_set(False)
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(hc.data)
    kill = []
    for f in bm.faces:
        c = f.calc_center_median()
        rel = Vector((c.x - hx, c.y - hy, 0.0))
        front = rel.dot(FWD) if rel.length > 1e-6 else 0.0
        if front > 0.01 and c.z < eye_z + 0.038:   # face opening above the brow line
            kill.append(f)
        elif c.z < eye_z - 0.125:                  # cloth reaches ~jaw level at back/sides
            kill.append(f)
    bmesh.ops.delete(bm, geom=kill, context='FACES')
    bm.to_mesh(hc.data)
    bm.free()
    for p in hc.data.polygons:
        p.use_smooth = True
    hc.data.materials.append(hc_mat)
    garments.append(hc)
    # back drape (behind head, opposite of forward)
    drape_prof = [(z_shoulder - 0.02, 0.160), (z_neck + 0.03, 0.142), (0.93 * H, 0.136)]
    drape = lathe(CHAR_ID + "_headcloth_drape", drape_prof, hc_mat,
                  theta_start=math.radians(115), theta_len=math.radians(130),
                  cx=hx, cy=hy, yratio=0.95, fwd=FWD)
    garments.append(drape)

# ---------- beard (ellipsoid shell fitted to jaw; mouth line from teeth) ----------
if cfg["beard"]:
    import bmesh
    if teeth_obj is not None and len(teeth_obj.data.vertices):
        mouth_z = sum(v.co.z for v in teeth_obj.data.vertices) / len(teeth_obj.data.vertices) + 0.004
    else:
        mouth_z = 0.928 * H
    long_b = cfg["beard"] == "long"
    cz = mouth_z - (0.040 if long_b else 0.024)
    cyb = hy + FWD.y * 0.030
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=14, radius=1.0,
                                         location=(hx, cyb, cz))
    beard = bpy.context.active_object
    beard.name = CHAR_ID + "_beard"
    beard.scale = (0.074, 0.044, 0.118 if long_b else 0.058)
    bpy.ops.object.transform_apply(scale=True)
    bm = bmesh.new()
    bm.from_mesh(beard.data)
    kill = []
    for f in bm.faces:
        c = f.calc_center_median()
        rel = Vector((c.x - hx, c.y - hy, 0.0))
        front = rel.dot(FWD)
        if c.z > mouth_z + 0.010:      # nothing above the mouth line
            kill.append(f)
        elif front < -0.012:           # nothing behind the jaw sides
            kill.append(f)
    bmesh.ops.delete(bm, geom=kill, context='FACES')
    bm.to_mesh(beard.data)
    bm.free()
    bc = cfg["beard_color"]
    beard.data.materials.append(cloth_material(CHAR_ID + "_beard_mat",
                                (bc[0] * 0.85, bc[1] * 0.85, bc[2] * 0.85), rough=1.0))
    for p in beard.data.polygons:
        p.use_smooth = True
    sol = beard.modifiers.new("sol", 'SOLIDIFY')
    sol.thickness = 0.005
    garments.append(beard)
    # mustache: small flattened ellipsoid under the nose
    bpy.ops.mesh.primitive_uv_sphere_add(segments=14, ring_count=8, radius=1.0,
                                         location=(hx, hy + FWD.y * 0.068, mouth_z + 0.013))
    must = bpy.context.active_object
    must.name = CHAR_ID + "_mustache"
    must.scale = (0.046, 0.016, 0.013)
    bpy.ops.object.transform_apply(scale=True)
    must.data.materials.append(beard.data.materials[0])
    garments.append(must)
    print("BEARD ellipsoid mouth_z", round(mouth_z, 3))

# ---------- staff ----------
staff_obj = None
if cfg["staff"]:
    hand = None
    for b in rig.data.bones:
        if b.name.lower() == "hand_r":
            hand = b
            break
    if hand is not None:
        hp = Vector(hand.head_local)
        top = hp + FWD * -0.02
        bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=0.016, depth=1.38,
                                            location=(hp.x + 0.02, hp.y - 0.04, 0.69))
        staff_obj = bpy.context.active_object
        staff_obj.name = CHAR_ID + "_staff"
        staff_obj.data.materials.append(cloth_material(CHAR_ID + "_wood", (0.40, 0.28, 0.15), rough=0.85))
        print("STAFF at hand", hand.name, tuple(round(v, 2) for v in hp))

# ---------- weight transfer (manual, nearest evaluated vertex, bone groups only) ----------
kd = kdtree.KDTree(len(verts))
for i, co in enumerate(verts):
    kd.insert(co, i)
kd.balance()
# pre-collect source weights per vertex: list of (group_name, weight)
src_groups = human.vertex_groups
def vertex_weights(vi):
    out = []
    for ge in human.data.vertices[vi].groups:
        name = src_groups[ge.group].name
        if name in BONE_NAMES and ge.weight > 0.01:
            out.append((name, ge.weight))
    return out

for g in garments:
    gverts = g.data.vertices
    for v in gverts:
        _, idx, _ = kd.find(v.co)
        for name, w in vertex_weights(idx):
            grp = g.vertex_groups.get(name)
            if grp is None:
                grp = g.vertex_groups.new(name=name)
            grp.add([v.index], w, 'REPLACE')
    arm = g.modifiers.new("arm", 'ARMATURE')
    arm.object = rig
    g.parent = rig
    print("WEIGHTED", g.name, "groups:", len(g.vertex_groups))

if staff_obj is not None:
    staff_obj.parent = rig

# ---------- save blend ----------
blend_path = os.path.join(OUTDIR, "fuentes", CHAR_ID + ".blend")
bpy.ops.wm.save_as_mainfile(filepath=blend_path)
print("BLEND SAVED", blend_path)

# ---------- export GLB (via MPFB export copy to strip helpers) ----------
ExportService = dyn("mpfb.services.exportservice", "ExportService")
ObjectService = dyn("mpfb.services.objectservice", "ObjectService")
try:
    export_root = ExportService.create_character_copy(human, name_suffix="_export")
    print("EXPORT ROOT", export_root.name, export_root.type)
    exp_base = ObjectService.find_object_of_type_amongst_nearest_relatives(export_root, "Basemesh")
    ExportService.bake_modifiers_remove_helpers(exp_base, bake_masks=True, bake_subdiv=True,
                                                remove_helpers=True, also_proxy=True)
    top = export_root
    while top.parent is not None:
        top = top.parent
    bpy.ops.object.select_all(action='DESELECT')
    stack = [top]
    count = 0
    while stack:
        o = stack.pop()
        o.select_set(True)
        count += 1
        stack.extend(o.children)
    bpy.context.view_layer.objects.active = top
    print("EXPORT SELECTED", count, "top:", top.name)
except Exception as e:
    print("EXPORT COPY FAILED, falling back to direct export:", e)
    bpy.ops.object.select_all(action='SELECT')

glb_path = os.path.join(OUTDIR, CHAR_ID + ".glb")
bpy.ops.export_scene.gltf(filepath=glb_path, export_format='GLB',
                          use_selection=True, export_apply=False,
                          export_yup=True, export_animations=True)
print("GLB EXPORTED", glb_path, os.path.getsize(glb_path))
print("BUILD DONE", CHAR_ID)
