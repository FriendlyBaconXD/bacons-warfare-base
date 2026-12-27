"""
Blender headless converter: glTF/PSA -> SMD -> studiomdl (.mdl).
Usage (via blender --background --python glb_to_mdl.py -- <args>):
  --mesh <glb>          skeletal mesh glb (required)
  --anims <dir>         directory containing .psa anims (optional; each becomes a $sequence)
  --out-dir <dir>       working/output dir (required)
  --model-name <name>   Source model path, e.g. weapons/bwb/df/df_92fs.mdl (required)
  --cdmaterials <path>  $cdmaterials value (default: models/weapons/bwb/df)
  --studiomdl <exe>     studiomdl.exe path (required to compile)
  --scale <n>           uniform scale (default 1.0; DF assets are already in cm-ish UE units that map ~1:1 in Source after import)
"""
import bpy, sys, os, math, shutil
from mathutils import Vector

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
def arg(name, default=None):
    if name in argv:
        i = argv.index(name)
        return argv[i+1] if i+1 < len(argv) else default
    return default

mesh_path = arg("--mesh")
anims_dir = arg("--anims")
out_dir = arg("--out-dir")
model_name = arg("--model-name")
cdmaterials = arg("--cdmaterials", "models/weapons/bwb/df")
studiomdl = arg("--studiomdl")
scale = float(arg("--scale", "1.0"))

assert mesh_path and out_dir and model_name and studiomdl
os.makedirs(out_dir, exist_ok=True)

# clean scene
bpy.ops.wm.read_factory_settings(use_empty=True)

# enable BST
import addon_utils
addon_utils.enable("io_scene_valvesource", default_set=False)

# import mesh
bpy.ops.import_scene.gltf(filepath=mesh_path)
objs = list(bpy.context.scene.objects)
# delete helper meshes like Icosphere
for o in list(objs):
    if o.type == "MESH" and o.name.lower().startswith("icosphere"):
        bpy.data.objects.remove(o, do_unlink=True)

arm = None
meshes = []
for o in bpy.context.scene.objects:
    if o.type == "ARMATURE":
        arm = o
    elif o.type == "MESH":
        meshes.append(o)

if arm is None and meshes:
    # make a trivial armature? usually not needed
    pass

# apply scale
for o in bpy.context.scene.objects:
    o.select_set(True)
bpy.context.view_layer.objects.active = arm or (meshes[0] if meshes else None)
if scale != 1.0:
    for o in bpy.context.scene.objects:
        o.scale = (scale, scale, scale)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)

# name cleanup for Source (no spaces, dots ok but keep simple)
def clean_name(n):
    return "".join(c if (c.isalnum() or c in "_-") else "_" for c in n)[:63] or "bone"
for o in bpy.data.objects:
    o.name = clean_name(o.name)
if arm:
    for b in arm.data.bones:
        b.name = clean_name(b.name)
for m in meshes:
    for vg in m.vertex_groups:
        vg.name = clean_name(vg.name)

# ensure material names are valid
for mat in bpy.data.materials:
    mat.name = clean_name(mat.name)

ref_smd = os.path.join(out_dir, "ref.smd")
# select mesh+armature for export
bpy.ops.object.select_all(action='DESELECT')
for o in meshes:
    o.select_set(True)
if arm:
    arm.select_set(True)
    bpy.context.view_layer.objects.active = arm
elif meshes:
    bpy.context.view_layer.objects.active = meshes[0]

# export reference SMD
bpy.ops.export_scene.smd(filepath=ref_smd, export_scene=False)

# animations
seq_lines = []
if anims_dir and os.path.isdir(anims_dir):
    for fn in sorted(os.listdir(anims_dir)):
        if not fn.lower().endswith('.psa'):
            continue
        act_name = os.path.splitext(fn)[0]
        psa = os.path.join(anims_dir, fn)
        # import PSA via BST if supported
        try:
            # clear actions
            if arm:
                arm.animation_data_clear()
            bpy.ops.import_scene.smd(filepath=psa)  # may not work for psa
        except Exception as e:
            # try PSA-specific operator names
            imported = False
            for op_name in ('import_scene.psa', 'import_anim.psa'):
                mod, fnn = op_name.split('.')
                op = getattr(getattr(bpy.ops, mod, None), fnn, None)
                if op:
                    try:
                        op(filepath=psa)
                        imported = True
                        break
                    except Exception:
                        pass
            if not imported:
                print('WARN anim import failed:', psa, e)
                continue
        smd_out = os.path.join(out_dir, clean_name(act_name) + '.smd')
        bpy.ops.object.select_all(action='DESELECT')
        if arm: arm.select_set(True); bpy.context.view_layer.objects.active = arm
        for o in meshes: o.select_set(True)
        try:
            bpy.ops.export_scene.smd(filepath=smd_out, export_scene=False)
            seq_lines.append(f'$sequence "{clean_name(act_name)}" "{os.path.basename(smd_out)}" fps 30 activity ACT_VM_IDLE 1')
            print('ANIM exported', smd_out)
        except Exception as e:
            print('WARN anim export failed:', act_name, e)

if not seq_lines:
    seq_lines.append(f'$sequence "idle" "ref.smd" fps 30 activity ACT_VM_IDLE 1')

qc_path = os.path.join(out_dir, "model.qc")
qc = f'''$modelname "{model_name}"
$body studio "ref.smd"
$cdmaterials "{cdmaterials}"
$surfaceprop "weapon"
$contents "solid"

{chr(10).join(seq_lines)}
'''
open(qc_path, 'w', encoding='utf-8').write(qc)
print('QC written', qc_path)

# compile
import subprocess
r = subprocess.run([studiomdl, '-nop4', '-game', os.path.dirname(out_dir), qc_path], capture_output=True, text=True)
open(os.path.join(out_dir, 'studiomdl.log'), 'w', encoding='utf-8').write(r.stdout + '\n' + r.stderr)
print('STUDIOMDL rc=', r.returncode)
# also print tail
tail = (r.stdout + '\n' + r.stderr)[-2000:]
print(tail)
