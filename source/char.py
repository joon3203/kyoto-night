import sys,pickle;sys.path.insert(0,'/home/claude/w');from base import *
from math import sin,cos,pi
WHO=sys.argv[1];PREV='-p' in sys.argv
bpy.ops.wm.read_factory_settings(use_empty=True)
P,UV,F,FU,G,gr=load_mh(.45 if WHO in('hero','soma') else 0. if WHO=='haru' else .3,1.,WHO=='haru',1.60 if WHO=='haru' else 1.78 if WHO=='soma' else 1.73);FEM=WHO=='haru'
R=rig(P,gr);names=[b.name for b in R.data.bones];W=weights();WA=wmat(W,names,len(P))
J={b.name:(np.array(b.head_local),np.array(b.tail_local)) for b in R.data.bones}
if '-j' in sys.argv:
    for k in ('pelvis','spine_01','spine_02','spine_03','neck_01','head','clavicle_l','upperarm_l','lowerarm_l','hand_l','thigh_l','calf_l','foot_l','ball_l'):print(k,J[k][0].round(3),J[k][1].round(3))
rs=np.random.RandomState(3)
COL={'skin':(.62,.41,.29),'hair':(.02,.02,.025),'eye':(.9,.9,.9),'kimono':(.11,.13,.22) if WHO=='hero' else (.09,.09,.11),'hakama':(.07,.08,.13) if WHO=='hero' else (.2,.21,.26),'haori':(.33,.68,.78),'white':(.85,.84,.8),'obi':(.35,.05,.04),'wrap':(.12,.12,.15),'straw':(.5,.37,.17),'steel':(.8,.83,.88),'saya':(.03,.02,.03),'gold':(.7,.5,.2),'tabi':(.82,.8,.75) if WHO!='hero' else (.06,.06,.08),'cord':(.12,.1,.16),'scarf':(.6,.06,.04)}
COL['wood']=(.18,.11,.07);COL['flower']=(.75,.12,.10);COL['w_kimono']=(.62,.30,.20)
if FEM: COL.update(kimono=(.62,.34,.24),obi=(.16,.20,.30),skin=(.70,.50,.39))
if WHO=='man': COL.update(kimono=(.20,.24,.32),hakama=(.12,.12,.14))
if WHO=='soma': COL.update(haori=(.86,.88,.90),hakama=(.10,.13,.24))
if WHO=='spear': COL.update(haori=(.10,.20,.22),hakama=(.14,.13,.13))
if WHO=='bow': COL.update(kimono=(.24,.16,.12),hakama=(.13,.11,.10))
if WHO=='cap': COL.update(haori=(.08,.08,.11),hakama=(.12,.12,.14))
mats={}
def M(n):
    if n not in mats:
        m=bpy.data.materials.new(n);m.use_nodes=True;b=m.node_tree.nodes['Principled BSDF'];b.inputs['Base Color'].default_value=(*COL[n],1);b.inputs['Roughness'].default_value=.3 if n in('steel','saya') else .8;b.inputs['Metallic'].default_value=1. if n in('steel','gold') else 0;mats[n]=m
        if n in('skin','eye'):
            a=m.node_tree.nodes.new('ShaderNodeVertexColor');a.layer_name='Color';m.node_tree.links.new(a.outputs[0],b.inputs['Base Color'])
            if n=='skin':b.inputs['Roughness'].default_value=.5
    return mats[n]
def noise3(p,f,seed=0):
    r=np.random.RandomState(seed);o=np.zeros(len(p))
    for k in range(7):
        d=r.normal(size=3);d/=np.linalg.norm(d);o+=np.sin(p@(d*f*(1+.45*r.rand()))*6.28+r.rand()*6.28)
    return o/7
objs=[]
def add(name,V,Fc,uvs,mat,A,smooth=True):
    o=mesh(name,V,Fc,uvs,M(mat),smooth);skin(o,R,A,names);objs.append(o);return o
def sub(gname,cond=None):
    """그룹 면을 부분 추출"""
    fs=[i for i,g in enumerate(G) if (g in gname) and (cond is None or cond(F[i]))]
    used=sorted({v for i in fs for v in F[i]});mp={v:k for k,v in enumerate(used)}
    return np.array(used),[[mp[v] for v in F[i]] for i in fs],[[UV[u] for u in FU[i]] for i in fs]
def subdiv(V,Fc,uvs,A,n=1):
    o=mesh('t',V,Fc,uvs);
    for j,nm in enumerate(names): 
        vi=np.nonzero(A[:,j])[0]
        if len(vi):
            g=o.vertex_groups.new(name=nm)
            for i in vi:g.add([int(i)],float(A[i,j]),'REPLACE')
    m=o.modifiers.new('s','SUBSURF');m.levels=n;m.boundary_smooth='PRESERVE_CORNERS'
    dg=bpy.context.evaluated_depsgraph_get();e=o.evaluated_get(dg).to_mesh()
    V2=np.array([v.co[:] for v in e.vertices]);F2=[list(p.vertices) for p in e.polygons];l=e.uv_layers[0].data;U2=[[tuple(l[i].uv) for i in p.loop_indices] for p in e.polygons]
    gi={g.index:names.index(g.name) for g in o.vertex_groups};A2=np.zeros((len(V2),len(names)))
    for i,v in enumerate(e.vertices):
        for g in v.groups:A2[i,gi[g.group]]=g.weight
    bpy.data.objects.remove(o);return V2,F2,U2,A2
def smooth(V,Fc,it,keep=None):
    n=len(V);E=set()
    for f in Fc:
        for a,b in zip(f,f[1:]+f[:1]):E.add((min(a,b),max(a,b)))
    E=np.array(list(E));V=V.copy()
    for _ in range(it):
        S=np.zeros_like(V);c=np.zeros(n);np.add.at(S,E[:,0],V[E[:,1]]);np.add.at(S,E[:,1],V[E[:,0]]);np.add.at(c,E[:,0],1);np.add.at(c,E[:,1],1)
        N=S/np.maximum(c,1)[:,None];N=V*.45+N*.55
        if keep is not None:N[keep]=V[keep]
        V=N
    return V
def normals(V,Fc):
    N=np.zeros_like(V)
    for f in Fc:
        n=np.cross(V[f[1]]-V[f[0]],V[f[-1]]-V[f[0]]);N[f]+=n
    return N/np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9)
def uvw(V,Fc,s=4):
    """원통 전개 UV (미터 단위)"""
    c=np.array([0,V[:,1].mean()]);o=[]
    for f in Fc:
        a=[math.atan2(V[i][1]-c[1],V[i][0]) for i in f]
        if max(a)-min(a)>pi:a=[x+2*pi if x<0 else x for x in a]
        o.append([(x*.17*s,V[i][2]*s) for x,i in zip(a,f)])
    return o
def grid(rings,closed=True,s=4,lens=None):
    """고리들을 이어 면으로"""
    n=len(rings[0]);V=np.concatenate(rings);Fc=[];U=[];
    cu=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(np.vstack([rings[0],rings[0][:1]]),axis=0),axis=1))])
    cv=[0]
    for a,b in zip(rings,rings[1:]):cv.append(cv[-1]+np.linalg.norm(a-b,axis=1).mean())
    for i in range(len(rings)-1):
        for k in range(n if closed else n-1):
            q=(k+1)%n;Fc.append([i*n+k,i*n+q,(i+1)*n+q,(i+1)*n+k]);U.append([(cu[k]*s,cv[i]*s),(cu[k+1]*s,cv[i]*s),(cu[k+1]*s,cv[i+1]*s),(cu[k]*s,cv[i+1]*s)])
    return V,Fc,U
