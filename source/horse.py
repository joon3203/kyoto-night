"""Quaternius 말(CC0)을 다듬는다: 매끈하게 나누고, 안장과 고삐를 얹고, 1.55배 실제 크기로"""
import bpy,numpy as np
from mathutils import Vector as V
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath='horse_src.glb')
arm=[o for o in bpy.data.objects if o.type=='ARMATURE'][0];me=[o for o in bpy.data.objects if o.type=='MESH' and len(o.data.vertices)>400][0]
for o in list(bpy.data.objects):
    if o.type=='MESH' and o is not me:bpy.data.objects.remove(o)
bpy.context.view_layer.objects.active=me;me.select_set(True)
bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.mesh.remove_doubles(threshold=.002);bpy.ops.object.mode_set(mode='OBJECT')
m=me.modifiers.new('s','SUBSURF');m.levels=1
while me.modifiers[0].name!='s':bpy.ops.object.modifier_move_up(modifier='s')
bpy.ops.object.modifier_apply(modifier='s')
for p in me.data.polygons:p.use_smooth=True
NM={'Main':'horse_main','Main_Dark':'horse_dark','Main_Light':'horse_light','Hooves':'horse_hoof','Hair':'horse_hair','Muzzle':'horse_muz','Eye_White':'horse_eye','Eye_Black':'horse_eye'}
for s in me.material_slots:s.material.name=NM.get(s.material.name.split('.')[0],s.material.name)
mw=me.matrix_world;P=np.array([mw@v.co for v in me.data.vertices]);print('bbox',P.min(0),P.max(0))
for b in arm.data.bones:
    if b.name in('Torso','Torso2','Torso3','Back','Head','Neck3','Neck1'):print(b.name,(arm.matrix_world@b.head_local)[:],(arm.matrix_world@b.tail_local)[:])

import bmesh
def drape(name,mat,cond,off,flare=0):
    d=me.data;F=[p for p in d.polygons if cond(np.mean([P[v] for v in p.vertices],0))]
    u=sorted({v for p in F for v in p.vertices});mp={v:i for i,v in enumerate(u)};R=mw.to_3x3()
    N=np.array([(R@d.vertices[v].normal).normalized() for v in u]);Q=P[u]+N*off
    if flare:Q[:,0]+=np.sign(Q[:,0])*np.clip(3.3-Q[:,2],0,1)*flare
    m=bpy.data.meshes.new(name);m.from_pydata([tuple(q) for q in Q],[],[[mp[v] for v in p.vertices] for p in F]);uv=m.uv_layers.new()
    for l in m.loops:uv.data[l.index].uv=(Q[l.vertex_index][1]*.5,Q[l.vertex_index][0]*.4+Q[l.vertex_index][2]*.4)
    mt=bpy.data.materials.get(mat) or bpy.data.materials.new(mat);mt.use_nodes=True;m.materials.append(mt);o=bpy.data.objects.new(name,m);bpy.context.scene.collection.objects.link(o)
    for g in me.vertex_groups:o.vertex_groups.new(name=g.name)
    for i,v in enumerate(u):
        for g in d.vertices[v].groups:o.vertex_groups[g.group].add([i],g.weight,'REPLACE')
    for p in m.polygons:p.use_smooth=True
    s=o.modifiers.new('t','SOLIDIFY');s.thickness=.05;s.offset=1
    return o
