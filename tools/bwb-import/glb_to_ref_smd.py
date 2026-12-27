import bpy, os, sys
argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
def arg(name, default=None):
    if name in argv:
        i = argv.index(name); return argv[i+1] if i+1 < len(argv) else default
    return default
mesh_path = arg('--mesh'); out_smd = arg('--out'); scale = float(arg('--scale','0.3937'))
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=mesh_path)
for o in list(bpy.data.objects):
    if o.type == 'MESH' and 'icosphere' in o.name.lower(): bpy.data.objects.remove(o, do_unlink=True)
arm = next((o for o in bpy.data.objects if o.type=='ARMATURE'), None)
meshes = [o for o in bpy.data.objects if o.type=='MESH']
for o in bpy.data.objects: o.select_set(True)
bpy.context.view_layer.objects.active = arm or meshes[0]
for o in bpy.data.objects: o.scale=(scale,scale,scale)
bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
def clean(n):
    s=''.join(c if (c.isalnum() or c in '_-') else '_' for c in n)[:63]; return s or 'bone'
if arm:
    for b in arm.data.bones: b.name=clean(b.name)
for m in meshes:
    m.name=clean(m.name)
    for vg in m.vertex_groups: vg.name=clean(vg.name)
for mat in bpy.data.materials: mat.name=clean(mat.name)
bones=[]; bone_index={}
if arm:
    def walk(bone,parent):
        idx=len(bones); bones.append((bone.name,parent)); bone_index[bone.name]=idx
        for c in bone.children: walk(c,idx)
    for b in arm.data.bones:
        if b.parent is None: walk(b,-1)
    for b in arm.data.bones:
        if b.name not in bone_index: idx=len(bones); bones.append((b.name,-1)); bone_index[b.name]=idx
else:
    bones=[('root',-1)]; bone_index['root']=0
os.makedirs(os.path.dirname(out_smd), exist_ok=True)
with open(out_smd,'w',newline='\n') as f:
    f.write('version 1\nnodes\n')
    for i,(name,parent) in enumerate(bones): f.write(f'  {i} "{name}" {parent}\n')
    f.write('end\nskeleton\ntime 0\n')
    if arm:
        for i,(name,parent) in enumerate(bones):
            b=arm.data.bones.get(name)
            if b is None: f.write(f'  {i} 0 0 0 0 0 0\n'); continue
            m = b.parent.matrix_local.inverted() @ b.matrix_local if b.parent else b.matrix_local
            loc=m.to_translation(); rot=m.to_euler('XYZ')
            f.write(f'  {i} {loc.x:.6f} {loc.y:.6f} {loc.z:.6f} {rot.x:.6f} {rot.y:.6f} {rot.z:.6f}\n')
    else: f.write('  0 0 0 0 0 0 0\n')
    f.write('end\ntriangles\n')
    for obj in meshes:
        dg=bpy.context.evaluated_depsgraph_get(); ev=obj.evaluated_get(dg); mesh=ev.to_mesh(); mesh.calc_loop_triangles()
        uv=mesh.uv_layers.active
        vgroups=obj.vertex_groups
        def vert_bone(vi):
            if not vgroups or not obj.data.vertices[vi].groups: return 0
            g=max(obj.data.vertices[vi].groups, key=lambda gg: gg.weight)
            return bone_index.get(vgroups[g.group].name,0)
        mat_name=(obj.data.materials[0].name if obj.data.materials else "material")
        for tri in mesh.loop_triangles:
            f.write(f'{mat_name}\n')
            for li,vi in zip(tri.loops, tri.vertices):
                bi=vert_bone(vi); co=mesh.vertices[vi].co; no=tri.normal; uvv=uv.data[li].uv if uv else (0.0,0.0)
                f.write(f'  {bi} {co.x:.6f} {co.y:.6f} {co.z:.6f} {no.x:.6f} {no.y:.6f} {no.z:.6f} {uvv[0]:.6f} {1.0-uvv[1]:.6f}\n')
        ev.to_mesh_clear()
    f.write('end\n')
print('WROTE', out_smd, 'bones=',len(bones),'meshes=',len(meshes))