def Wt(n,d):
    A=np.zeros((n,len(names)))
    for k,v in d.items():A[:,names.index(k)]=v
    return A
#ss
ss=lambda a,b,x:np.clip((x-a)/(b-a),0,1)**2*(3-2*np.clip((x-a)/(b-a),0,1))
def bvh(V,Fc):return BVHTree.FromPolygons([tuple(v) for v in V],Fc)
# 살: 머리·목·손·발목
zn=J['neck_01'][0][2];hz=J['pelvis'][0][2];wl,wr=J['hand_l'][0],J['hand_r'][0]
hd=names.index('head');nk=names.index('neck_01')
armw=lambda f:WA[f][:,[names.index(b) for b in names if any(q in b for q in('hand','index','middle','ring','pinky','thumb','lowerarm'))]].sum(1).mean()
def keep(f):
    z=P[f][:,2].mean();return (z>zn-.09 or (z>zn-.31 and P[f][:,1].max()<.02 and abs(P[f][:,0]).max()<.012+.28*(z-zn+.29))) and abs(P[f][:,0]).max()<.16 or armw(f)>.5
u,Fs,Us=sub(['body'],keep);V=P[u];A=WA[u];V,Fs,Us,A=subdiv(V,Fs,Us,A)
_z=V[:,2];_k=ss(zn-.42,zn-.30,_z)*ss(zn-.03,zn-.10,_z)*ss(.20,.14,np.abs(V[:,0]));_y=np.maximum(V[:,1],-.088+.35*np.maximum(0,_z-(zn-.18))+.35*V[:,0]**2);V[:,1]=V[:,1]*(1-_k)+_y*_k
o=add('skin',V,Fs,Us,'skin',A)
head=V[A[:,hd]>.5];hc=head.mean(0);htop=head[:,2].max();eyel=P[list(gr['helper-l-eye'])].mean(0);eyer=P[list(gr['helper-r-eye'])].mean(0);ez=eyel[2]
nose=head[np.argmin(head[:,1])]
# 얼굴 채색
c=np.tile(np.array(COL['skin']),(len(V),1));n1=noise3(V,9,1);c*=(1+.06*n1)[:,None]
isH=A[:,hd]>.3
def blendc(m,col):
    global c
    c=c*(1-m[:,None])+np.array(col)*m[:,None]
d=lambda p,sx,sy,sz:np.exp(-(((V-np.array(p))/np.array([sx,sy,sz]))**2).sum(1))
mz=nose[2]-.034
blendc((.95 if FEM else .75)*d((0,nose[1]+.012,mz),.016 if FEM else .021,.03,.0065)*isH,(.62,.07,.06) if FEM else (.42,.17,.13))
for e in(eyel,eyer):
    blendc(.95*np.clip(1.6*d((e[0]*1.05,e[1]-.02,ez+.0225),.017,.04,.0026 if FEM else .0042),0,1)*isH,(.03,.025,.025));blendc(.45*d((e[0],e[1]-.015,ez),.021,.03,.012)*isH,(.3,.15,.11))
    blendc(.25*d((e[0]*1.3,e[1],mz+.02),.03,.05,.03)*isH,(.68,.33,.25))
blendc((0 if FEM else .33)*np.clip(ss(mz+.012,mz-.012,V[:,2])*ss(zn+.02,zn+.06,V[:,2])*ss(hc[1]+.02,hc[1]-.03,V[:,1]),0,1)*isH,(.3,.24,.22))
# 머리선
front=ss(hc[1]+.03,hc[1]-.07,V[:,1]);line=ez+.062*front-.005*(1-front)-.045*ss(hc[1],hc[1]+.07,V[:,1])
hair=np.clip((V[:,2]-line)/.007+.5+.5*noise3(V,60,5),0,1)*isH*(1-np.exp(-((np.abs(V[:,0])-.075)/.02)**2-((V[:,2]-ez+.01)/.03)**2-((V[:,1]-hc[1])/.03)**2))*(1-ss(.066,.072,np.abs(V[:,0]))*ss(ez+.03,ez+.02,V[:,2]))
blendc(hair,COL['hair'])
ca=o.data.color_attributes.new('Color','FLOAT_COLOR','POINT');ca.data.foreach_set('color',np.concatenate([c,1-hair[:,None]],1).ravel())
bb=bvh(V,Fs)
# 눈
for g in('helper-l-eye','helper-r-eye'):
    u,Fe,Ue=sub([g]);Ve=P[u];Ve,Fe,Ue,Ae=subdiv(Ve,Fe,Ue,WA[u]);Ae[:]=0;Ae[:,hd]=1;ec=Ve.mean(0);r=np.linalg.norm(Ve-ec,axis=1);q=(Ve-ec)/r[:,None];dt=-q[:,1]
    ce=np.tile([.75,.72,.68],(len(Ve),1));ce[dt>.86]=(.06,.03,.018);ce[dt>.972]=(.005,.005,.005)
    oe=add(g,Ve,Fe,Ue,'eye',Ae);a=oe.data.color_attributes.new('Color','FLOAT_COLOR','POINT');a.data.foreach_set('color',np.concatenate([ce,np.ones((len(Ve),1))],1).ravel())
# 머리카락 덩어리 + 상투
sel=hair>.55;fh=[f for f in Fs if all(sel[i] for i in f)];us=sorted({i for f in fh for i in f});mp={v:i for i,v in enumerate(us)}
if fh:
    Vh=V[us];Nh=normals(V,Fs)[us];edge=np.clip(hair[us]*2-1.1,0,1);Vh=Vh+Nh*(.012*edge+.002*np.sin(np.arctan2(Vh[:,0],Vh[:,2]-htop+.1)*55))[:,None];Fh=[[mp[i] for i in f] for f in fh]
    add('hair',Vh,Fh,uvw(Vh,Fh,6),'hair',Wt(len(Vh),{'head':1}))
    rg=[]
    for t in (np.linspace(0,1,14) if WHO in('sh','cap','man') else [.3,.31]):
        cy=hc[1]+.075-.10*t;cz=htop+.004+.034*sin(pi*min(1,t*1.15));rr=.016*(1-.35*t)*(.75 if .2<t<.34 else 1)*(1 if t<.98 else .25)
        rg.append(np.array([[rr*1.15*cos(a),cy,cz+rr*sin(a)] for a in np.linspace(0,2*pi,12,endpoint=False)]))
    v,f,uu=grid(rg);add('topknot',v,f,uu,'hair',Wt(len(v),{'head':1}))