def tube(name,mat,pts,r,wt,n=8,close=False):
    vs=[];fs=[];M=len(pts);pts=[V(p) for p in pts]
    for i,p in enumerate(pts):
        a=pts[(i+1)%M] if close or i<M-1 else p;b=pts[i-1] if close or i else p;t=(a-b).normalized();x=t.cross(V((0,0,1)));x=x.normalized() if x.length>.05 else V((1,0,0));y=t.cross(x)
        rr=r[i] if isinstance(r,list) else r
        for k in range(n):an=6.2832*k/n;vs.append(p+x*np.cos(an)*rr+y*np.sin(an)*rr)
    for i in range(M if close else M-1):
        for k in range(n):j=(i+1)%M;fs.append([i*n+k,i*n+(k+1)%n,j*n+(k+1)%n,j*n+k])
    if not close:fs+= [list(range(n))[::-1],[(M-1)*n+k for k in range(n)]]
    m=bpy.data.meshes.new(name);m.from_pydata(vs,[],fs);m.uv_layers.new();mt=bpy.data.materials.get(mat) or bpy.data.materials.new(mat);mt.use_nodes=True;m.materials.append(mt);o=bpy.data.objects.new(name,m);bpy.context.scene.collection.objects.link(o)
    for p in m.polygons:p.use_smooth=True
    for i in range(M):
        for b,w in wt(i/(M-1 if M>1 else 1)).items():
            g=o.vertex_groups.get(b) or o.vertex_groups.new(name=b);g.add(list(range(i*n,i*n+n)),w,'REPLACE')
    return o
A=[drape('cloth','horse_cloth',lambda c:-.75<c[1]<.75 and c[2]>2.05 and abs(c[0])<.8,.035,.10),
   drape('seat','horse_saddle',lambda c:-.45<c[1]<.40 and c[2]>2.95,.10)]
T=lambda t:{'Torso2':1.}
for y,h in((-.52,.34),(.46,.30)): # 안장 앞뒤 테
    A.append(tube('arch','horse_saddle',[(x*.50,y+(.10 if y>0 else -.06)*(1-x*x),3.12+(h+.18)*(1-abs(x)**2.4)) for x in np.linspace(-1,1,13)],.075,T))
for s in(-1,1):
    A.append(tube('strap','horse_cord',[(s*.60,-.02,2.95),(s*.68,-.02,2.5),(s*.66,-.05,2.05)],.03,T));A.append(tube('stir','horse_iron',[(s*.66+.16*np.cos(a)*s*.4,-.05+.17*np.cos(a),1.90+.16*np.sin(a)) for a in np.linspace(0,6.28,13)[:-1]],.03,T,6,True))
H=lambda t:{'Head':1.}
k=lambda y:P[(abs(P[:,1]-y)<.12)&(P[:,2]>3.3)]
def ring(y,tilt=0.,g=.03):
    q=k(y);c=(q.max(0)+q.min(0))/2;r=(q.max(0)-q.min(0))/2;return [(c[0]+(r[0]+g)*np.cos(a),y+tilt*np.sin(a),c[2]+(r[2]+g)*np.sin(a)) for a in np.linspace(0,6.2832,17)[:-1]],c,r
r1,c1,e1=ring(-3.0,.10);A.append(tube('nose','horse_cord',r1,.028,H,6,True))
for s in(-1,1):A.append(tube('rein','horse_cord',[tuple(V((s*(e1[0]+.03),-3.0,c1[2]-.05)).lerp(V((s*.16,-.75,3.72)),t)+V((s*.26*np.sin(3.14*t),0,-.34*np.sin(3.14*t)))) for t in np.linspace(0,1,14)],.022,lambda t:{'Head':(1-t)**2,'Neck2':2*t*(1-t),'Torso3':t*t}))
for o in A:o.parent=arm;m=o.modifiers.new('a','ARMATURE');m.object=arm
bpy.context.view_layer.objects.active=A[0]
for o in A:
    bpy.context.view_layer.objects.active=o
    for m in list(o.modifiers):
        if m.type=='SOLIDIFY':
            while o.modifiers[0].name!=m.name:bpy.ops.object.modifier_move_up(modifier=m.name)
            bpy.ops.object.modifier_apply(modifier=m.name)
bpy.ops.object.select_all(action='DESELECT')
for o in A[1:]:o.select_set(True)
A[0].select_set(True);bpy.context.view_layer.objects.active=A[0];bpy.ops.object.join();A[0].name='Tack'
me.name='HorseBody';print([a.name for a in bpy.data.actions])
bpy.ops.export_scene.gltf(filepath='/home/claude/g/art/char/horse.glb',export_format='GLB',export_animations=True,export_animation_mode='ACTIONS',export_yup=True)
