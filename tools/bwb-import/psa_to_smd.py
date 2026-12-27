"""
Minimal ActorX PSA -> SMD animation converter.
Usage: python psa_to_smd.py <anim.psa> <skeleton.psa-or-ref.smd-bones> <out.smd> [--fps 30] [--name seq]
But easier: PSA contains its own bone names and keyframes. We need the reference skeleton bone order/names from the ref SMD.
Usage: python psa_to_smd.py --psa <file.psa> --ref <ref.smd> --out <out.smd> [--fps 30]
"""
import struct, sys, os, math

def arg(name, default=None):
    if name in sys.argv:
        i = sys.argv.index(name)
        return sys.argv[i+1] if i+1 < len(sys.argv) else default
    return default

psa_path = arg('--psa')
ref_path = arg('--ref')
out_path = arg('--out')
fps = float(arg('--fps', '30'))

def read_cstr(b, n=64):
    s = b.split(b'\x00', 1)[0]
    return s.decode('utf-8', errors='replace')

def parse_psa(path):
    data = open(path, 'rb').read()
    off = 0
    def unpack(fmt):
        nonlocal off
        sz = struct.calcsize(fmt)
        vals = struct.unpack_from(fmt, data, off)
        off += sz
        return vals
    # header chunk
    chunk_id, type_flag, data_size, data_count = unpack('<IIII')
    # bones
    bones = []
    for i in range(data_count):
        name = read_cstr(data[off:off+64]); off += 64
        flags, num_children, parent_index = unpack('<iii')
        # rotation quat (x,y,z,w), position, length, size xyz
        qx,qy,qz,qw, px,py,pz, length, sx,sy,sz = unpack('<fffffffffff')
        bones.append({'name':name,'parent':parent_index,'pos':(px,py,pz),'quat':(qx,qy,qz,qw)})
    # anim infos
    chunk_id, type_flag, data_size, data_count = unpack('<IIII')
    anims = []
    for i in range(data_count):
        name = read_cstr(data[off:off+64]); off += 64
        group = read_cstr(data[off:off+64]); off += 64
        total_bones, root_include, key_compression_style, key_quotum = unpack('<iiii')
        key_reduction, track_time, anim_rate, start_bone, first_raw_frame, num_raw_frames = unpack('<ffffii')
        anims.append({'name':name,'total_bones':total_bones,'anim_rate':anim_rate,'num_raw_frames':num_raw_frames})
    # keys
    chunk_id, type_flag, data_size, data_count = unpack('<IIII')
    keys = []
    for i in range(data_count):
        px,py,pz, qx,qy,qz,qw, time = unpack('<ffffffff')
        keys.append({'pos':(px,py,pz),'quat':(qx,qy,qz,qw),'time':time})
    return bones, anims, keys

def parse_ref_smd(path):
    bones = []
    in_nodes = False
    for line in open(path, 'r', errors='replace'):
        line=line.strip()
        if line == 'nodes': in_nodes=True; continue
        if line == 'end' and in_nodes: break
        if in_nodes:
            # id "name" parent
            parts = line.split(None, 1)
            if len(parts) < 2: continue
            bid = int(parts[0])
            rest = parts[1]
            # "name" parent
            if rest.startswith('"'):
                name = rest.split('"')[1]
                parent = int(rest.rsplit('"',1)[1].strip())
            else:
                sp = rest.split(); name=sp[0]; parent=int(sp[1])
            bones.append((bid,name,parent))
    return bones

def quat_to_euler(qx,qy,qz,qw):
    # Source SMD uses Euler angles in radians (pitch yaw roll-ish). Use common conversion.
    # convert quaternion to euler XYZ
    import math
    # roll (x-axis rotation)
    sinr_cosp = 2*(qw*qx + qy*qz)
    cosr_cosp = 1 - 2*(qx*qx + qy*qy)
    roll = math.atan2(sinr_cosp, cosr_cosp)
    sinp = 2*(qw*qy - qz*qx)
    if abs(sinp) >= 1:
        pitch = math.copysign(math.pi/2, sinp)
    else:
        pitch = math.asin(sinp)
    siny_cosp = 2*(qw*qz + qx*qy)
    cosy_cosp = 1 - 2*(qy*qy + qz*qz)
    yaw = math.atan2(siny_cosp, cosy_cosp)
    return (roll, pitch, yaw)

bones, anims, keys = parse_psa(psa_path)
ref_bones = parse_ref_smd(ref_path)
# map ref bone name -> ref bone id and psa bone index
psa_by_name = {b['name']: i for i,b in enumerate(bones)}
# assume single anim (common for one psa = one anim) or take first
if not anims:
    print('NO ANIMS'); sys.exit(1)
anim = anims[0]
num_bones = anim['total_bones']
num_frames = max(anim['num_raw_frames'], 1)

with open(out_path, 'w', newline='\n') as f:
    f.write('version 1\nnodes\n')
    for bid,name,parent in ref_bones:
        f.write(f'{bid} "{name}" {parent}\n')
    f.write('end\nskeleton\n')
    for frame in range(num_frames):
        f.write(f'time {frame}\n')
        for bid,name,parent in ref_bones:
            psa_idx = psa_by_name.get(name)
            if psa_idx is not None and psa_idx < num_bones:
                ki = frame * num_bones + psa_idx
                if ki < len(keys):
                    k = keys[ki]
                    px,py,pz = k['pos']
                    rx,ry,rz = quat_to_euler(*k['quat'])
                    f.write(f'{bid} {px:.6f} {py:.6f} {pz:.6f} {rx:.6f} {ry:.6f} {rz:.6f}\n')
                    continue
            f.write(f'{bid} 0 0 0 0 0 0\n')
    f.write('end\n')
print('WROTE', out_path, 'frames=', num_frames, 'bones=', len(ref_bones))