if FEM: # 틀어 올린 머리
    def ball(c_,rx,ry,rz,mat,nm,n=14,rib=0):
        rg=[np.array([[c_[0]+rx*sin(t)*cos(a)*(1+rib*sin(a*9)),c_[1]+ry*sin(t)*sin(a)*(1+rib*sin(a*9)),c_[2]+rz*cos(t)] for a in np.linspace(0,2*pi,20,endpoint=False)]) for t in np.linspace(.02,pi-.02,n)];v,f,uu=grid(rg[::-1]);add(nm,v,f,uu,mat,Wt(len(v),{'head':1}))
    ball((0,hc[1]+.045,htop+.006),.062,.066,.040,'hair','bun1',rib=.03);ball((0,hc[1]+.092,htop-.055),.050,.045,.052,'hair','bun2',rib=.03)
    for sx in(1,-1):ball((sx*.070,hc[1]+.005,ez+.035),.026,.052,.046,'hair','side%d'%sx,rib=.03)
    ball((0,hc[1]-.055,htop-.022),.060,.044,.034,'hair','front',rib=.03)
    for k,(x,y,z) in enumerate(((.055,.02,.018),(.070,.035,.008),(.060,.042,.026),(.075,.018,.026))):ball((x,hc[1]+y,htop+z-.01),.014,.014,.012,'flower','fl%d'%k,8,.2)
    rg=[np.array([[-.10+.17*t,hc[1]+.05+.003*cos(a),htop+.022+.003*sin(a)+.01*t] for a in np.linspace(0,2*pi,6,endpoint=False)]) for t in np.linspace(0,1,4)];v,f,uu=grid(rg);add('kanzashi',v,f,uu,'gold',Wt(len(v),{'head':1}))
if WHO=='soma': # 묶은 긴 머리
    rg=[]
    for t in np.linspace(0,1,18):
        y=hc[1]+.125+.07*sin(t*2.2);z=htop-.015-.42*t**1.15+.03*sin(t*3.1);rr=(.018+.020*sin(pi*min(1,t*1.1)))*(1-.55*t);rg.append(np.array([[rr*1.25*cos(a)*(1+.10*sin(a*7)),y+rr*sin(a),z] for a in np.linspace(0,2*pi,16,endpoint=False)]))
    v,f,uu=grid(rg[::-1]);t=np.clip((htop-v[:,2])/.42,0,1);add('tail',v,f,uu,'hair',Wt(len(v),{'head':1-.75*t,'neck_01':.45*t,'spine_03':.30*t}))
# 몸통 옷
ti=lambda f:P[f][:,2].min()>hz-.10 and WA[f][:,[names.index(x) for x in('lowerarm_l','lowerarm_r','hand_l','hand_r')]].sum(1).max()<.25 and WA[f][:,[hd]].sum(1).max()<.4
u,Ft,Ut=sub(['helper-tights'],ti);Vt=P[u];At=WA[u]
Vt,Ft,Ut,At=subdiv(Vt,Ft,Ut,At)
_z=Vt[:,2];_k=ss(zn-.42,zn-.30,_z)*ss(zn-.05,zn-.12,_z)*ss(.20,.14,np.abs(Vt[:,0]));_y=np.maximum(Vt[:,1],-.098+.35*np.maximum(0,_z-(zn-.18))+.35*Vt[:,0]**2);Vt[:,1]=Vt[:,1]*(1-_k)+_y*_k
bt0=bvh(Vt,Ft)
def shell(off,it,vneck,name,mat,wr=.004,vz=.30,hw=.42):
    Vs=smooth(Vt,Ft,it);Ns=normals(Vs,Ft)
    if (Ns[:,1]*(Vs[:,1]-Vs[:,1].mean())).sum()<0:Ns=-Ns
    armk=ss(.17,.26,np.abs(Vs[:,0]))
    V=Vs+Ns*(off*(1-(.35 if off<.03 else 0)*armk))[:,None];zz=V[:,2]
    fold=np.sin((V[:,0]*np.sign(V[:,0])*1.2+zz*.55)*95+3*noise3(V,3,2))*ss(zn-.02,zn-.25,zz)
    V=V+Ns*(wr*(.7*noise3(V*[1,1,.45],7,8)+.45*fold))[:,None]
    full=bvh(V,Ft);sl=zn-vz
    def ok(f):
        q=V[f].mean(0)
        if q[2]>zn-.004+.02*(q[1]>-.02) and q[1]>J['neck_01'][0][1]:return np.hypot(q[0],q[1]-J['neck_01'][0][1])>.078
        return not(q[1]<J['neck_01'][0][1] and abs(q[0])<vneck*(q[2]-(zn-vz)))
    Fk=[f for f in Ft if ok(f)]
    us=sorted({i for f in Fk for i in f});mp={v:i for i,v in enumerate(us)};Fk=[[mp[i] for i in f] for f in Fk];V=V[us]
    cnt={}
    for f in Fk:
        for a,b in zip(f,f[1:]+f[:1]):cnt[(min(a,b),max(a,b))]=cnt.get((min(a,b),max(a,b)),0)+1
    for i in {i for e,c_ in cnt.items() if c_==1 for i in e}:
        q=V[i]
        if q[1]<J['neck_01'][0][1] and sl<q[2]<zn-.01 and abs(q[0])<.12:V[i][0]=np.sign(q[0])*max(.0,vneck*(q[2]-sl))
    add(name,V,Fk,uvw(V,Fk),mat,At[us]);return V,Fk,full
def ray(b,z,ang,r0=.5,c=(0,0)):
    d=Vector((cos(ang),sin(ang),0));h=b.ray_cast(Vector((c[0],c[1],z))+d*r0,-d);return np.array(h[0]) if h[0] else None
def band(b,z,h,off,n,mat,name,wd,tilt=0,c=(0,0),r0=.5,bul=.3):
    pts=[]
    for a in np.linspace(0,2*pi,n,endpoint=False):
        p=ray(b,z+tilt*sin(a),a,r0,c);pts.append(p if p is not None else (pts[-1] if pts else np.array([c[0]+.1*cos(a),c[1]+.1*sin(a),z])))
    pts=np.array(pts);cc=np.array([c[0],c[1]]);D=pts[:,:2]-cc;L=np.linalg.norm(D,axis=1,keepdims=True)
    for _ in range(4):L=np.maximum(L,(np.roll(L,1,0)+np.roll(L,-1,0))/2)
    D=D/np.linalg.norm(D,axis=1,keepdims=True);rg=[]
    for t,o2 in((-1,-.006),(-1,off*.7),(-.5,off*(1+bul*.5)),(0,off*(1+bul)),(.5,off*(1+bul*.5)),(1,off*.7),(1,-.006)):
        q=np.zeros((n,3));q[:,:2]=cc+D*(L+o2);q[:,2]=pts[:,2]+t*h/2;rg.append(q)
    v,f,uu=grid(rg);A=wd(v) if callable(wd) else Wt(len(v),wd);add(name,v,f,uu,mat,A);return pts
def near(V,k=1):
    """가장 가까운 몸 옷 정점의 가중치"""
    from mathutils.kdtree import KDTree
    global _kd
    try:_kd
    except NameError:
        _kd=KDTree(len(Vt));[_kd.insert(Vector(v),i) for i,v in enumerate(Vt)];_kd.balance()
    return np.array([np.mean([At[i] for _,i,_ in _kd.find_n(Vector(v),6)],0) for v in V])
