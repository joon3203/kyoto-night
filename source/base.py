import bpy,json,gzip,math,numpy as np
from mathutils import Matrix,Vector,Quaternion
from mathutils.bvhtree import BVHTree
MH='/home/claude/dl/mh/'
def load_mh(muscle=.35,asian=1.0,female=False,height=1.73):
    V=[];UV=[];F=[];FU=[];G=[];g=''
    for l in open(MH+'base.obj'):
        s=l.split()
        if not s: continue
        if s[0]=='v': V.append([float(x) for x in s[1:4]])
        elif s[0]=='vt': UV.append([float(x) for x in s[1:3]])
        elif s[0]=='g': g=s[1]
        elif s[0]=='f':
            q=[x.split('/') for x in s[1:]]; F.append([int(x[0])-1 for x in q]); FU.append([int(x[1])-1 if len(x)>1 and x[1] else 0 for x in q]); G.append(g)
    V=np.array(V)
    def tgt(p,w):
        for l in gzip.open(MH+p,'rt'):
            s=l.split()
            if len(s)==4 and s[0][0]!='#': V[int(s[0])]+=w*np.array([float(x) for x in s[1:]])
    if female: tgt('targets/macrodetails/asian-female-young.target.gz',asian)
    else: tgt('targets/macrodetails/asian-male-young.target.gz',asian)
    tgt('targets/macrodetails/universal-male-young-maxmuscle-averageweight.target.gz',muscle)
    P=np.stack([V[:,0],-V[:,2],V[:,1]],1)*.1
    groups={}
    for f,gg in zip(F,G): groups.setdefault(gg,set()).update(f)
    zmin=P[list(groups['body']),2].min(); P[:,2]-=zmin
    H=P[list(groups['body']),2].max(); P*=height/H
    return P,np.array(UV),F,FU,G,groups
def rig(P,groups,name='rig'):
    d=json.load(open(MH+'rigs/standard/rig.game_engine.json'))
    def pt(e):
        st=e['strategy']
        if st=='CUBE': return P[list(groups[e['cube_name']])].mean(0)
        if 'vertex_index' in e and st=='VERTEX': return P[e['vertex_index']]
        if 'vertex_indices' in e: return P[e['vertex_indices']].mean(0)
        raise Exception(e)
    arm=bpy.data.armatures.new(name);o=bpy.data.objects.new(name,arm);bpy.context.collection.objects.link(o)
    bpy.context.view_layer.objects.active=o;bpy.ops.object.mode_set(mode='EDIT')
    for n,b in d.items():
        e=arm.edit_bones.new(n);e.head=pt(b['head']);e.tail=pt(b['tail']);e.roll=b['roll']
        if (e.tail-e.head).length<.005:e.tail=e.head+Vector((0,0,.05))
    for n,b in d.items():
        if b.get('parent'): arm.edit_bones[n].parent=arm.edit_bones[b['parent']]
    bpy.ops.object.mode_set(mode='OBJECT')
    return o
def weights():
    w=json.load(open(MH+'rigs/standard/weights.game_engine.json'))['weights'];out={}
    for b,l in w.items():
        for i,x in l: out.setdefault(i,{})[b]=x
    return out
def wmat(W,names,n):
    A=np.zeros((n,len(names)))
    for i,d in W.items():
        if i<n:
            for b,x in d.items(): A[i,names.index(b)]=x
    s=A.sum(1,keepdims=True);s[s==0]=1
    return A/s
def mesh(name,verts,faces,uvs=None,mat=None,smooth=True):
    m=bpy.data.meshes.new(name);m.from_pydata([tuple(v) for v in verts],[],[tuple(f) for f in faces]);
    if uvs is not None:
        l=m.uv_layers.new(name='UVMap');k=0
        flat=[]
        for f in uvs:
            for q in f: flat+=[q[0],q[1]]
        l.data.foreach_set('uv',flat)
    m.update();o=bpy.data.objects.new(name,m);bpy.context.collection.objects.link(o)
    if mat: m.materials.append(mat)
    if smooth: m.polygons.foreach_set('use_smooth',[True]*len(m.polygons))
    return o
def skin(o,rigo,A,names):
    A=np.where(A<.01,0,A)
    # 최대 4뼈
    idx=np.argsort(-A,1)[:,4:];B=A.copy();np.put_along_axis(B,idx,0,1);B/=np.maximum(B.sum(1,keepdims=True),1e-9)
    for j,n in enumerate(names):
        vi=np.nonzero(B[:,j])[0]
        if len(vi)==0: continue
        g=o.vertex_groups.new(name=n)
        for i in vi: g.add([int(i)],float(B[i,j]),'REPLACE')
    m=o.modifiers.new('a','ARMATURE');m.object=rigo;o.parent=rigo
def render(path,cam,look,res=(700,700),spp=24,lens=50):
    s=bpy.context.scene;s.render.engine='CYCLES';s.cycles.device='CPU';s.cycles.samples=spp;s.cycles.use_denoising=True
    c=bpy.data.objects.get('cam') or bpy.data.objects.new('cam',bpy.data.cameras.new('cam'))
    if c.name not in s.collection.objects: s.collection.objects.link(c)
    c.location=cam;c.data.lens=lens;c.rotation_euler=(Vector(look)-Vector(cam)).to_track_quat('-Z','Y').to_euler();s.camera=c
    if not bpy.data.objects.get('sun'):
        for n,e,r in(('sun',3.5,(.7,.2,.6)),('fill',1.2,(1.0,-.4,-2.3))):
            l=bpy.data.objects.new(n,bpy.data.lights.new(n,'SUN'));l.data.energy=e;l.data.angle=.2;l.rotation_euler=r;s.collection.objects.link(l)
        w=bpy.data.worlds.new('w');s.world=w;w.use_nodes=True;w.node_tree.nodes['Background'].inputs[0].default_value=(.35,.4,.5,1);w.node_tree.nodes['Background'].inputs[1].default_value=.5
    s.render.resolution_x,s.render.resolution_y=res;s.render.filepath=path;s.render.image_settings.file_format='JPEG';bpy.ops.render.render(write_still=True)