def collar(b,vz,hw,mat,name,off,over=True):
    """목 뒤에서 가슴으로 교차하는 깃"""
    ny=J['neck_01'][0][1]
    for s in((1,-1) if over else(1,-1)):
        path=[]
        for t in np.linspace(0,1,26):
            if t<.35:
                a=pi/2-s*(t/.35)*pi*.52;path.append([.077*cos(a),ny+.004+.066*sin(a),zn+.034-.03*(t/.35)])
            else:
                k=(t-.35)/.65;x=s*(.074+(-.075 if over else .02)*k**.9*(1.45 if over else 1));path.append([x,-1,zn+.004-(vz+.03)*k])
        L=[];O=[]
        for p in path:
            p=np.array(p)
            if p[1]==-1:
                h=b.ray_cast(Vector((p[0],-.5,p[2])),Vector((0,1,0)));y=h[0][1] if h[0] else -.06
                h2=bb.ray_cast(Vector((p[0],-.5,p[2])),Vector((0,1,0)));y=min(y,h2[0][1] if h2[0] else 1);p[1]=y-(off if s>0 else off*.55)
            L.append(p)
        L=np.array(L);
        for _ in range(3):L[1:-1]=(L[:-2]+2*L[1:-1]+L[2:])/4
        T=np.gradient(L,axis=0);T/=np.linalg.norm(T,axis=1,keepdims=True)
        out=L-np.array([0,ny+.01,0]);out[:,2]=0;out/=np.linalg.norm(out,axis=1,keepdims=True)
        w=np.cross(T,out)*s;w/=np.linalg.norm(w,axis=1,keepdims=True);hh=hw/2
        rg=[]
        for i in range(len(L)):
            o_=out[i];p=L[i]+w[i]*hh*.35;rg.append(np.array([p-w[i]*hh,p-w[i]*hh+o_*.009,p+o_*.012,p+w[i]*hh+o_*.007,p+w[i]*hh-o_*.004,p-o_*.004]))
        v,f,uu=grid(rg);A=near(v);add(name+str(s),v,f,uu,mat,A)
def sleeve(side,mat,name,r1,drop,t1,thick=.05,start=-.045,off=0):
    S,E=J['upperarm_'+side][0],J['lowerarm_'+side][0];Wr=J['hand_'+side][0];sx=1 if side=='l' else -1
    d1=(E-S)/np.linalg.norm(E-S);d2=(Wr-E)/np.linalg.norm(Wr-E);L1=np.linalg.norm(E-S);L2=np.linalg.norm(Wr-E);rg=[];ts=[]
    n=36;T=np.linspace(start,(L1+L2*t1),20)
    for t in T:
        p=S+d1*t if t<L1 else E+d2*(t-L1);k=ss(L1-.06,L1+.06,t);d=d1*(1-k)+d2*k;d/=np.linalg.norm(d)
        dn=np.array([0,0,-1.])-d*(-d[2]);dn/=np.linalg.norm(dn);bn=np.cross(d,dn);q=(t-start)/(T[-1]-start)
        r=.083+off+(r1-.083-off)*ss(0,.6,q);dr=drop*ss(.05,.75,q);ring=[]
        for a in np.linspace(0,2*pi,n,endpoint=False):
            up=cos(a);sd=sin(a);yy=r*max(up,0)*.92 if up>0 else -(r+dr)*abs(up)**.6*np.sign(-up)
            wd=(r*(1-ss(0,.75,q)*(1-thick/r)*(0 if up>0 else .8)))*sd*(1 if up>-.4 else 1)
            wob=.006*sin(a*5+t*31+sx)+.004*sin(t*70+a*2)
            ring.append(p-dn*yy+bn*(wd+wob*(.4+q)))
        rg.append(np.array(ring));ts+=[t]*n
    v,f,uu=grid(rg);ts=np.array(ts);k=ss(L1-.07,L1+.07,ts);k0=ss(.10,.0,ts)
    A=Wt(len(v),{'upperarm_'+side:1-k,'lowerarm_'+side:k});A=A*(1-k0[:,None])+near(v)*k0[:,None]
    # 소매 안쪽 테두리
    o=add(name,v,f,uu,mat,A);return v
def loft(b,z0,z1,fl,n,mat,name,gap=0,off=.004,sway=.45,rings=12,pl=0):
    c0=[];A0=np.linspace(-pi/2+gap,1.5*pi-gap,n) if gap else np.linspace(0,2*pi,n,endpoint=False)
    for a in A0:
        p=ray(b,z0,a,.5,(0,.0));c0.append(np.hypot(p[0],p[1]) if p is not None else .15)
    c0=np.array(c0)
    for _ in range(3):c0=np.maximum(c0,(np.roll(c0,1)+np.roll(c0,-1))/2) if not gap else c0
    rg=[]
    for t in np.linspace(0,1,rings):
        fold=.013*t*(np.sin(A0*9+.6)+.6*np.sin(A0*17+2))+pl*t*np.abs(np.sin(A0*13));z=z0+(z1-z0)*t;_t=np.clip((hz+.115-z)/.235,0,1.5);_e=ss(0,1,_t)+max(0,_t-1)*.5;_r=1/np.sqrt((np.cos(A0)/(.150+.078*_e))**2+(np.sin(A0)/(.123+.055*_e))**2)+.016;r=np.maximum(c0+off+fl*t**.9,_r)+fold;rg.append(np.stack([r*np.cos(A0),r*np.sin(A0)*(1+.10*t),np.full(n,z)+.01*t*np.sin(A0*4)],1))
    v,f,uu=grid(rg,not gap);t=np.repeat(np.linspace(0,1,rings),n);k=sway*ss(0,.8,t);lr=ss(-.09,.09,v[:,0])
    add(name,v,f,uu,mat,Wt(len(v),{'pelvis':(1-k),'thigh_l':k*lr,'thigh_r':k*(1-lr)}));return v
def legs(kind):
    top=hz+.03
    for s,sd in((1,'l'),(-1,'r')):
        H,K,An=J['thigh_'+sd][0],J['calf_'+sd][0],J['foot_'+sd][0];rg=[];zs=[];zb=.055 if kind=='wide' else An[2]-.02
        for z in np.linspace(hz-.045,zb,26):
            t=(H[2]-z)/(H[2]-zb);cx=np.interp(z,[An[2],K[2],H[2]],[An[0],K[0],H[0]]);cy=np.interp(z,[An[2],K[2],H[2]],[An[1],K[1],H[1]])
            if kind=='wide':rx=.108+.05*t;ry=.125+.055*t;cx+=s*.02*t;cy-=.01
            else:
                rx=np.interp(z,[An[2],An[2]+.12,K[2]-.05,K[2]+.10,H[2]],[.047,.062,.082,.132,.112]);ry=rx*1.08;cy+=.012*ss(An[2],K[2],z)
            ring=[]
            for a in np.linspace(0,2*pi,56,endpoint=False):
                fr=max(0,-sin(a));am=(.017*ss(0,.3,t) if kind=='wide' else .007*ss(K[2]-.08,K[2]+.05,z));p=((a*56/(2*pi)/5.6)%1)
                f_=am*(1-p)*(1.1 if fr>.2 else .55)+.004*sin(a*3+z*22+s)
                x=cx+(rx+f_)*cos(a);
                if x*s<.004:x=.004*s
                ring.append([x,cy+(ry+f_)*sin(a),z])
            rg.append(np.array(ring));zs+=[z]*56
        v,f,uu=grid(rg);zs=np.array(zs);k=ss(K[2]+.09,K[2]-.09,zs);h=.75*ss(H[2]-.12,H[2]+.02,zs);ft=ss(An[2]+.05,An[2]-.06,zs)*.5
        add('hakama_'+sd,v,f,uu,'hakama',Wt(len(v),{'pelvis':h,'thigh_'+sd:(1-h)*(1-k),'calf_'+sd:(1-h)*k*(1-ft),'foot_'+sd:(1-h)*k*ft}))
        if kind!='wide': # 각반
            rg=[]
            for z in np.linspace(K[2]-.05,An[2]-.015,40):
                cx=np.interp(z,[An[2],K[2]],[An[0],K[0]]);cy=np.interp(z,[An[2],K[2]],[An[1],K[1]])+.012*ss(An[2],K[2],z);r=np.interp(z,[An[2]-.02,An[2]+.12,K[2]-.05],[.05,.064,.087])+.0035*((z*28)%1)
                rg.append(np.array([[cx+r*cos(a),cy+r*1.08*sin(a),z+.006*cos(a)] for a in np.linspace(0,2*pi,24,endpoint=False)]))
            v,f,uu=grid(rg);add('kyahan_'+sd,v,f,uu,'wrap',Wt(len(v),{'calf_'+sd:1}))
    # 골반
    n=64;rg=[];A0=np.linspace(0,2*pi,n,endpoint=False)
    for t in np.linspace(0,1,9):
        z=hz+.115-.235*t;rx=.142+.075*ss(0,1,t);ry=.115+.05*ss(0,1,t);w=.006*np.abs(np.sin(A0*14))*t;rg.append(np.stack([(rx+w)*np.cos(A0),(ry+w)*np.sin(A0)+.004,np.full(n,z)-.02*t*np.abs(np.cos(A0))],1))
    v,f,uu=grid(rg);k=.55*ss(hz+.02,hz-.13,v[:,2]);lr=ss(-.07,.07,v[:,0]);add('hakama_top',v,f,uu,'hakama',Wt(len(v),{'pelvis':1-k,'thigh_l':k*lr,'thigh_r':k*(1-lr)}))
def feet():
    for sd in 'lr':
        fi=[names.index('foot_'+sd),names.index('ball_'+sd),names.index('calf_'+sd)]
        u,Fq,Uq=sub(['body'],lambda f:WA[f][:,fi].sum(1).min()>.9 and P[f][:,2].max()<J['foot_'+sd][0][2]+.09)
        V=P[u];V=smooth(V,Fq,13);V=V+normals(V,Fq)*.005;V[:,2]=np.maximum(V[:,2],.012);add('tabi_'+sd,V,Fq,uvw(V,Fq),'tabi',WA[u])
        q=V[V[:,2]<.05];cx=q[:,0].mean();y0,y1=q[:,1].min()-.008,q[:,1].max()+.008;rg=[]
        for z in(.0,.0,.013,.013):
            ring=[]
            for a in np.linspace(0,2*pi,28,endpoint=False):
                yy=sin(a);w=.046*(1-.22*max(0,yy));ring.append([cx+(0 if len(rg) in(0,3) else 1)*w*cos(a),(y0+y1)/2+(0 if len(rg) in(0,3) else 1)*(y1-y0)/2*yy,z])
            rg.append(np.array(ring))
        v,f,uu=grid(rg);k=ss((y0*.62+y1*.38)+.02,(y0*.62+y1*.38)-.02,v[:,1]);add('zori_'+sd,v,f,uu,'straw',Wt(len(v),{'foot_'+sd:1-k,'ball_'+sd:k}))
def frame(a,b,up):
    x=(b-a)/np.linalg.norm(b-a);y=up-x*(up@x);y/=np.linalg.norm(y);return x,y,np.cross(x,y)
def sword(org,d,edge,wd,pre,L=.70,blade=True,scab=False,hl=.24):
    """org=츠바 위치, d=칼끝 방향, edge=날 방향"""
    d=d/np.linalg.norm(d);e=edge-d*(edge@d);e/=np.linalg.norm(e);n=np.cross(d,e);k=len(objs)
    cur=lambda t:-e*.018*(t/.7)**2
    def tube(prof,mat,name,m=16):
        rg=[np.array([org+d*t+cur(max(t,0))+e*(re*cos(a))+n*(rn*sin(a)) for a in np.linspace(0,2*pi,m,endpoint=False)]) for t,re,rn in prof];v,f,uu=grid(rg,s=8);add(pre+name,v,f,uu,mat,Wt(len(v),wd))
    pr=[(-hl,.001,.001),(-hl,.0165,.0125),(-hl+.012,.0175,.0135)]+[(t,.0155+.0014*((t*46)%1>.5),.0115+.0014*((t*46)%1>.5)) for t in np.linspace(-hl+.02,-.012,26)]
    tube(pr,'cord','tsuka');tube([(-hl-.002,.001,.001),(-hl-.002,.0172,.0134),(-hl+.016,.0176,.0138),(-hl+.016,.001,.001)],'gold','kashira')
    tube([(-.006,.001,.001),(-.006,.038,.036),(.0,.039,.037),(.0,.001,.001)],'gold','tsuba',28)
    if blade:
        rg=[]
        for t in np.linspace(0,L,26):
            q=min(1,(L-t)/.045);w=.0148*(.22+.78*q**.6)*(1-.12*t/L);c0=org+d*t+cur(t);sp=c0-e*w;ed=c0+e*(w*(2*q**.5-1) if q<1 else w);th=.0034*q**.5+.0003
            rg.append(np.array([sp,c0-e*w*.35+n*th,ed,c0-e*w*.35-n*th]))
        v,f,uu=grid(rg,s=1);uu=[[(i/25,j) for i,j in((a//4,0 if a%4==0 else(.5 if a%4!=2 else 1)) for a in q)] for q in f];add(pre+'blade',v,f,uu,'steel',Wt(len(v),wd),True)
    if scab:
        tube([(.002,.001,.001)]+[(t,.0195*(1-.1*t/L),.0125) for t in np.linspace(.002,L+.02,14)]+[(L+.028,.012,.008),(L+.03,.001,.001)],'saya','saya')
        tube([(.09,.021,.0145),(.13,.021,.0145)],'obi','sageo')
    vs=objs[k:];return vs
HER=WHO=='hero'
kv,kf,kb=shell(.016,16,.30,'kimono','kimono',.0035,.24)
feet()
if not FEM:legs('wide' if WHO in('sh','cap','soma') else 'narrow')
def robe(mat,z0,z1,n=72,rings=22):
    A0=np.linspace(0,2*pi,n,endpoint=False);rg=[];kz=J['calf_l'][0][2]
    for t in np.linspace(0,1,rings):
        z=z0+(z1-z0)*t;rx=.150+.030*ss(0,.25,t)-.012*ss(.35,1,t);ry=.122+.055*ss(0,.25,t)-.005*ss(.4,1,t);ov=.014*ss(-.9,-.2,np.cos(A0))*(A0>pi)*1.0;fold=.007*t*np.sin(A0*7+1)+.004*np.sin(A0*15+t*3)*t
        rg.append(np.stack([(rx+ov+fold)*np.cos(A0),(ry+ov+fold)*np.sin(A0)+.006,np.full(n,z)],1))
    v,f,uu=grid(rg);z=v[:,2];lr=ss(-.10,.10,v[:,0]);th=ss(hz+.02,hz-.22,z)*.92;ca=ss(kz+.12,kz-.12,z)*.95
    add('robe',v,f,uu,mat,Wt(len(v),{'pelvis':1-th,'thigh_l':th*(1-ca)*lr,'thigh_r':th*(1-ca)*(1-lr),'calf_l':th*ca*lr,'calf_r':th*ca*(1-lr)}))
ob=band(kb,hz+(.17 if FEM else .095),.26 if FEM else .085,.016 if FEM else .013 if HER else .007,64,'obi','obi',{'pelvis':.45,'spine_01':.55})
if HER:
    collar(kb,.27,.054,'white','eri_in',.003);collar(kb,.30,.056,'kimono','eri',.010)
    loft(kb,hz+.08,hz-.12,.07,72,'kimono','suso',off=.004,sway=.72)
    for s in 'lr':
        sleeve(s,'kimono','sode_'+s,.066,.02,.62,.055)
        E,Wr=J['lowerarm_'+s][0],J['hand_'+s][0];d_=(Wr-E);L_=np.linalg.norm(d_);d_/=L_;x_,y_,z_=frame(E,Wr,np.array([0,0,1.]));rg=[]
        for t in np.linspace(L_*.45,L_+.005,30):
            r=np.interp(t,[L_*.45,L_],[.044,.033])+.002*((t*42)%1);rg.append(np.array([E+d_*t+(y_*cos(a)+z_*sin(a)*.9)*r for a in np.linspace(0,2*pi,18,endpoint=False)]))
        v,f,uu=grid(rg);add('tekko_'+s,v,f,uu,'wrap',Wt(len(v),{'lowerarm_'+s:1}))
    # 복면
    Vk=objs[0];sv=np.array([x.co[:] for x in Vk.data.vertices]);fm=[f for f in Fs if A[f][:,hd].min()>-1 and sv[f][:,2].max()<nose[2]+.012 and sv[f][:,2].min()>zn-.02 and sv[f][:,1].max()<hc[1]+.12 and np.hypot(sv[f][:,0],sv[f][:,1]).max()<.17]
    us=sorted({i for f in fm for i in f});mp={v:i for i,v in enumerate(us)};N=normals(sv,Fs);Fm=[[mp[i] for i in f] for f in fm];vm=smooth(sv[us],Fm,14);nm=normals(sv,Fs)[us];vm=vm+nm*(.0085+.002*noise3(vm,14,4))[:,None];add('mask',vm,Fm,uvw(vm,Fm),'wrap',A[us])
    # 목도리
    ny=J['neck_01'][0][1]
    for q,(z,r,tk) in enumerate(((zn+.012,.094,.030),(zn+.040,.088,.027),(zn+.022,.108,.022))):
        rg=[]
        for a in np.linspace(0,2*pi,48,endpoint=False):
            cx,cy=r*cos(a)*1.02,ny-.012+r*sin(a);t=tk*(1+.16*sin(a*5+q*2)+.1*sin(a*11+q));rg.append(np.array([[cx+cos(a)*t*.8*cos(b),cy+sin(a)*t*.8*cos(b),z+.012*sin(a*2+q)-.012*sin(a)+t*sin(b)*1.05+.0025*sin(b*7+a*3)] for b in np.linspace(0,2*pi,18,endpoint=False)]))
        rg.append(rg[0]);v,f,uu=grid(rg);add('scarf%d'%q,v,f,uu,'scarf',Wt(len(v),{'neck_01':.45,'spine_03':.55}))
    # 삿갓
    rg=[]
    hatc=np.array([0,hc[1]+.005,htop+.052])
    for t in list(np.linspace(0,1,16))+[1.0]+list(np.linspace(1,.25,6)):
        inn=len(rg)>=16;r=.002+.255*t;zz=hatc[2]-.135*t**1.12-(.006 if inn else 0);rg.append(np.array([[hatc[0]+r*cos(a),hatc[1]+r*sin(a)-.0,zz+.02*t*(-sin(a))*-.6+.0015*sin(a*40)] for a in np.linspace(0,2*pi,64,endpoint=False)]))
    v,f,uu=grid(rg);uu=[[(math.atan2(v[i][1]-hatc[1],v[i][0])/(2*pi),np.hypot(v[i][0],v[i][1]-hatc[1])/.255) for i in q] for q in f]
    for q in uu:
        m=max(a for a,_ in q);q[:]=[(a+1 if m-a>.5 else a,b) for a,b in q]
    add('kasa',v,f,uu,'straw',Wt(len(v),{'head':1}))
elif WHO in('sh','cap','spear','soma'):
    collar(kb,.27,.045,'white','eri_in',.003);collar(kb,.30,.05,'kimono','eri',.009)
    hv,hf,hbv=shell(.040,16,.30,'haori','haori',.006,.58)
    hb=bvh(hv,hf);loft(hbv,hz+.06,hz-.30,.085,80,'haori','haori_suso',gap=.42,off=.006,sway=.72,rings=14)
    for s in 'lr':
        sleeve(s,'haori','haori_sode_'+s,.085,.17,.80,.05,off=.026,start=-.05);sleeve(s,'kimono','sode_'+s,.062,.07,.9,.045)
    ny=J['neck_01'][0][1]
    for s in(1,-1): # 하오리 앞깃
        L=[]
        for t in np.linspace(0,1,34):
            if t<.22:a=pi/2-s*(t/.22)*pi*.5;L.append([.09*cos(a),ny+.01+.08*sin(a),zn+.03-.012*t/.22])
            else:
                k=(t-.22)/.78;z=zn+.018-(zn+.018-(hz-.30))*k;x=s*(.09+.0*k);h=hbv.ray_cast(Vector((x,-.6,max(z,hz+.03))),Vector((0,1,0)));y=h[0][1] if h[0] else (L[-1][1]);L.append([x+s*.02*k,min(y,-.02)-.004-.085*ss(hz+.06,hz-.30,z),z])
        L=np.array(L,float)
        for _ in range(4):L[1:-1]=(L[:-2]+2*L[1:-1]+L[2:])/4
        rg=[]
        for i in range(len(L)):
            o_=L[i]-np.array([0,ny+.01,L[i][2]]);o_/=np.linalg.norm(o_);w=np.array([-o_[1],o_[0],0])*-s if i>7 else np.array([0,0,1.])*1;k=ss(4,10,i);w=np.array([0,0,1.])*(1-k)+np.array([-o_[1]*-s*-1,o_[0]*-s*-1,0])*k;w/=np.linalg.norm(w);p=L[i];rg.append(np.array([p-w*.022,p-w*.02+o_*.009,p+w*.02+o_*.009,p+w*.022,p-o_*.003]))
        v,f,uu=grid(rg);z=v[:,2];k=.42*ss(hz+.05,hz-.25,z);Aw=near(v);pe=ss(hz+.12,hz+.02,z);B=Wt(len(v),{'pelvis':1-k,('thigh_l' if s>0 else 'thigh_r'):k});add('haori_eri%d'%s,v,f,uu,'haori' ,Aw*(1-pe[:,None])+B*pe[:,None])
    if WHO in('sh','cap'):
        # 하치마키·이마 철판
        band(bb,ez+.050,.036,.016,48,'white' if WHO=='sh' else 'obi','hachimaki',{'head':1},tilt=.010,c=(0,hc[1]),r0=.3)
        rg=[]
        for z in(-.019,-.017,.017,.019):
            rr=[]
            for a in np.linspace(-pi/2-.5,-pi/2+.5,14):
                p=ray(bb,ez+.044+z,a,.3,(0,hc[1]));q=np.array([cos(a),sin(a),0]);rr.append(p+q*(.0225 if abs(z)<.018 else .014))
            rg.append(np.array(rr))
        v,f,uu=grid(rg,False);add('hachigane',v,f,uu,'steel',Wt(len(v),{'head':1}))
        for q in(1,-1): # 매듭 끈
            rg=[]
            for t in np.linspace(0,1,10):
                c_=np.array([q*(.012+.03*t),hc[1]+.105+.03*sin(t*3),ez+.045-.17*t]);rg.append(np.array([c_+[-.014,0,0],c_+[.014,.006*q,0]]))
            v,f,uu=grid(rg,False);add('hachi_t%d'%q,v,f,uu,'white' if WHO=='sh' else 'obi',Wt(len(v),{'head':1}))

elif FEM:
    robe('kimono',hz+.12,.045);collar(kb,.24,.045,'white','eri_in',.003);collar(kb,.27,.055,'kimono','eri',.010)
    for x in 'lr':sleeve(x,'kimono','sode_'+x,.075,.30,.84,.045)
    bk=np.array([0,.150,hz+.20]) # 등의 매듭
    for sx in(1,-1):
        rg=[]
        for t in np.linspace(0,1,8):
            w_=.055+.03*sin(pi*t);rg.append(np.array([[sx*(.005+.13*t),bk[1]+.030*cos(a)+.012,bk[2]+w_*sin(a)*(.6+.8*t)-.02*t] for a in np.linspace(0,2*pi,16,endpoint=False)]))
        v,f,uu=grid(rg);add('knot%d'%sx,v,f,uu,'obi',Wt(len(v),{'spine_01':1}))
        rg=[np.array([[sx*(.028+.02*t)+q,bk[1]+.034+.01*sin(t*4),bk[2]-.03-.30*t] for q in(-.035,.035)]) for t in np.linspace(0,1,8)];v,f,uu=grid(rg,False);add('knt%d'%sx,v,f,uu,'obi',Wt(len(v),{'spine_01':.6,'pelvis':.4}))
    band(kb,hz+.17,.022,.036,64,'white','obijime',{'pelvis':.45,'spine_01':.55})
else: # 활잡이, 마을 사람
    collar(kb,.27,.045,'white','eri_in',.003);collar(kb,.30,.05,'kimono','eri',.009);loft(kb,hz+.08,hz-(.26 if WHO=='man' else .14),.06,72,'kimono','suso',off=.004,sway=.72)
    for x in 'lr':sleeve(x,'kimono','sode_'+x,.066,.06 if WHO=='man' else .02,.72,.05)
    if WHO=='man':band(bb,ez+.050,.040,.016,48,'white','tenugui',{'head':1},tilt=.010,c=(0,hc[1]),r0=.3)
if WHO in('spear','bow'): # 진가사
    rg=[];hatc=np.array([0,hc[1]+.005,htop+.030])
    for t in list(np.linspace(0,1,12))+[1.0]+list(np.linspace(1,.3,5)):
        inn=len(rg)>=12;r_=.002+.205*t;zz=hatc[2]-.095*t**1.5-(.006 if inn else 0);rg.append(np.array([[r_*cos(a),hatc[1]+r_*sin(a),zz] for a in np.linspace(0,2*pi,40,endpoint=False)]))
    v,f,uu=grid(rg);add('jingasa',v,f,uu,'saya',Wt(len(v),{'head':1}))
# 칼: 손에 쥔 것과 허리에 찬 것
def grip(s):
    a=J['index_01_'+s][0];b=J['pinky_01_'+s][0];h=J['hand_'+s][0];k=(a+b)/2;palm=np.cross(k-h,a-b)*(1 if s=='l' else -1);palm/=np.linalg.norm(palm);d_=(a-b)/np.linalg.norm(a-b);kn=(k-h)/np.linalg.norm(k-h)
    th=J['thumb_01_'+s][0];
    if palm@(J['index_03_'+s][1]-J['index_01_'+s][0])<0:palm=-palm
    return k+palm*.026+d_*.03-kn*.004,d_,kn
gp,gd,gk=grip('r')
def rod(p,d,prof,mat,nm,wd,m=10):
    d=d/np.linalg.norm(d);x_=np.cross(d,[0,0,1.] if abs(d[2])<.9 else [1.,0,0]);x_/=np.linalg.norm(x_);y_=np.cross(d,x_);rg=[np.array([p+d*t+(x_*cos(a)+y_*sin(a))*q+(o_ if isinstance(o_,np.ndarray) else 0) for a in np.linspace(0,2*pi,m,endpoint=False)]) for t,q,o_ in prof];v,f,uu=grid(rg,s=8);add(nm,v,f,uu,mat,Wt(len(v),wd))
if WHO=='spear':
    rod(gp,gd,[(-1.0,.001,0),(-1.0,.016,0),(1.35,.014,0),(1.36,.001,0)],'wood','H_shaft',{'hand_r':1});rod(gp,gd,[(1.30,.018,0),(1.40,.018,0),(1.40,.001,0)],'gold','H_ring',{'hand_r':1})
    e_=gk;n_=np.cross(gd,e_);rg=[]
    for t in np.linspace(0,1,12):
        w_=.019*(1-t)**.55*(1 if t>.06 else .6)+.0005;c_=gp+gd*(1.40+.30*t);rg.append(np.array([c_-e_*w_,c_+n_*.005*(1-t),c_+e_*w_,c_-n_*.005*(1-t)]))
    v,f,uu=grid(rg,s=1);add('H_tip',v,f,uu,'steel',Wt(len(v),{'hand_r':1}));rod(gp,gd,[(1.22,.001,0),(1.22,.03,0),(1.16,.05,0),(1.08,.035,0),(1.06,.001,0)],'flower','H_tuft',{'hand_r':1})
elif WHO=='bow':
    lp,ld,lk=grip('l');fw=lk;rod(lp,ld,[(t,.013-.005*abs(t)/1.1,fw*(-.34*(t/1.1)**2+.10*max(0,abs(t)/1.1-.75)*4*.25)) for t in np.linspace(-.80,1.20,26)],'wood','H_bow',{'hand_l':1},8)
    a_=lp+ld*-.80-fw*.19;b_=lp+ld*1.20-fw*.38;rod(a_,b_-a_,[(0,.0022,0),(np.linalg.norm(b_-a_),.0022,0)],'white','H_str',{'hand_l':1},5)
    q0=np.array([-.06,.16,zn-.42]);qd=np.array([-.30,.06,.95]);rod(q0,qd,[(0,.001,0),(0,.045,0),(.42,.05,0),(.42,.001,0)],'saya','quiver',{'spine_02':1})
    for k in range(7):rod(q0+np.array([.02*cos(k*.9),.02*sin(k*.9),0]),qd,[(.3,.004,0),(.62,.004,0),(.62,.001,0)],'wood','arw%d'%k,{'spine_02':1},5);rod(q0+np.array([.02*cos(k*.9),.02*sin(k*.9),0]),qd,[(.50,.001,0),(.51,.014,0),(.60,.014,0),(.61,.001,0)],'white','fea%d'%k,{'spine_02':1},4)
elif WHO in('hero','sh','cap','soma'):sword(gp+gd*.028,gd,gk,{'hand_r':1},'H_')
yl=np.array([.150,-.035,hz+.10]);dv=np.array([.16,.95,-.24])
if WHO in('hero','sh','cap','soma','spear'):sword(yl+np.array([0,-.10,.04]),dv,np.array([0,.2,1.]),{'pelvis':.55,'spine_01':.45},'B_',blade=False,scab=True)      # 칼집+손잡이(납도)
if WHO in('hero','sh','cap','soma'):sword(yl+np.array([.028,-.06,.0]),dv+np.array([.10,.03,.04]),np.array([0,.2,1.]),{'pelvis':.55,'spine_01':.45},'W_',L=.46,blade=False,scab=True,hl=.15)
# 합치기: 재질별 표면, 손칼/허리 손잡이는 따로
def join(lst,name):
    bpy.ops.object.select_all(action='DESELECT');[x.select_set(True) for x in lst];bpy.context.view_layer.objects.active=lst[0];bpy.ops.object.join();lst[0].name=name;lst[0].data.name=name;return lst[0]
for x in objs:
    if x.name.startswith('haori_suso') or x.name.startswith('haori_sode'):
        su='suso' in x.name;n=80 if su else 36;N=len(x.data.vertices)//n;q=[]
        for i in range(len(x.data.vertices)):q+=[1-(i//n)/(N-1),(i%n)/(n-1 if su else n),(11 if su else 6)/16,1.]
        a=x.data.color_attributes.new('Color','FLOAT_COLOR','POINT');a.data.foreach_set('color',q)
for x in objs:
    if not x.data.color_attributes:
        a=x.data.color_attributes.new('Color','FLOAT_COLOR','POINT');a.data.foreach_set('color',[1.]*(4*len(x.data.vertices)))
H=[x for x in objs if x.name.startswith('H_')];B=[x for x in objs if WHO!='spear' and (x.name.startswith('B_ts') or x.name.startswith('B_kash'))];O=[x for x in objs if x not in H and x not in B]
O=join(O,'Body');H=join(H,'SwordHand') if H else None;B=join(B,'SwordHilt') if B else None
print(WHO,'verts',len(O.data.vertices))
# 동작 옮기기
D=pickle.load(open('/home/claude/w/clips3.pkl','rb'));Z=Quaternion((0,0,1),pi).to_matrix();rest=D['rest'];hs={'head':'Head','Root':'root'}
nm=[b.name for b in R.data.bones];RB={b.name:b for b in R.data.bones};Rt={n:RB[n].matrix_local.to_3x3() for n in nm};Rs={k:Z@Quaternion(v[0]).to_matrix() for k,v in rest.items()}
sp=lambda n:Z@Vector(rest[n][1])
AD={}
NEXT={'pelvis':'spine_01','spine_01':'spine_02','spine_02':'spine_03','spine_03':'neck_01','neck_01':'Head','clavicle_%s':'upperarm_%s','upperarm_%s':'lowerarm_%s','lowerarm_%s':'hand_%s','thigh_%s':'calf_%s','calf_%s':'foot_%s','foot_%s':'ball_%s'}
NX={}
for k,v in NEXT.items():
    for s in 'lr':NX[k%s if '%' in k else k]=v%s if '%' in v else v
for s in 'lr':
    for f_ in('index','middle','ring','pinky','thumb'):NX[f'{f_}_01_{s}']=f'{f_}_02_{s}';NX[f'{f_}_02_{s}']=f'{f_}_03_{s}';NX[f'{f_}_03_{s}']=f'{f_}_04_leaf_{s}'
def fr3(a,b):
    a=a.normalized();b=(b-a*b.dot(a)).normalized();c=a.cross(b);return Matrix((a,b,c)).transposed()
inv={'Head':'head'}
for n in nm:
    s=hs.get(n,n);A_=Matrix.Identity(3)
    if n.startswith('hand_'):
        q=n[-1];a=fr3(sp('middle_01_'+q)-sp(s),sp('index_01_'+q)-sp('pinky_01_'+q));T=lambda x:Vector(J[x+q][0]);b=fr3(T('middle_01_')-T('hand_'),T('index_01_')-T('pinky_01_'));A_=a@b.transposed()
    elif s in NX and NX[s] in rest and s not in('pelvis',):
        a=(sp(NX[s])-sp(s));t=NX[s];t=inv.get(t,t);b=Vector(J[t][0])-Vector(J[n][0]) if t in J else Vector(J[n][1])-Vector(J[n][0])
        if n.startswith('foot') : a.z=b.z=0
        if n in('spine_01','spine_02','spine_03','neck_01'):A_=Matrix.Identity(3)
        else:A_=b.rotation_difference(a).to_matrix()
    AD[n]=A_
leg=Vector(J['pelvis'][0]).z/rest['pelvis'][1][2]
bpy.context.scene.render.fps=30;R.animation_data_create();order=nm
for pb in R.pose.bones:pb.rotation_mode='QUATERNION'
USE=list(D['clips']) if HER else []
if PREV:USE=[a for a in sys.argv if a in D['clips']]
def setpose(fr):
    glob={}
    for n in order:
        s=hs.get(n,n);b=RB[n]
        Dl=(Z@Quaternion(fr[s][0]).to_matrix())@Rs[s].inverted();g=Dl@AD[n]@Rt[n]
        if b.parent:pg=glob[b.parent.name];lr=Rt[b.parent.name].inverted()@Rt[n];basis=lr.inverted()@pg.inverted()@g
        else:basis=Rt[n].inverted()@g
        glob[n]=g;pb=R.pose.bones[n];q=basis.to_quaternion()
        if q.dot(pb.rotation_quaternion)<0:q.negate()
        pb.rotation_quaternion=q
        if n=='pelvis':
            off=Z@(Vector(fr['pelvis'][1])-Vector(rest['pelvis'][1]))*leg;pb.location=Rt[n].inverted()@off
if '-pose' in sys.argv:
    k=sys.argv.index('-pose');setpose(D['clips'][sys.argv[k+1]][int(sys.argv[k+2])])
else:
    for c in USE:
        act=bpy.data.actions.new(c);R.animation_data.action=act
        for i,fr in enumerate(D['clips'][c]):
            setpose(fr)
            for pb in R.pose.bones:
                pb.keyframe_insert('rotation_quaternion',frame=i)
                if pb.name=='pelvis':pb.keyframe_insert('location',frame=i)
        t=R.animation_data.nla_tracks.new();t.name=c;st=t.strips.new(c,0,act);R.animation_data.action=None;t.mute=True
if '-r' in sys.argv:
    k=sys.argv[sys.argv.index('-r')+1]
    if B:B.hide_render=True
    render(k+'_a.jpg',(-1.3,-3.2,1.35),(0,0,.92),(520,760),20,62);render(k+'_b.jpg',(1.5,2.9,1.6),(0,0,.92),(520,760),20,62);render(k+'_c.jpg',(-.35,-.95,1.40 if HER else 1.62*htop/1.73),(0,-.02,1.46*htop/1.73),(520,760),24,60)
else:
    import os;os.makedirs('/home/claude/g/art/char',exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=f'/home/claude/g/art/char/{WHO}.glb',export_format='GLB',export_animations=HER,export_animation_mode='NLA_TRACKS',export_yup=True,export_apply=False,export_force_sampling=False if False else True,export_vertex_color='ACTIVE',export_all_vertex_colors=True,export_tangents=True)
