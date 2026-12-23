import sys,os;sys.path.insert(0,'/home/claude/w');from base import *
from math import sin,cos,pi,sqrt
OUT='/home/claude/g/art/bld/';os.makedirs(OUT,exist_ok=True);TX='/home/claude/g/art/tex/'
MC={'wood':(.18,.12,.09),'plank':(.1,.08,.07),'deck':(.3,.24,.18),'plaster':(.6,.55,.47),'white':(.8,.78,.73),'earth':(.5,.39,.26),'kawara':(.17,.18,.2),'paving':(.3,.3,.3),'ishigaki':(.33,.32,.3),'bamboo':(.4,.32,.18),'paper_lit':(1,.6,.25),'paper_dark':(.35,.33,.3),'lantern':(1,.55,.2),'noren_a':(.06,.10,.24),'noren_b':(.35,.05,.04),'noren_c':(.16,.2,.13),'vermil':(.55,.09,.04),'metal':(.08,.08,.09),'gold':(.6,.42,.14),'straw':(.5,.4,.22),'bark':(.12,.1,.08),'moss':(.08,.1,.04),'sakura':(1,.8,.85),'pine':(.12,.2,.1),'willow':(.1,.22,.08),'dark':(.012,.01,.01),'stone':(.36,.36,.35)}
class B:
    def __init__(s,name):s.n=name;s.d={};s.e=[]
    def m(s,k):return s.d.setdefault(k,[[],[],[],[]])  # verts,faces,uvs,smooth
    def quad(s,k,p,uv,sm=False):
        d=s.m(k);n=len(d[0]);d[0]+=[tuple(x) for x in p];d[1].append(tuple(range(n,n+len(p))));d[2].append(uv);d[3].append(sm)
    def box(s,k,c,sz,sc=1.,rot=None,skip='',tap=None):
        """중심 c, 크기 sz. 나무결은 긴 축을 따른다"""
        hx,hy,hz=[x/2 for x in sz];o=(hash((round(c[0],2),round(c[1],2),round(c[2],2)))%97)/97.;L=max(range(3),key=lambda i:sz[i])
        P=[[x*hx,y*hy,z*hz] for z in(-1,1) for y in(-1,1) for x in(-1,1)]
        if tap:P=[[x*(tap if z>0 else 1),y*(tap if z>0 else 1),z] for x,y,z in P]
        if rot is not None:P=[list(rot@Vector(p)) for p in P]
        P=[[p[i]+c[i] for i in range(3)] for p in P]
        for nm,ix,ax in(('-z',(0,2,3,1),(1,0)),('+z',(4,5,7,6),(0,1)),('-y',(0,1,5,4),(0,2)),('+y',(3,2,6,7),(0,2)),('-x',(2,0,4,6),(1,2)),('+x',(1,3,7,5),(1,2))):
            if nm in skip:continue
            a,b=ax;w=sz[a]*sc;h=sz[b]*sc
            if nm=='-z':uv=[(0,0),(0,w),(h,w),(h,0)]
            else:uv=[(0,0),(w,0),(w,h),(0,h)]
            if L==a and k in('wood','bamboo','plank','deck'):uv=[(v,u) for u,v in uv]
            s.quad(k,[P[i] for i in ix],[(u+o,v+o*3) for u,v in uv])
    def beam(s,k,a,b,w,h,sc=1.):
        a=Vector(a);b=Vector(b);d=b-a;q=d.to_track_quat('X','Z').to_matrix();s.box(k,tuple((a+b)/2),(d.length,w,h),sc,q)
    def cyl(s,k,prof,n=12,c=(0,0),sc=1.,cap=True,ax=None):
        if k.startswith('noren_'):k='solid_'+k[-1]
        """prof=[(z,r)..]"""
        d=s.m(k);b0=len(d[0]);
        for z,r in prof:
            for i in range(n):
                a=2*pi*i/n;p=Vector((r*cos(a),r*sin(a),z));p=ax@p if ax else p;d[0].append((p.x+c[0],p.y+c[1],p.z+(c[2] if len(c)>2 else 0)))
        rr=max(r for _,r in prof)
        for j in range(len(prof)-1):
            for i in range(n):
                q=(i+1)%n;d[1].append((b0+j*n+i,b0+j*n+q,b0+(j+1)*n+q,b0+(j+1)*n+i));u=2*pi*rr*sc/n;v0,v1=prof[j][0]*sc+prof[j][1]*sc*.5,prof[j+1][0]*sc+prof[j+1][1]*sc*.5;d[2].append([(i*u,v0),((i+1)*u,v0),((i+1)*u,v1),(i*u,v1)]);d[3].append(True)
    def empty(s,n,p):s.e.append((n,p))
    def tiles(s,o,u,dn,nr,W,L,k='kawara',pitch=.265,rp=.235,cut=None):
        """기와 한 면. o=용마루쪽 시작점,u=가로,dn=아래방향,nr=법선. cut(t)=(왼쪽여백,오른쪽여백)"""
        o,u,dn,nr=map(Vector,(o,u,dn,nr));nc=max(1,round(W/pitch));p=W/nc;rows=max(1,round(L/rp));r=L/rows
        pf=[(0,.030),(.10,.052),(.22,.052),(.34,.026),(.56,.0),(.82,.008)]
        d=s.m(k)
        for j in range(rows):
            t0,t1=j*r,(j+1)*r+.012;l0,r0=cut(j/rows) if cut else(0,0);l1,r1=cut((j+1)/rows) if cut else(0,0);b=len(d[0]);cs=[]
            for i in range(nc+1):
                for q,h in (pf if i<nc else pf[:1]):cs.append(((i+q)*p,h))
            cs=[(x,h) for x,h in cs if x>=min(l0,l1)-1e-6 and x<=W-min(r0,r1)+1e-6]
            if len(cs)<2:continue
            for t,lift,l,rr in((t0,.000,l0,r0),(t1,.026,l1,r1)):
                for x,h in cs:xx=min(max(x,l),W-rr);d[0].append(tuple(o+u*xx+dn*t+nr*(h+lift)))
            n=len(cs)
            for i in range(n-1):d[1].append((b+n+i,b+n+i+1,b+i+1,b+i));q=j*.37;d[2].append([(cs[i][0]*.5,t1*.5+q),(cs[i+1][0]*.5,t1*.5+q),(cs[i+1][0]*.5,t0*.5+q),(cs[i][0]*.5,t0*.5+q)]);d[3].append(True)
            # 기와 앞마구리
            b2=len(d[0])
            for x,h in cs:xx=min(max(x,l1),W-r1);v=o+u*xx+dn*t1;d[0].append(tuple(v+nr*(h+.026)));d[0].append(tuple(v+nr*(h-.004)))
            if j==rows-1 or True:
                for i in range(n-1):d[1].append((b2+2*i+1,b2+2*i+3,b2+2*i+2,b2+2*i));d[2].append([(cs[i][0]*.5,0),(cs[i+1][0]*.5,0),(cs[i+1][0]*.5,.02),(cs[i][0]*.5,.02)]);d[3].append(False)
        # 처마 끝 둥근 막새
        l,rr=cut(1) if cut else(0,0)
        for i in range(nc):
            x=(i+.16)*p
            if l<=x<=W-rr:
                c=o+u*x+dn*(L+.012)+nr*.045;b=len(d[0]);d[0].append(tuple(c+dn*.012))
                for q in range(9):a=q*pi/4;d[0].append(tuple(c+u*(.047*cos(a))+nr*(.047*sin(a))))
                for q in range(8):d[1].append((b,b+1+q,b+2+q));d[2].append([(0,0),(.02,0),(.02,.02)]);d[3].append(False)
    def ridge(s,a,b,h=.26,w=.24,end=True):
        a=Vector(a);b=Vector(b);n=4
        for i in range(n):s.beam('kawara',a+Vector((0,0,h*(i+.5)/n*.8)),b+Vector((0,0,h*(i+.5)/n*.8)),w-(i%2)*.05,h*.8/n*1.02,.5)
        d=(b-a).normalized();q=d.to_track_quat('Z','Y').to_matrix();s.cyl('kawara',[(0,.075),((b-a).length,.075)],10,tuple(a+Vector((0,0,h*.82))),.5,ax=q)
        if end:
            for p,g in((a,-d),(b,d)):s.beam('kawara',p+g*.0+Vector((0,0,h*.5)),p+g*.09+Vector((0,0,h*.5)),w+.16,h+.16,.5);s.beam('kawara',p+g*.02+Vector((0,0,h+.13)),p+g*.07+Vector((0,0,h+.13)),w*.7,.16,.5)
    def done(s,exp=True):
        obs=[]
        for k,(v,f,uv,sm) in s.d.items():
            m=bpy.data.materials.get(k) or bpy.data.materials.new(k)
            if not m.node_tree or not m.get('ok'):
                m.use_nodes=True;b=m.node_tree.nodes['Principled BSDF'];b.inputs['Base Color'].default_value=(*MC[k],1);b.inputs['Roughness'].default_value=.6;m['ok']=1
                if k in('paper_lit','lantern'):b.inputs['Emission Color'].default_value=(*MC[k],1);b.inputs['Emission Strength'].default_value=2.5
                al=k in('sakura','pine','willow','leaf');im=TX+k+('.png' if al else '_a.jpg')
                if os.path.exists(im) and PREV:
                    t=m.node_tree.nodes.new('ShaderNodeTexImage');t.image=bpy.data.images.load(im);m.node_tree.links.new(t.outputs[0],b.inputs['Base Color'])
                    if al:m.node_tree.links.new(t.outputs[1],b.inputs['Alpha'])
            o=mesh(s.n+'_'+k,v,f,uv,m,False);o.data.polygons.foreach_set('use_smooth',sm);obs.append(o)
        bpy.ops.object.select_all(action='DESELECT');[o.select_set(True) for o in obs];bpy.context.view_layer.objects.active=obs[0];bpy.ops.object.join();o=obs[0];o.name=o.data.name=s.n
        for n,p in s.e:e=bpy.data.objects.new(n,None);e.location=p;bpy.context.collection.objects.link(e);e.parent=o
        T=sum(len(p.vertices)-2 for p in o.data.polygons);print(s.n,'tris',T)
        if exp and not PREV:
            bpy.ops.object.select_all(action='DESELECT');o.select_set(True);[c.select_set(True) for c in o.children]
            bpy.ops.export_scene.gltf(filepath=OUT+s.n+'.glb',export_format='GLB',use_selection=True,export_yup=True,export_tangents=False,export_animations=False)
        return o
PREV='-p' in sys.argv
R0=np.random.RandomState
def gable(b,x0,x1,y0,y1,z,sl=.48,oe=.85,og=.45,ridge=True,raft=True):
    """맞배 기와지붕. 용마루는 x방향"""
    ym=(y0+y1)/2;hw=(y1-y0)/2+oe;zr=z+(y1-y0)/2*sl+.22;L=hw*sqrt(1+sl*sl);X0,X1=x0-og,x1+og;c=1/sqrt(1+sl*sl)
    for s in(-1,1):
        dn=(0,s*c,-sl*c);nr=(0,s*sl*c,c)
        if s<0:b.tiles((X0,ym,zr),(1,0,0),dn,nr,X1-X0,L)
        else:b.tiles((X1,ym,zr),(-1,0,0),dn,nr,X1-X0,L)
        ye=ym+s*hw;ze=zr-hw*sl
        b.quad('plank',[(X0,ym,zr-.03),(X0,ye,ze-.03),(X1,ye,ze-.03),(X1,ym,zr-.03)] if s>0 else [(X0,ym,zr-.03),(X1,ym,zr-.03),(X1,ye,ze-.03),(X0,ye,ze-.03)],[(0,0),(L,0),(L,X1-X0),(0,X1-X0)] if s>0 else[(0,0),(0,X1-X0),(L,X1-X0),(L,0)])
        b.beam('wood',(X0,ye,ze-.05),(X1,ye,ze-.05),.05,.09)
        if raft:
            n=round((X1-X0)/.42)
            for i in range(n+1):
                x=X0+.06+(X1-X0-.12)*i/n;yi=ym+s*(hw-oe-.15);b.beam('wood',(x,yi,zr-(hw-oe-.15)*sl-.085),(x,ye-s*.04,ze-.085+.04*sl),.055,.075)
        for X,g in((X0,-1),(X1,1)):b.beam('wood',(X,ym,zr-.1),(X,ye,ze-.1),.045,.19);  # 박공널
        for X in(X0+.1,X1-.1):
            q=Vector(dn).to_track_quat('Z','Y').to_matrix();b.cyl('kawara',[(.1,.07),(L,.07)],8,(X,ym,zr+.07),.5,ax=q)
    if ridge:b.ridge((X0-.02,ym,zr+.02),(X1+.02,ym,zr+.02))
    return zr
def hip(b,x0,x1,y0,y1,z,rise,ov,lift=.0,raft=True,topw=0,gab=False,rg=True):
    """모임/팔작 지붕. topw>0이면 위쪽에 몸통이 이어짐"""
    X0,X1,Y0,Y1=x0-ov,x1+ov,y0-ov,y1+ov;W,D=X1-X0,Y1-Y0;m=min(W,D)/2;run=m-topw;sl=rise/run;
    for s in range(4):
        w,o,u,dv={0:(W,(X0,Y0),(1,0),(0,-1)),1:(D,(X1,Y0),(0,1),(1,0)),2:(W,(X1,Y1),(-1,0),(0,1)),3:(D,(X0,Y1),(0,-1),(-1,0))}[s]
        L=sqrt(run*run+rise*rise);c=run/L;S=rise/L;org=(o[0]-dv[0]*run,o[1]-dv[1]*run,z+rise);dn=(dv[0]*c,dv[1]*c,-S);nr=(dv[0]*S,dv[1]*S,c)
        f=lambda t,run=run:(run*(1-t),run*(1-t));b.tiles(org,(*u,0),dn,nr,w,L,cut=f)
        A=(o[0],o[1],z-.05);Bp=(o[0]+u[0]*w,o[1]+u[1]*w,z-.05);b.beam('wood',A,Bp,.07,.12);
        a2=(o[0]+u[0]*run-dv[0]*run,o[1]+u[1]*run-dv[1]*run,z+rise-.04);b2=(o[0]+u[0]*(w-run)-dv[0]*run,o[1]+u[1]*(w-run)-dv[1]*run,z+rise-.04)
        b.quad('plank',[(A[0],A[1],z-.03),a2,b2,(Bp[0],Bp[1],z-.03)],[(0,0),(run,run),(run,max(run,w-run)),(0,w)])
        if raft:
            n=round(w/.34)
            for i in range(n+1):
                q=w*i/n;x,y=o[0]+u[0]*q,o[1]+u[1]*q;dd=min(ov+.1,q,w-q)
                if dd>.15:b.beam('wood',(x-dv[0]*dd,y-dv[1]*dd,z-.09+dd*sl),(x-dv[0]*.05,y-dv[1]*.05,z-.09),.06,.08)
        # 추녀마루
        p=Vector((o[0],o[1],z+.10+lift));q=Vector((o[0]+u[0]*run-dv[0]*run,o[1]+u[1]*run-dv[1]*run,z+rise+.06));b.beam('kawara',p,q,.17,.17,.5);b.beam('kawara',p+Vector((0,0,.12)),q+Vector((0,0,.12)),.11,.09,.5);b.beam('kawara',p+Vector((0,0,.1)),p+(p-q).normalized()*.08+Vector((0,0,.1)),.24,.34,.5)
    if topw<=0 and rg:
        if W>D:b.ridge((X0+m,(Y0+Y1)/2,z+rise),(X1-m,(Y0+Y1)/2,z+rise),.4,.3)
        elif D>W:b.ridge(((X0+X1)/2,Y0+m,z+rise),((X0+X1)/2,Y1-m,z+rise),.4,.3)
def irimoya(b,x0,x1,y0,y1,z,ov,r1,g):
    """팔작지붕: 아래 치마 + 위 맞배"""
    run=ov+g;X0,X1,Y0,Y1=x0-ov,x1+ov,y0-ov,y1+ov;m=min(X1-X0,Y1-Y0)/2;hip(b,x0,x1,y0,y1,z,r1,ov,topw=m-run)
    return gable(b,x0+g,x1-g,y0+g,y1-g,z+r1-.18,.62,.05,.5,raft=False)
def lattice(b,x0,x1,z0,z1,y,pitch=.078,w=.026,d=.034,rails=3,k='wood'):
    n=max(2,round((x1-x0)/pitch))
    for i in range(n+1):b.box(k,(x0+(x1-x0)*i/n,y,(z0+z1)/2),(w,d,z1-z0),1,skip='-z+z+y')
    for i in range(rails):b.box(k,((x0+x1)/2,y+.012,z0+(z1-z0)*(i+.5)/rails),(x1-x0,.02,.035),1,skip='+y')
def shoji(b,x0,x1,z0,z1,y,lit):
    b.quad('paper_lit' if lit else 'paper_dark',[(x0,y,z0),(x1,y,z0),(x1,y,z1),(x0,y,z1)],[(0,0),(x1-x0,0),(x1-x0,z1-z0),(0,z1-z0)])
def machiya(name,W,D,H1,H2,st,seed,lit):
    b=B(name);r=R0(seed);p=.14;bays=round(W/1.9);bw=W/bays;x0=-W/2;door=r.randint(0,bays);y=0
    b.box('stone',(0,D/2,.09),(W+.12,D+.12,.18),.7,skip='-z')
    # 몸통 벽
    for sx in(-1,1):
        b.quad('plank',[(sx*(W/2-.03),0 if sx>0 else D,.18),(sx*(W/2-.03),D if sx>0 else 0,.18),(sx*(W/2-.03),D if sx>0 else 0,H2),(sx*(W/2-.03),0 if sx>0 else D,H2)],[(0,0),(D/1.2,0),(D/1.2,H2/1.2),(0,H2/1.2)])
        for i in range(round(D/1.9)+1):b.box('wood',(sx*(W/2-.02),D*i/round(D/1.9),H2/2),(.1,.13,H2),1)
        ym=D/2;zr=H2+D/2*.48+.1;b.quad('plaster',[(sx*(W/2-.04),0,H2),(sx*(W/2-.04),D,H2),(sx*(W/2-.04),ym,zr)] if sx>0 else[(sx*(W/2-.04),D,H2),(sx*(W/2-.04),0,H2),(sx*(W/2-.04),ym,zr)],[(0,0),(D/2,0),(D/4,(zr-H2)/2)]);b.beam('wood',(sx*(W/2-.02),0,H2),(sx*(W/2-.02),D,H2),.1,.18);b.box('wood',(sx*(W/2-.02),ym,(H2+zr)/2),(.1,.13,zr-H2),1)
    b.quad('plaster',[(W/2,D-.03,.18),(-W/2,D-.03,.18),(-W/2,D-.03,H2),(W/2,D-.03,H2)],[(0,0),(W/2,0),(W/2,H2/2),(0,H2/2)])
    for i in range(bays+1):b.box('wood',(x0+bw*i,D,H2/2),(p,p,H2),1);b.box('wood',(x0+bw*i,0,H2/2),(p,p,H2),1)
    b.box('wood',(0,-.01,H1),(W+.1,.17,.26),1);b.box('wood',(0,-.01,.24),(W,.16,.13),1);b.box('wood',(0,0,H2-.05),(W+.1,.17,.24),1);b.box('wood',(0,D,H2-.05),(W+.1,.17,.24),1)
    b.quad('dark',[(x0,.32,.2),(x0+W,.32,.2),(x0+W,.32,H2),(x0,.32,H2)],[(0,0)]*4)
    zt=2.12
    for i in range(bays):
        a,c=x0+bw*i+p/2,x0+bw*(i+1)-p/2;L=(lit>>i)&1;b.box('wood',((a+c)/2,.0,zt),(c-a,.11,.09),1)
        lattice(b,a,c,zt+.05,H1-.12,.0,.11,.024,.03,1);shoji(b,a,c,zt+.05,H1-.12,.07,L)
        if i==door:
            for q in range(2):
                m0=a+(c-a)*q/2;m1=a+(c-a)*(q+1)/2;yy=.02+.05*q
                for xx in(m0+.035,m1-.035):b.box('wood',(xx,yy,1.16),(.06,.035,1.86),1)
                for zz in(.27,.95,2.05):b.box('wood',((m0+m1)/2,yy,zz),(m1-m0,.035,.08),1)
                b.box('plank',((m0+m1)/2,yy+.005,.6),(m1-m0-.1,.015,.62),1);lattice(b,m0+.07,m1-.07,.98,2.02,yy,.055,.014,.02,4);shoji(b,m0+.05,m1-.05,.98,2.02,yy+.03,L)
            nk='noren_'+'abc'[seed%3];n=4
            for q in range(n):
                g=(c-a+.1)/n;xa=a-.05+g*q+.012;xb=xa+g-.024
                for t in range(5):
                    f=lambda z,x:-.13-.03*sin(x*9+q)*(z)/5-.02*z*z/25;z0,z1=zt+.10-.17*t,zt+.10-.17*(t+1);b.quad(nk,[(xa,f(t+1,xa),z1),(xb,f(t+1,xb),z1),(xb,f(t,xb),z0),(xa,f(t,xa),z0)],[(q/n,1-(t+1)/5),((q+1)/n,1-(t+1)/5),((q+1)/n,1-t/5),(q/n,1-t/5)],True)
            b.cyl('bamboo',[(a-.1,.017),(c+.1,.017)],8,(0,-.13,zt+.11),1,ax=Matrix(((0,0,1),(0,1,0),(-1,0,0))))
            b.empty('LAMP_%d'%i,((c if door<bays-1 else a),-.62,1.98));b.box('stone',((a+c)/2,-.32,.07),(c-a-.1,.5,.14),.7)
        elif (st+i)%3==0:   # 돌출 격자
            yy=-.30
            for xx in(a+.03,c-.03):b.box('wood',(xx,yy+.02,1.28),(.07,.07,1.52),1);b.box('wood',(xx,yy/2,.55),(.06,.34,.07),1);b.box('plank',(xx,yy/2+.01,1.28),(.02,.28,1.46),1)
            for zz in(.55,2.03):b.box('wood',((a+c)/2,yy+.01,zz),(c-a+.06,.09,.09),1)
            b.box('plank',((a+c)/2,yy/2,2.07),(c-a+.1,.44,.03),1);b.box('plank',((a+c)/2,yy/2,.52),(c-a,.34,.02),1);lattice(b,a+.07,c-.07,.6,1.99,yy,.066,.024,.034,3);shoji(b,a,c,.55,2.05,.05,L)
        else:
            b.box('plank',((a+c)/2,.03,.56),(c-a,.03,.52),1);b.box('wood',((a+c)/2,.0,.84),(c-a,.12,.08),1);lattice(b,a,c,.88,zt-.04,-.01,.072 if st%2 else .10,.028,.036,3);shoji(b,a,c,.86,zt,.06,L)
        if i!=door and r.rand()<.62: # 이누야라이
            n=round((c-a)/.052)
            for q in range(n):
                xx=a+(c-a)*(q+.5)/n;pr=[(-.52*cos(t)*(1-.0),.06+.80*sin(t)) for t in np.linspace(.05,1.45,6)]
                yo=0 if (st+i)%3 else -.10
                for (ya,za),(yb,zb) in zip(pr,pr[1:]):b.quad('bamboo',[(xx-.022,ya+yo-.02,za),(xx+.022,ya+yo-.02,za),(xx+.022,yb+yo-.02,zb),(xx-.022,yb+yo-.02,zb)],[(q*.3,za),(q*.3+.04,za),(q*.3+.04,zb),(q*.3,zb)],True)
            for t in(.35,.85,1.25):b.box('bamboo',((a+c)/2,-.52*cos(t)+(0 if (st+i)%3 else -.10)-.045,.06+.8*sin(t)),(c-a,.025,.03),1)
    # 차양 지붕
    oe=1.05;sl=.36;c=1/sqrt(1+sl*sl);ztop=H1+.55;b.tiles((x0-.12,-.05,ztop),(1,0,0),(0,-c,-sl*c),(0,-sl*c,c),W+.24,oe/c);b.quad('plank',[(x0-.12,-.05,ztop-.03),(x0+W+.12,-.05,ztop-.03),(x0+W+.12,-.05-oe,ztop-.03-oe*sl),(x0-.12,-.05-oe,ztop-.03-oe*sl)],[(0,0),(0,W),(oe,W),(oe,0)])
    b.beam('kawara',(x0-.12,-.06,ztop+.07),(x0+W+.12,-.06,ztop+.07),.16,.14,.5);n=round(W/.45)
    for i in range(n+1):b.beam('wood',(x0+W*i/n,0,ztop-.09),(x0+W*i/n,-oe,ztop-.09-oe*sl),.05,.07)
    b.beam('wood',(x0-.1,-oe-.02,ztop-.06-oe*sl),(x0+W+.1,-oe-.02,ztop-.06-oe*sl),.05,.08)
    # 2층
    z0=ztop+.12;z1=H2-.17
    for i in range(bays):
        a,c=x0+bw*i+p/2,x0+bw*(i+1)-p/2;L=(lit>>(i+4))&1
        if st in(0,3) and z1-z0<1.5: # 무시코마도
            b.quad('plaster',[(a,.0,z0-.1),(c,.0,z0-.1),(c,.0,z0+.16),(a,.0,z0+.16)],[(0,0),(1,0),(1,.13),(0,.13)]);b.quad('plaster',[(a,.0,z1-.16),(c,.0,z1-.16),(c,.0,z1+.05),(a,.0,z1+.05)],[(0,0),(1,0),(1,.1),(0,.1)]);n=9;m0,m1=a+.12,c-.12
            for xa,xb in((a,m0),(m1,c)):b.quad('plaster',[(xa,0,z0+.16),(xb,0,z0+.16),(xb,0,z1-.16),(xa,0,z1-.16)],[(0,0),(.1,0),(.1,.5),(0,.5)])
            for q in range(n+1):
                xx=m0+(m1-m0)*q/n;b.cyl('plaster',[(z0+.14,.036),(z1-.14,.036)],8,(xx,.02),.5)
            shoji(b,m0,m1,z0+.1,z1-.1,.09,L)
        else:
            b.box('wood',((a+c)/2,0,z0+.38),(c-a,.12,.08),1);b.quad('plaster',[(a,.01,z0-.1),(c,.01,z0-.1),(c,.01,z0+.36),(a,.01,z0+.36)],[(0,0),(1,0),(1,.2),(0,.2)]);lattice(b,a,c,z0+.42,z1,0,.10 if st%2 else .15,.024,.03,2);shoji(b,a,c,z0+.42,z1+.05,.06,L)
            if r.rand()<.5: # 발
                zz=z1-.02;h=(z1-z0)*.52;n=round(h/.022)
                for q in range(n):b.box('bamboo',((a+c)/2,-.10,zz-q*.022),(c-a-.06,.006,.0165),1,skip='-x+x+y')
                for xx in(a+.25,c-.25):b.box('noren_b',(xx,-.106,zz-h/2),(.018,.006,h),1)
        if st in(1,4) and i<bays: # 난간
            for zz in(z0+.42,z0+.72):b.box('wood',((a+c)/2,-.2,zz),(c-a+p,.035,.04),1)
            for q in range(4):b.box('wood',(a+(c-a)*q/3,-.2,z0+.48),(.03,.03,.5),1)
    gable(b,x0,x0+W,0,D,H2,.48,.9,.38);return b.done()
def kura():
    b=B('kura');W,D,H=6,7.5,4.6;b.box('ishigaki',(0,D/2,.3),(W+.2,D+.2,.6),.5,skip='-z');b.box('white',(0,D/2,H/2+.3),(W,D,H-.4),.4);b.box('plank',(0,D/2,1.25),(W+.06,D+.06,1.4),.8,skip='-z')
    for q in range(3):b.box('white',(0,-.02-.04*q,1.75),(1.9-.16*q,.12,2.5-.12*q),.5)
    b.box('metal',(0,-.13,1.6),(1.25,.08,2.05),1)
    for s in(-1,1):b.box('white',(0,-.05 if s<0 else D+.02,3.9),(1.1,.12,.9),.5);b.box('dark',(0,-.12 if s<0 else D+.09,3.9),(.7,.02,.55),.5)
    b.box('white',(0,D/2,H+.05),(W+.25,D+.25,.24),.4);gable(b,-W/2,W/2,0,D,H+.05,.56,.55,.4,raft=False)
    for s in(-1,1):b.quad('white',[(s*W/2,0,H),(s*W/2,D,H),(s*W/2,D/2,H+D/2*.56+.2)][::s],[(0,0),(2,0),(1,1)])
    return b.done()
def wallseg():
    b=B('wall');L=4;b.box('ishigaki',(0,0,.22),(L,.62,.44),.5,skip='-z-x+x');b.box('earth',(0,0,1.2),(L,.42,1.55),.4,skip='-x+x-z');
    for z in(.75,1.12,1.49):
        for s in(-1,1):b.box('white',(0,s*.213,z),(L,.012,.05),.4,skip='-x+x')
    b.box('wood',(0,0,2.02),(L,.56,.1),1,skip='-x+x');b.box('wood',(L/2-.08,0,1.15),(.13,.5,1.7),1)
    for s in(-1,1):
        c=1/sqrt(1.25);dn=(0,s*c,-.5*c);nr=(0,s*.5*c,c);b.tiles((-L/2 if s<0 else L/2,0,2.42),(1 if s<0 else -1,0,0),dn,nr,L,.62);b.quad('wood',[(-L/2,0,2.38),(L/2,0,2.38),(L/2,s*.55,2.1),(-L/2,s*.55,2.1)][::-s],[(0,0),(0,L),(.6,L),(.6,0)])
    b.ridge((-L/2,0,2.42),(L/2,0,2.42),.2,.22,False);return b.done()
def gate():
    b=B('gate');W=4.4
    for s in(-1,1):b.box('wood',(s*W/2,0,1.9),(.36,.30,3.8),.6);b.box('wood',(s*W/2,1.6,1.8),(.24,.24,3.6),.6);b.beam('wood',(s*W/2,0,2.9),(s*W/2,1.6,2.9),.14,.22);b.beam('wood',(s*W/2,0,.6),(s*W/2,1.6,.6),.12,.16);b.box('stone',(s*W/2,0,.08),(.6,.55,.16),1);b.box('stone',(s*W/2,1.6,.08),(.45,.45,.16),1)
    b.box('wood',(0,0,3.35),(W+1.5,.34,.42),.6);b.box('wood',(0,1.6,3.4),(W+1.2,.2,.28),.6);b.box('wood',(0,0,3.78),(W+1.9,.24,.24),.6)
    for s in(-1,1): # 열린 문짝
        q=Matrix.Rotation(-s*1.25,3,'Z');c=Vector((s*(W/2-.2),.12,1.65))+q@Vector((-s*1.0,0,0));b.box('plank',tuple(c),(2.0,.09,3.0),.8,q)
        for zz in(.5,1.6,2.8):b.box('metal',tuple(c+Vector((0,0,zz-1.65))),(2.02,.11,.09),1,q)
    for i in range(7):b.beam('wood',(-W/2-.8+(W+1.6)*i/6,-.9,3.86),(-W/2-.8+(W+1.6)*i/6,2.4,3.86),.12,.16)
    gable(b,-W/2-.9,W/2+.9,-.3,1.9,3.9,.55,1.0,.4);b.empty('LAMP_0',(-W/2,-.55,2.6));b.empty('LAMP_1',(W/2,-.55,2.6));return b.done()
def pagoda():
    b=B('pagoda');n=5;z=1.1;b.box('ishigaki',(0,0,.5),(10.5,10.5,1.0),.5,skip='-z');b.box('stone',(0,0,1.05),(10.9,10.9,.14),.5)
    for s in(-1,1):
        for q in range(4):b.box('stone',(0,s*(5.45+.32*(3-q)+.0),.14+.27*q),(3,.34,.28),.6);b.box('stone',(s*(5.45+.32*(3-q)),0,.14+.27*q),(.34,3,.28),.6)
    for t in range(n):
        w=6.6-.62*t;h=3.9 if t==0 else 2.75;hw=w/2;b.box('wood',(0,0,z+h/2),(w-.3,w-.3,h),.5)
        for a in range(4):
            M=Matrix.Rotation(a*pi/2,3,'Z');P=lambda x,y,zz:tuple(M@Vector((x,y,zz)));bx=lambda k,c,s_,sc=1:b.box(k,P(*c),s_,sc,M)
            for i in range(4):bx('vermil' if False else 'wood',(-hw+w*i/3,-hw,z+h/2),(.26,.26,h))
            for zz in(.12,h*.62,h-.12):bx('wood',(0,-hw-.03,z+zz),(w+.35,.22,.2))
            for i in range(3):
                a0=-hw+w*i/3+.13;a1=a0+w/3-.26
                if i==1:bx('plank',((a0+a1)/2,-hw+.05,z+h*.34),(a1-a0,.08,h*.5));bx('metal',((a0+a1)/2,-hw,z+h*.34),(.05,.04,h*.5))
                else:
                    b.quad('paper_lit' if t<4 else 'paper_dark',[P(a0,-hw+.08,z+.25),P(a1,-hw+.08,z+.25),P(a1,-hw+.08,z+h*.58),P(a0,-hw+.08,z+h*.58)],[(0,0),(1,0),(1,1),(0,1)])
                    for q in range(9):bx('wood',(a0+(a1-a0)*(q+.5)/9,-hw+.02,z+h*.33),(.07,.07,h*.5))
            # 공포
            for i in range(4):
                x=-hw+w*i/3
                for q in range(3):bx('wood',(x,-hw-.22-.30*q,z+h-.05+.22*q),(.30+.36*q if q<2 else .5,.5+.2*q,.15));bx('wood',(x,-hw-.42-.30*q,z+h+.07+.22*q),(.2,.2,.1))
            bx('wood',(0,-hw-.95,z+h+.62),(w+2.3,.16,.18))
            if t: # 난간
                for zz in(.30,.62):bx('wood',(0,-hw-.62,z+zz-.05),(w+1.4,.07,.08))
                for i in range(6):bx('wood',(-hw-.6+(w+1.2)*i/5,-hw-.62,z+.28),(.08,.08,.66))
        if t:b.box('deck',(0,0,z-.05),(w+1.35,w+1.35,.12),1)
        ov=2.35-.10*t;tw=(6.6-.62*(t+1))/2+.35
        hip(b,-hw,hw,-hw,hw,z+h+.62,1.55 if t<n-1 else 2.4,ov,.28,topw=tw if t<n-1 else 0.01,rg=False)
        for q in range(4):
            M=Matrix.Rotation(q*pi/2,3,'Z');c=M@Vector((hw+ov-.15,hw+ov-.15,z+h+.30));b.cyl('metal',[(-.22,.10),(-.05,.075),(0,.02)],8,tuple(c))
        z+=h+.62+(1.55 if t<n-1 else 2.4)-.12
    b.box('metal',(0,0,z+.25),(1.1,1.1,.6),1);b.cyl('metal',[(0,.09),(8.6,.05)],8,(0,0,z+.4))
    b.cyl('metal',[(.5,.3),(.8,.5),(1.0,.12)],14,(0,0,z+.2))
    for q in range(9):r=.62-.035*q;b.cyl('metal',[(-.05,r-.09),(-.05,r),(.07,r),(.07,r-.09),(-.05,r-.09)],18,(0,0,z+1.7+.58*q));b.box('metal',(0,0,z+1.7+.58*q),(2*r-.05,.05,.05));b.box('metal',(0,0,z+1.7+.58*q),(.05,2*r-.05,.05))
    b.cyl('gold',[(0,.02),(.12,.16),(.3,.14),(.5,.01)],12,(0,0,z+8.9));b.empty('TOP',(0,0,z));print('pagoda h',z+9.4);return b.done()
def hall():
    b=B('hall');W,D,H=17,12,4.6;zb=1.1;b.box('ishigaki',(0,D/2,.25),(W+5,D+5,.5),.5,skip='-z');b.box('deck',(0,D/2,zb),(W+3.4,D+3.4,.16),1)
    for i in range(12):
        for yy in(-1.5,D+1.5):b.box('wood',(-W/2-1.5+(W+3)*i/11,yy,.75),(.2,.2,.6),1)
    for q in range(4):b.box('deck',(0,-1.9-.36*(3-q),.18+.27*q),(5,.4,.12),1);
    for s in(-1,1):b.box('wood',(s*2.55,-2.4,.55),(.14,1.7,.7),1)
    n=8;nb=5;b.box('dark',(0,D/2,zb+H/2),(W-.8,D-.8,H),1)
    for a in range(4):
        w,d,k=(W,D,n) if a%2==0 else(D,W,nb);M=Matrix.Rotation(a*pi/2,3,'Z');P=lambda x,y,zz:tuple(M@Vector((x,y,zz))+Vector((0,D/2,0)));bx=lambda kk,c,s_,sc=1:b.box(kk,P(*c),s_,sc,M)
        for i in range(k+1):x=-w/2+w*i/k;b.cyl('wood',[(0,.17),(H,.16)],12,P(x,-d/2,zb),1);bx('wood',(x,-d/2-.35,zb+H+.05),(.26,1.1,.2));bx('wood',(x,-d/2-.1,zb+H-.12),(.9,.26,.16))
        for zz in(.15,2.7,3.25,H-.15):bx('wood',(0,-d/2,zb+zz),(w+.3,.2,.2))
        for i in range(k):
            a0=-w/2+w*i/k+.17;a1=a0+w/k-.34;L=a==0 or (i%2==0);b.quad('paper_lit' if L else 'paper_dark',[P(a0,-d/2+.06,zb+.25),P(a1,-d/2+.06,zb+.25),P(a1,-d/2+.06,zb+2.6),P(a0,-d/2+.06,zb+2.6)],[(0,0),(1.7,0),(1.7,2.3),(0,2.3)])
            for q in range(1,4):bx('wood',(a0+(a1-a0)*q/4,-d/2+.02,zb+1.42),(.04 if q!=2 else .1,.05,2.4))
            for q in range(1,7):bx('wood',((a0+a1)/2,-d/2+.03,zb+.25+2.35*q/7),(a1-a0,.03,.03))
            bx('plank',((a0+a1)/2,-d/2-.01,zb+.5),(a1-a0,.03,.5));bx('plaster',((a0+a1)/2,-d/2+.05,zb+3.85),(a1-a0,.05,1.0),.5)
        for i in range(10):bx('wood',(-w/2-1.55+(w+3.1)*i/9,-d/2-1.6,zb+.45),(.1,.1,.8)) if not(a==0 and 3<i<6) else None
        for zz in(.45,.82):
            if a==0:
                for s in(-1,1):bx('wood',(s*(w/4+2.2),-d/2-1.6,zb+zz),(w/2-1.2,.08,.09))
            else:bx('wood',(0,-d/2-1.6,zb+zz),(w+3.2,.08,.09))
    irimoya(b,-W/2,W/2,0,D,zb+H+.2,2.5,1.9,2.2)
    for i in range(3):b.empty('LAMP_%d'%i,((i-1)*4.2,-1.3,zb+2.6))
    return b.done()
def torii():
    b=B('torii');W=5.2
    for s in(-1,1):b.cyl('vermil',[(0,.30),(.5,.27),(5.3,.23)],18,(s*W/2,0));b.cyl('dark',[(0,.34),(.55,.32),(.56,.2)],18,(s*W/2,0))
    b.box('vermil',(0,0,4.35),(W+1.7,.26,.42),.6)
    for i in range(12):
        f=lambda x:5.45+.35*(abs(x)/4.2)**2.4;a,c=-4.2+.7*i,-4.2+.7*(i+1);b.beam('vermil',(a,0,f(a)),(c,0,f(c)),.4,.34,.6);b.beam('kawara',(a,0,f(a)+.24),(c,0,f(c)+.24),.62,.14,.6)
    b.box('vermil',(0,0,4.9),(.5,.2,.8),1);b.box('metal',(0,-.13,4.9),(.62,.06,.72),1);return b.done()
def props():
    b=B('toro') # 석등
    b.cyl('stone',[(0,.42),(.16,.42),(.2,.34),(.3,.3),(.31,.15),(1.05,.13),(1.1,.2),(1.2,.33),(1.32,.33)],6);
    for q in range(6):a=q*pi/3+pi/6;b.box('stone',(.22*cos(a),.22*sin(a),1.52),(.08,.08,.4),1)
    b.cyl('lantern',[(1.34,.155),(1.70,.155)],6);b.cyl('stone',[(1.7,.2),(1.72,.55),(1.80,.56),(2.0,.2),(2.04,.09),(2.12,.12),(2.26,.02)],6);b.empty('LAMP_0',(0,0,1.52));b.done()
    b=B('chochin') # 매다는 등
    pr=[(-.30,.10)]+[(-.28+.56*t,.105+.085*sin(pi*t)**.6+.006*(i%2)) for i,t in enumerate(np.linspace(0,1,21))]+[(.30,.10)];b.cyl('lantern',pr,20,sc=1);b.cyl('dark',[(-.36,.085),(-.355,.105),(-.29,.108),(-.29,.09)],16);b.cyl('dark',[(.29,.09),(.29,.108),(.355,.105),(.36,.085),(.36,.01)],16);b.cyl('metal',[(.36,.006),(.62,.006)],6);b.done()
    b=B('andon') # 길가 등롱
    b.box('stone',(0,0,.06),(.46,.46,.12),1);b.box('wood',(0,0,.6),(.11,.11,1.0),1);b.box('wood',(0,0,1.12),(.40,.40,.06),1);b.box('lantern',(0,0,1.42),(.30,.30,.54),1,tap=1.08)
    for x in(-1,1):
        for y in(-1,1):b.box('wood',(x*.165,y*.165,1.42),(.028,.028,.56),1)
    for z in(1.3,1.45,1.58):
        for s in(-1,1):b.box('wood',(0,s*.166,z),(.33,.012,.014));b.box('wood',(s*.166,0,z),(.012,.33,.014))
    hip(b,-.18,.18,-.18,.18,1.72,.18,.09,raft=False,topw=.01,rg=False) if False else b.box('wood',(0,0,1.77),(.52,.52,.10),1,tap=.45);b.done()
    b=B('tsuri') # 손에 드는 등
    pr=[(-.26,.08)]+[(-.24+.42*t,.085+.055*sin(pi*t)**.6+.005*(i%2)) for i,t in enumerate(np.linspace(0,1,15))]+[(.19,.08)];b.cyl('lantern',pr,18);b.cyl('dark',[(-.29,.06),(-.29,.088),(-.24,.09),(-.24,.07)],14);b.cyl('dark',[(.18,.07),(.18,.09),(.22,.088),(.22,.03)],14);b.cyl('metal',[(.22,.004),(.40,.004)],6);b.done()
    b=B('barrel')
    b.cyl('deck',[(0,.30),(.35,.35),(.72,.33),(.72,.30),(.66,.29),(.66,.01)],20,sc=2)
    for z in(.1,.36,.62):b.cyl('bamboo',[(z-.03,.345),(z-.03,.362),(z+.03,.362),(z+.03,.345)],20)
    b.done()
    b=B('oke') # 방화수통 더미
    b.cyl('deck',[(0,.42),(.8,.46),(.8,.42),(.72,.41),(.72,.01)],22,sc=2);[b.cyl('bamboo',[(z-.035,.44),(z-.035,.475),(z+.035,.475),(z+.035,.44)],22) for z in(.14,.62)]
    for i,(x,z) in enumerate(((-.27,.95),(0,.95),(.27,.95),(-.14,1.2),(.14,1.2),(0,1.45))):b.cyl('deck',[(-.11,.10),(.11,.125),(.11,.11),(.0,.1),(.0,.01)],12,(x,0,z),2)
    b.box('plank',(0,0,.83),(.95,.5,.03),1);b.box('plank',(0,0,1.72),(1.0,.62,.04),1);[b.box('wood',(s*.45,0,.86),(.06,.06,1.7),1) for s in(-1,1)];b.done()
    b=B('crate');b.box('deck',(0,0,.3),(.9,.6,.56),1)
    for s in(-1,1):[b.box('wood',(s*.42,0,.3),(.07,.66,.62),1)]
    b.done()
    b=B('bench');b.box('deck',(0,0,.42),(1.6,.55,.05),1);[b.box('wood',(x*.65,y*.2,.2),(.07,.07,.4),1) for x in(-1,1) for y in(-1,1)];b.box('noren_b',(0,0,.449),(1.2,.57,.01),1);b.done()
    b=B('fence') # 대울타리
    L=3
    for i in range(38):b.cyl('bamboo',[(0,.038),(1.75+.03*sin(i*5),.036)],7,(-L/2+L*(i+.5)/38,0))
    for z in(.35,.95,1.5):[b.box('bamboo',(0,s*.05,z),(L,.03,.06),1) for s in(-1,1)]
    b.done()
    b=B('sign');b.box('wood',(0,0,1.3),(.1,.1,2.6),1);b.box('deck',(0,-.08,1.75),(.42,.05,1.25),1);b.box('wood',(0,-.06,2.45),(.7,.4,.05),1);b.done()
    b=B('steps') # 돌계단 1단 폭3
    b.box('stone',(0,0,.08),(4,.42,.16),.6,skip='-z');b.done()
def bridge():
    b=B('bridge');L=60;W=7;n=60;f=lambda x:1.3*(1-(2*x/L)**2)
    for i in range(n):
        a=-L/2+L*i/n;c=a+L/n;b.beam('deck',(a,0,f(a)-.06),(c,0,f(c)-.06),W,.12,1) if False else [b.quad('deck',[(a+(c-a)*q/4+.012,-W/2,f(a+(c-a)*q/4)),(a+(c-a)*(q+1)/4-.012,-W/2,f(a+(c-a)*(q+1)/4)),(a+(c-a)*(q+1)/4-.012,W/2,f(a+(c-a)*(q+1)/4)),(a+(c-a)*q/4+.012,W/2,f(a+(c-a)*q/4))],[(.13*i+q*.2,0),(.13*i+q*.2+.19,0),(.13*i+q*.2+.19,W),(.13*i+q*.2,W)]) for q in range(4)]
        b.quad('plank',[(a,-W/2,f(a)-.1),(a,W/2,f(a)-.1),(c,W/2,f(c)-.1),(c,-W/2,f(c)-.1)],[(0,0),(W,0),(W,1),(0,1)])
        for s in(-1,0,1):b.beam('wood',(a,s*(W/2-.25),f(a)-.32),(c,s*(W/2-.25),f(c)-.32),.36,.44)
        for s in(-1,1):
            for zz,h in((.98,.12),(.55,.09)):b.beam('wood',(a,s*(W/2-.1),f(a)+zz),(c,s*(W/2-.1),f(c)+zz),.12,h)
            b.beam('wood',(a,s*(W/2-.08),f(a)+.04),(c,s*(W/2-.08),f(c)+.04),.2,.16)
            if i%2==0:b.box('wood',(a,s*(W/2-.1),f(a)+.5),(.13,.13,1.0),1)
    for i in range(7):
        x=-L/2+L*i/6
        for s in(-1,1):b.cyl('wood',[(f(x)-.3,.19),(f(x)+1.18,.17)],14,(x,s*(W/2-.1)));z=f(x)+1.18;b.cyl('metal',[(z-.12,.19),(z,.20),(z+.03,.12),(z+.08,.10),(z+.16,.19),(z+.26,.19),(z+.38,.07),(z+.48,.01)],14,(x,s*(W/2-.1)))
        if 0<i<6:
            for s in(-1,0,1):b.cyl('wood',[(-5.2,.26),(f(x)-.4,.22)],12,(x,s*(W/2-.5)))
            b.box('wood',(x,0,f(x)-.66),(.34,W+.6,.36),1);b.box('wood',(x,0,-1.9),(.16,W-.8,.26),1)
    b.done()
def tree(name,kind,seed,H):
    b=B(name);r=R0(seed);tips=[]
    def br(p,d,L,R,lv):
        n=5;pts=[Vector(p)];d=Vector(d)
        for i in range(n):
            d=(d+Vector(r.normal(size=3))*(.16 if kind!='pine' else .22)+Vector((0,0,.05 if kind!='willow' else .02))).normalized();pts.append(pts[-1]+d*L/n)
        k=max(5,10-lv*2);D=b.m('bark');b0=len(D[0])
        for i,q in enumerate(pts):
            t=(pts[min(i+1,n)]-pts[max(i-1,0)]).normalized();a=t.orthogonal().normalized();c=t.cross(a);rr=R*(1-.45*i/n)*(1.5 if lv==0 and i==0 else 1)
            for j in range(k):an=2*pi*j/k;D[0].append(tuple(q+(a*cos(an)+c*sin(an))*rr*(1+.12*sin(j*3+i))))
        for i in range(n):
            for j in range(k):q=(j+1)%k;D[1].append((b0+i*k+j,b0+i*k+q,b0+(i+1)*k+q,b0+(i+1)*k+j));u=R*6.28/k;D[2].append([(j*u,i*L/n),((j+1)*u,i*L/n),((j+1)*u,(i+1)*L/n),(j*u,(i+1)*L/n)]);D[3].append(True)
        if lv<(3 if kind=='sakura' else 2):
            m=4 if lv==0 else 3
            for q in range(m):
                i=n-(q%3 if lv else q%3);a=q*2*pi/m+r.rand()*1.2;t=(pts[-1]-pts[-2]).normalized();o=t.orthogonal().normalized();o=o*cos(a)+t.cross(o)*sin(a);sp=.95 if kind=='sakura' else 1.2;nd=(t*.55+o*sp*r.uniform(.6,1)+Vector((0,0,.18 if kind=='sakura' else 0))).normalized();br(pts[i],nd,L*r.uniform(.62,.85),R*.52,lv+1)
        else:tips.extend(pts[2:])
        if lv>=1 and kind!='willow':tips.append(pts[-1])
    br((0,0,-.1),(.16,.05,1),H*(.42 if kind!='willow' else .5),H*.03,0);k=kind;C=np.mean([t[:] for t in tips],0)
    for t in tips:
        for q in range(3 if kind=='sakura' else 2 if kind=='willow' else 1):
            if kind=='willow':
                w,h=.85,r.uniform(1.8,3.0);a=r.rand()*pi;d=Vector((cos(a),sin(a),0));c=t+Vector(r.normal(size=3))*.15;c.z=max(c.z,h+.5)
                b.quad(k,[c-d*w/2-Vector((0,0,h)),c+d*w/2-Vector((0,0,h)),c+d*w/2,c-d*w/2],[(0,0),(1,0),(1,1),(0,1)],True)
            else:
                s=r.uniform(.55,.95)*(H/7);n_=Vector(r.normal(size=3));n_=Vector((0,0,1))+n_*.22 if kind=='pine' else n_+Vector(t-Vector(C)).normalized()*1.2;n_.normalize();a=n_.orthogonal().normalized();c=n_.cross(a);p=t+Vector(r.normal(size=3))*(.34 if kind!='pine' else .2)*(H/7);b.quad(k,[p-a*s-c*s,p+a*s-c*s,p+a*s+c*s,p-a*s+c*s],[(0,0),(1,0),(1,1),(0,1)],True)
    o=b.done(False);
    # 잎 법선을 바깥쪽으로 (부드러운 명암)
    me=o.data;CC=Vector(C);nm=[]
    mi=[i for i,m in enumerate(me.materials) if m.name==k][0];lf=set()
    for p in me.polygons:
        if p.material_index==mi:lf.update(p.vertices)
    for v in me.vertices:nm.append(tuple((v.co-CC).normalized()) if v.index in lf else tuple(v.normal))
    me.normals_split_custom_set_from_vertices(nm)
    if not PREV:
        bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.ops.export_scene.gltf(filepath=OUT+name+'.glb',export_format='GLB',use_selection=True,export_yup=True,export_animations=False)
    return o
def shop(name,kind):
    '''앞이 트인 가게: 안이 들여다보이고 들어갈 수 있다'''
    b=B(name);W,D,H1,H2=7.6,11,2.95,5.7;p=.15;x0=-W/2;R=5.2;b.box('stone',(0,D/2,.09),(W+.12,D+.12,.18),.7,skip='-z')
    for sx in(-1,1):
        b.quad('plank',[(sx*(W/2-.03),0 if sx>0 else D,.18),(sx*(W/2-.03),D if sx>0 else 0,.18),(sx*(W/2-.03),D if sx>0 else 0,H2),(sx*(W/2-.03),0 if sx>0 else D,H2)],[(0,0),(D/1.2,0),(D/1.2,H2/1.2),(0,H2/1.2)]);b.quad('plaster',[(sx*(W/2-.06),0,.18),(sx*(W/2-.06),R,.18),(sx*(W/2-.06),R,H1),(sx*(W/2-.06),0,H1)][::-sx],[(0,0),(R/2,0),(R/2,1.4),(0,1.4)])
        for i in range(7):b.box('wood',(sx*(W/2-.02),D*i/6,H2/2),(.1,.13,H2),1)
        ym=D/2;zr=H2+D/2*.48+.1;b.quad('plaster',[(sx*(W/2-.04),0,H2),(sx*(W/2-.04),D,H2),(sx*(W/2-.04),ym,zr)][::sx],[(0,0),(D/2,0),(D/4,(zr-H2)/2)]);b.beam('wood',(sx*(W/2-.02),0,H2),(sx*(W/2-.02),D,H2),.1,.18)
    b.quad('plaster',[(W/2,D-.03,.18),(-W/2,D-.03,.18),(-W/2,D-.03,H2),(W/2,D-.03,H2)],[(0,0),(W/2,0),(W/2,H2/2),(0,H2/2)])
    for x in(-W/2,0,W/2):b.box('wood',(x,0,H2/2 if x else H1/2),(p,p,H2 if x else H1),1)
    b.box('wood',(0,-.01,H1),(W+.1,.18,.3),1);b.box('wood',(0,0,H2-.05),(W+.1,.17,.24),1);b.box('deck',(0,R/2+.55,.36),(W-.2,R-1.0,.36),1);b.box('straw',(0,R/2+.62,.55),(W-.3,R-1.2,.03),1);b.box('plank',(0,R/2,H1-.02),(W-.1,R,.06),1);b.box('plaster',(0,R,H1/2),(W-.1,.1,H1),.5)
    for i in range(5):b.box('wood',(0,.6+i*1.05,H1-.12),(W-.1,.12,.16),1)
    for s in(-1,1): # 안쪽 장지문
        a,c=(s*1.85-1.55,s*1.85+1.55);shoji(b,a,c,.56,2.3,R-.08,1);lattice(b,a,c,.56,2.3,R-.10,.31,.02,.02,6)
    for sx in(-1,1): # 선반
        for z in(1.05,1.55,2.05):b.box('deck',(sx*(W/2-.32),2.6,z),(.42,3.4,.035),1)
        for y in(1.0,2.6,4.2):b.box('wood',(sx*(W/2-.32),y,1.35),(.40,.045,1.6),1)
    r=R0(len(kind)*7+3);lan=lambda c,s_=1.:b.cyl('lantern',[(c[2]+(z-.0)*s_,q*s_) for z,q in [(-.17,.05)]+[(-.16+.32*t,.06+.055*sin(pi*t)**.6) for t in np.linspace(0,1,9)]+[(.17,.05)]],12,(c[0],c[1]))
    if kind=='lamp':
        for sx in(-1,1):
            for z in(1.05,1.55,2.05):
                for k in range(6):
                    if r.rand()<.8:lan((sx*(W/2-.32),1.2+k*.56,z+.20),r.uniform(.75,1.05))
        for k in range(9):x=-2.6+k*.65;zz=2.35+.12*(k%3);b.cyl('metal',[(zz+.17,.004),(H1-.05,.004)],4,(x,1.0+.7*(k%2)));lan((x,1.0+.7*(k%2),zz),1.15)
        b.box('deck',(1.1,1.75,.78),(1.3,.6,.06),1);[b.box('wood',(1.1+q*.55,1.75,.66),(.06,.5,.22),1) for q in(-1,1)];b.box('paper_dark',(1.0,1.7,.82),(.35,.28,.015),1);b.cyl('bamboo',[(.82,.05),(1.02,.06)],8,(1.55,1.75))
    elif kind=='soba':
        b.box('deck',(-1.0,1.05,.95),(4.2,.55,.07),1);b.box('plank',(-1.0,1.0,.6),(4.1,.1,.7),1)
        for k in range(5):b.cyl('noren_a',[(.99,.05),(1.0,.055),(1.07,.095),(1.07,.085),(1.02,.05)],14,(-2.8+k*.85,1.02))
        b.cyl('metal',[(.55,.34),(.95,.38),(.95,.34),(.8,.3)],18,(2.3,2.4));b.cyl('stone',[(.36,.42),(.7,.42)],14,(2.3,2.4))
        for k in range(10):b.cyl('white' if k%2 else 'noren_a',[(1.09+.5*(k%3),.05),(1.13+.5*(k%3),.09),(1.2+.5*(k%3),.10)],12,(-(W/2-.32),1.2+k*.33))
    elif kind=='cloth':
        for sx in(-1,1):
            for z in(1.05,1.55,2.05):
                for k in range(8):
                    if r.rand()<.9:b.cyl(['noren_a','noren_b','noren_c','white','flower'][r.randint(5)],[(-.18,.075),(.18,.075)],10,(sx*(W/2-.32),1.15+k*.4,z+.09),1,ax=Matrix(((0,0,1),(0,1,0),(-1,0,0))))
        for k in range(4):b.box(['noren_a','flower','noren_c','noren_b'][k],(-2.3+k*1.5,3.4,1.55),(1.05,.05,1.5),1);b.box('wood',(-2.3+k*1.5,3.4,2.33),(1.35,.05,.05),1)
    else: # 술집
        for k in range(8):b.cyl('straw',[(.57+.62*(k//5),.26),(.7+.62*(k//5),.33),(1.05+.62*(k//5),.33),(1.18+.62*(k//5),.26)],16,(-2.6+(k%5)*.72+.36*(k//5),3.9),2)
        for k in range(12):b.cyl('white',[(1.07+.5*(k%3),.05),(1.18+.5*(k%3),.055),(1.24+.5*(k%3),.02),(1.29+.5*(k%3),.028)],10,(W/2-.32,1.15+k*.28))
        for q in(-1,1):b.box('deck',(q*1.6,1.7,.82),(1.2,.7,.05),1);b.box('wood',(q*1.6,1.7,.69),(.9,.5,.2),1)
    nk={'lamp':'flower','soba':'noren_a','cloth':'noren_c','sake':'noren_b'}[kind]
    for q in range(8):
        g=W/8-.05;xa=-W/2+.1+(W-.2)/8*q;b.quad(nk,[(xa,-.16,1.98),(xa+g,-.16,1.98),(xa+g,-.13,2.72),(xa,-.13,2.72)],[(q/8,0),((q+1)/8,0),((q+1)/8,1),(q/8,1)],True)
    b.cyl('bamboo',[(-W/2-.1,.018),(W/2+.1,.018)],8,(0,-.13,2.74),1,ax=Matrix(((0,0,1),(0,1,0),(-1,0,0))))
    oe=1.05;sl=.36;c=1/sqrt(1+sl*sl);zt=H1+.55;b.tiles((x0-.12,-.05,zt),(1,0,0),(0,-c,-sl*c),(0,-sl*c,c),W+.24,oe/c);b.quad('plank',[(x0-.12,-.05,zt-.03),(x0+W+.12,-.05,zt-.03),(x0+W+.12,-.05-oe,zt-.03-oe*sl),(x0-.12,-.05-oe,zt-.03-oe*sl)],[(0,0),(0,W),(oe,W),(oe,0)]);b.beam('wood',(x0-.1,-oe-.02,zt-.06-oe*sl),(x0+W+.1,-oe-.02,zt-.06-oe*sl),.05,.08)
    for i in range(4):
        a,e=x0+W/4*i+.08,x0+W/4*(i+1)-.08;b.box('wood',(a-.08,0,(zt+H2)/2),(.13,.13,H2-zt),1);b.quad('plaster',[(a,.01,zt),(e,.01,zt),(e,.01,zt+.5),(a,.01,zt+.5)],[(0,0),(1,0),(1,.2),(0,.2)]);lattice(b,a,e,zt+.5,H2-.17,0,.12,.024,.03,2);shoji(b,a,e,zt+.5,H2-.1,.06,i%2==0)
    b.box('deck',(W/2+.05,-.75,3.05),(.07,.62,1.25),1);b.box('wood',(W/2+.05,-.45,3.72),(.05,1.2,.06),1)
    gable(b,x0,x0+W,0,D,H2,.48,.9,.38);b.empty('LAMP_0',(-W/2+.4,-.62,2.12));b.empty('LAMP_1',(W/2-.4,-.62,2.12));b.empty('ROOM',(0,2.6,2.2));return b.done()
def props3():
    X90=Matrix(((0,0,1),(0,1,0),(-1,0,0)))
    b=B('yatai') # 포장마차
    for x in(-1,1):
        for y in(-.45,.45):b.box('wood',(x*1.0,y,1.15),(.07,.07,2.3),1)
        b.cyl('wood',[(-.04,.36),(-.04,.42),(.04,.42),(.04,.36)],18,(x*1.12,.1,.42),1,ax=X90)
        for q in range(6):a=q*pi/6;b.beam('wood',(x*1.12,.1-.38*cos(a),.42-.38*sin(a)),(x*1.12,.1+.38*cos(a),.42+.38*sin(a)),.04,.04)
    b.box('deck',(0,0,.95),(2.15,1.05,.07),1);b.box('plank',(0,0,.7),(2.0,.85,.45),1);b.box('deck',(0,-.62,.93),(2.15,.24,.04),1)
    for s in(-1,1):b.quad('noren_b',[(-1.25,0,2.62),(1.25,0,2.62),(1.25,s*.82,2.22),(-1.25,s*.82,2.22)][::-s],[(0,1),(1,1),(1,0),(0,0)])
    for q in range(6):b.quad('noren_a',[(-1.05+.35*q,-.56,1.78),(-1.05+.35*q+.32,-.56,1.78),(-1.05+.35*q+.32,-.53,2.2),(-1.05+.35*q,-.53,2.2)],[(q/6,0),((q+1)/6,0),((q+1)/6,1),(q/6,1)])
    b.cyl('metal',[(.98,.2),(1.18,.23),(1.18,.2),(1.12,.18)],16,(.55,.1))
    for k in range(4):b.cyl('white',[(.99,.045),(1.0,.05),(1.07,.085)],12,(-.75+.27*k,-.62))
    for k in range(3):b.cyl('noren_a',[(1.0+.05*k,.05),(1.06+.05*k,.09)],12,(-.6,.2))
    b.empty('LAMP_0',(-1.15,-.75,1.95));b.empty('STEAM',(.55,-.1,1.2));b.done()
    b=B('stall') # 노점
    for x in(-1,1):b.box('bamboo',(x*1.3,.55,1.2),(.06,.06,2.4),1);b.box('bamboo',(x*1.3,-.65,1.05),(.06,.06,2.1),1)
    for q in range(6):b.quad('noren_b' if q%2 else 'white',[(-1.4+q*.467,-.95,2.02),(-1.4+(q+1)*.467,-.95,2.02),(-1.4+(q+1)*.467,.65,2.45),(-1.4+q*.467,.65,2.45)],[(0,0),(.4,0),(.4,1),(0,1)])
    b.box('deck',(0,0,.72),(2.5,1.0,.05),1);[b.box('wood',(x*1.1,y*.4,.35),(.08,.08,.7),1) for x in(-1,1) for y in(-1,1)]
    r=R0(5);
    for i in range(4):
        x=-.9+.6*i;b.box('deck',(x,-.05,.80),(.52,.75,.11),1);k=['flower','bamboo','moss','straw'][i]
        for q in range(14):b.cyl(k,[(.84,.01),(.87,.05),(.92,.055),(.96,.02)],8,(x-.18+.12*(q%4),-.32+.16*(q//4)+r.rand()*.03),2)
    b.empty('LAMP_0',(1.3,-.8,1.75));b.done()
    b=B('cart') # 짐수레
    b.box('deck',(0,0,.72),(1.1,2.3,.06),1);[b.box('wood',(s*.5,.3,.70),(.09,3.5,.1),1) for s in(-1,1)];b.box('wood',(0,-1.4+3.3,.72),(1.15,.07,.07),1)
    for x in(-1,1):
        b.cyl('wood',[(-.05,.50),(-.05,.58),(.05,.58),(.05,.50),(-.05,.50)],22,(x*.68,0,.58),1,ax=X90);b.cyl('metal',[(-.08,.08),(.08,.08)],10,(x*.68,0,.58),1,ax=X90)
        for q in range(7):a=q*pi/7;b.beam('wood',(x*.68,-.52*cos(a),.58-.52*sin(a)),(x*.68,.52*cos(a),.58+.52*sin(a)),.05,.04)
    for k,(x,y,z) in enumerate(((-.25,-.7,1.0),(.25,-.65,1.0),(-.2,.0,1.0),(.27,.05,1.0),(0,-.35,1.42))):b.cyl('straw',[(-.32,.12),(-.28,.24),(.28,.24),(.32,.12)],12,(x,y,z),2,ax=Matrix(((1,0,0),(0,0,1),(0,-1,0))))
    b.done()
    b=B('hay') # 짚더미 (뛰어내리는 곳)
    b.box('deck',(0,0,.12),(3.0,2.2,.2),1)
    for s in(-1,1):b.box('deck',(s*1.45,0,.42),(.07,2.2,.5),1);b.box('deck',(0,s*1.07,.42),(3.0,.07,.5),1)
    r=R0(8);N=16;M=11;P=[[(-1.4+2.8*i/N,-1.02+2.04*j/M,.45+.80*(1-(2*i/N-1)**4)*(1-(2*j/M-1)**4)*(.86+.24*r.rand())) for i in range(N+1)] for j in range(M+1)]
    for j in range(M):
        for i in range(N):b.quad('straw',[P[j][i],P[j][i+1],P[j+1][i+1],P[j+1][i]],[(i*.17,j*.17),(i*.17+.17,j*.17),(i*.17+.17,j*.17+.17),(i*.17,j*.17+.17)],True)
    for k in range(150):x,y=r.uniform(-1.4,1.4),r.uniform(-1,1);z=.5+.75*(1-(x/1.4)**4)*(1-y**4);a=r.rand()*6.28;L=r.uniform(.15,.4);b.beam('straw',(x,y,z),(x+L*cos(a),y+L*sin(a),z+r.uniform(-.05,.22)),.012,.008)
    b.done()
    b=B('laundry') # 빨랫줄
    for s in(-1,1):b.box('bamboo',(s*2.2,0,1.25),(.06,.06,2.5),1)
    b.cyl('bamboo',[(-2.4,.022),(2.4,.022)],7,(0,0,2.35),1,ax=X90);r=R0(3);x=-1.9
    for k,c in enumerate(['cl_w','noren_a','cl_w','cl_f','noren_c']):
        w=[.8,.62,.5,.7,.6][k];h=[1.1,1.35,.8,1.2,1.0][k]
        for t in range(5):z0,z1=2.36-h*t/5,2.36-h*(t+1)/5;f=lambda q:.05*sin(q*1.4+k);b.quad(c,[(x,f(t+1),z1),(x+w,f(t+1)+.03,z1),(x+w,f(t)+.03,z0),(x,f(t),z0)],[(0,1-(t+1)/5),(1,1-(t+1)/5),(1,1-t/5),(0,1-t/5)],True)
        x+=w+.10
    b.done()
    for nm,c in(('nobori_a','noren_b'),('nobori_b','noren_a'),('nobori_c','cl_w')): # 세로 깃발
        b=B(nm);b.cyl('bamboo',[(0,.03),(3.6,.02)],7);b.cyl('bamboo',[(0,.013),(.62,.013)],6,(0,0,3.45),1,ax=X90)
        for t in range(10):z0,z1=3.44-.27*t,3.44-.27*(t+1);f=lambda q:.03*sin(q*.9);b.quad(c,[(.03,f(t+1),z1),(.60,f(t+1)*2,z1),(.60,f(t)*2,z0),(.03,f(t),z0)],[(0,1-(t+1)/10),(1,1-(t+1)/10),(1,1-t/10),(0,1-t/10)],True)
        b.box('stone',(0,0,.08),(.34,.34,.16),1);b.done()
    b=B('lines') # 길을 가로지르는 등 줄 (8m)
    f=lambda x:4.55+.55*(x/4.4)**2
    for i in range(16):a=-4.4+8.8*i/16;c=a+.55;b.beam('metal',(a,0,f(a)),(c,0,f(c)),.015,.015)
    for k in range(9):
        x=-3.6+.9*k;z=f(x)-.30;b.cyl('metal',[(z+.17,.004),(z+.30,.004)],4,(x,0));b.cyl('lantern',[(z-.19,.05)]+[(z-.18+.36*t,.07+.075*sin(pi*t)**.6) for t in np.linspace(0,1,9)]+[(z+.19,.05)],12,(x,0));b.cyl('dark',[(z-.21,.05),(z-.18,.075)],10,(x,0));b.cyl('dark',[(z+.18,.075),(z+.21,.05)],10,(x,0))
    b.done()
    b=B('umbrella') # 지우산 (펼침, 손잡이 원점)
    b.cyl('bamboo',[(-.15,.012),(.95,.010)],7);n=24;rr=.62
    for i in range(n):
        a,c=2*pi*i/n,2*pi*(i+1)/n
        for (r0,z0),(r1,z1),k in(((.0,.93),(.26,.85),'flower'),((.26,.85),(.36,.81),'white'),((.36,.81),(rr,.70),'flower')):b.quad(k,[(r0*cos(a),r0*sin(a),z0),(r1*cos(a),r1*sin(a),z1),(r1*cos(c),r1*sin(c),z1),(r0*cos(c),r0*sin(c),z0)],[(0,0),(0,r1),(.1,r1),(.1,0)],True)
        if i%2==0:b.beam('bamboo',(0,0,.55),(.34*cos(a),.34*sin(a),.80),.006,.006)
    b.done()
    b=B('well') # 우물
    for q in range(4):a=q*pi/2;b.box('stone',(.55*cos(a),.55*sin(a),.38),(.14 if q%2==0 else 1.24,1.24 if q%2==0 else .14,.76),1)
    b.quad('dark',[(-.5,-.5,.35),(.5,-.5,.35),(.5,.5,.35),(-.5,.5,.35)],[(0,0)]*4);[b.box('wood',(s*.8,0,1.2),(.11,.11,2.4),1) for s in(-1,1)];b.box('wood',(0,0,2.1),(1.8,.1,.12),1);b.cyl('wood',[(-.06,.16),(-.03,.11),(.03,.11),(.06,.16)],14,(0,0,1.85),1,ax=X90);b.cyl('straw',[(.95,.012),(1.7,.012)],6,(.0,.12));b.cyl('deck',[(.78,.12),(1.0,.14),(1.0,.12)],12,(0,.12));gable(b,-.95,.95,-.55,.55,2.35,.5,.25,.15,raft=False);b.done()
    b=B('wood_pile');r=R0(2)
    for j in range(5):
        for i in range(9-j%2):b.cyl('bark',[(-.24,.066),(.24,.066)],8,(-.58+.145*i+.07*(j%2),0,.07+.125*j),2,ax=Matrix(((1,0,0),(0,0,1),(0,-1,0))))
    b.done()
    b=B('sake') # 짚으로 감싼 술통 더미
    for x,z in((-.62,0),(0,0),(.62,0),(-.31,.60),(.31,.60),(0,1.2)):b.cyl('straw',[(z+.0,.24),(z+.08,.30),(z+.52,.30),(z+.6,.24),(z+.6,.01)],18,(x,0),2);b.box('white',(x,-.295,z+.30),(.30,.03,.30),1);b.box('flower',(x,-.312,z+.30),(.16,.01,.16),1)
    b.done()
    b=B('boat') # 강배
    n=14;L=6.4;P=[]
    for i in range(n+1):t=2*i/n-1;w=.72*(1-abs(t)**3)+.08;h=.18+.55*abs(t)**3;P.append([(t*L/2,-w,h+.42),(t*L/2,-w*.7,h),(t*L/2,w*.7,h),(t*L/2,w,h+.42)])
    for i in range(n):
        for k in range(3):
            q=[P[i][k],P[i+1][k],P[i+1][k+1],P[i][k+1]];uv=[(i*.45,k*.5),(i*.45+.45,k*.5),(i*.45+.45,k*.5+.5),(i*.45,k*.5+.5)];b.quad('deck',q,uv);b.quad('plank',q[::-1],uv[::-1])
        for k in(0,3):b.beam('wood',P[i][k],P[i+1][k],.06,.07)
    for x in(-1.6,0,1.6):b.box('deck',(x,0,.52),(.3,1.25,.04),1)
    for i in range(7):
        a=pi*i/6;c=pi*(i+1)/6
        if i<6:b.quad('straw',[(-1.1,-.72*cos(a),.6+.85*sin(a)),(1.1,-.72*cos(a),.6+.85*sin(a)),(1.1,-.72*cos(c),.6+.85*sin(c)),(-1.1,-.72*cos(c),.6+.85*sin(c))],[(0,i*.3),(2.2,i*.3),(2.2,i*.3+.3),(0,i*.3+.3)],True)
    b.box('wood',(2.75,0,1.25),(.05,.05,1.2),1);b.empty('LAMP_0',(2.75,0,1.62));b.done()
    b=B('tower') # 화재 망루
    H=11.5;P=lambda s,t,z:(s*(1.35-.055*z),t*(1.35-.055*z),z)
    for s in(-1,1):
        for t in(-1,1):b.beam('wood',P(s,t,0),P(s,t,H+2.2),.2,.2);b.box('stone',(s*1.35,t*1.35,.08),(.5,.5,.16),1)
    for z in(2.3,4.6,6.9,9.2):
        for s in(-1,1):b.beam('wood',P(-1,s,z),P(1,s,z),.12,.14);b.beam('wood',P(s,-1,z),P(s,1,z),.12,.14);b.beam('wood',P(-1,s,z-2.2),P(1,s,z),.07,.09);b.beam('wood',P(s,-1,z),P(s,1,z-2.2),.07,.09)
    for k in range(34):b.box('wood',(0,-(1.35-.055*(k*.34+.3))-.05,k*.34+.3),(.52,.05,.05),1)
    for s in(-1,1):b.beam('wood',(s*.27,-1.42,0),(s*.27,-.78,H+.1),.06,.07)
    b.box('deck',(0,0,H),(2.7,2.7,.12),1);[b.box('wood',(0,s*1.28,H+zz),(2.6,.07,.08),1) for s in(1,) for zz in(.45,.85)];[b.box('wood',(s*1.28,0,H+zz),(.07,2.6,.08),1) for s in(-1,1) for zz in(.45,.85)]
    hip(b,-.95,.95,-.95,.95,H+2.3,.9,.75,raft=False,topw=.01,rg=False);b.box('wood',(0,0,H+2.15),(1.9,.12,.12),1);b.cyl('metal',[(H+1.30,.21),(H+1.34,.23),(H+1.62,.17),(H+1.82,.12),(H+1.86,.02)],16);b.cyl('metal',[(H+1.85,.012),(H+2.15,.012)],6);b.empty('LAMP_0',(.7,.7,H+1.75));b.empty('BELL',(0,0,H+1.5));b.done()
    b=B('drying') # 지붕 위 빨래터
    for x in(-1,1):
        for y in(-1,1):b.box('wood',(x*1.5,y*1.0,.2),(.1,.1,1.5),1);b.box('wood',(x*1.5,y*1.0,1.6),(.08,.08,1.4),1)
    b.box('deck',(0,0,.95),(3.3,2.3,.08),1);[b.cyl('bamboo',[(-1.7,.02),(1.7,.02)],7,(0,y,2.25),1,ax=X90) for y in(-1,1)];[b.box('wood',(s*1.5,0,1.45),(.05,2.0,.06),1) for s in(-1,1)]
    for k,c in enumerate(['cl_w','noren_a','cl_f','cl_w']):b.quad(c,[(-1.35+k*.7,1.02,1.2+.1*(k%2)),(-.75+k*.7,1.06,1.2+.1*(k%2)),(-.75+k*.7,1.0,2.26),(-1.35+k*.7,1.0,2.26)],[(0,0),(1,0),(1,1),(0,1)],True)
    b.done()
    b=B('pole') # 지붕 사이 대나무 다리 (길이 1, x축)
    for y in(-.07,.07):b.cyl('bamboo',[(-.5,.06),(.5,.055)],8,(0,y,0),1,ax=X90)
    b.done()
    b=B('board') # 널다리 (길이 1)
    b.box('deck',(0,0,0),(1,.55,.07),1);b.done()
    b=B('hokora') # 작은 사당
    b.box('stone',(0,0,.25),(1.1,1.1,.5),1);b.box('vermil',(0,.1,.95),(.7,.6,.9),1);b.box('dark',(0,-.21,.95),(.42,.02,.6),1);gable(b,-.42,.42,-.35,.45,1.42,.6,.3,.16,raft=False)
    for s in(-1,1):b.cyl('white',[(.5,.09),(.66,.07),(.78,.075),(.86,.03)],8,(s*.42,-.42));b.cyl('white',[(.84,.02),(.92,.004)],4,(s*.42,-.45))
    b.done()
    b=B('jizo') # 지장보살
    b.box('stone',(0,0,.15),(.5,.45,.3),1);b.cyl('stone',[(.3,.17),(.5,.19),(.78,.13),(.84,.07),(.86,.10),(.96,.125),(1.06,.09),(1.10,.01)],16);b.cyl('noren_b',[(.62,.19),(.80,.145),(.83,.09)],16);b.done()
    b=B('board_notice')
    for s in(-1,1):b.box('wood',(s*.95,0,1.1),(.1,.1,2.2),1)
    b.box('deck',(0,0,1.35),(1.9,.05,1.0),1);gable(b,-1.05,1.05,-.18,.18,2.05,.5,.18,.06,raft=False)
    for k in range(4):b.box('paper_dark',(-.66+.44*k,-.035,1.38+.05*(k%2)),(.34,.01,.62),1)
    b.done()
    b=B('scaffold') # 대나무 비계
    for x in(-1.8,0,1.8):
        for y in(0,-1.1):b.cyl('bamboo',[(0,.045),(5.4,.04)],8,(x,y))
    for z in(1.9,3.8):
        b.box('deck',(0,-.55,z),(3.9,1.0,.05),1);[b.cyl('bamboo',[(-2.0,.035),(2.0,.035)],7,(0,y,z+.95 if y else z-.06),1,ax=X90) for y in(0,-1.1)]
    b.beam('bamboo',(-1.8,-1.12,0),(1.8,-1.12,3.7),.05,.05);b.done()
    b=B('basket') # 숨는 큰 고리짝
    b.box('straw',(0,0,.42),(1.15,.8,.8),2);b.box('straw',(0,0,.86),(1.22,.87,.14),2);[b.box('wood',(s*.35,0,.46),(.05,.84,.92),1) for s in(-1,1)];b.done()
    b=B('keg') # 화약통
    b.cyl('vermil',[(0,.24),(.3,.29),(.62,.25),(.62,.01)],16,sc=1);[b.cyl('metal',[(z-.02,.285),(z-.02,.295),(z+.02,.295),(z+.02,.285)],16) for z in(.14,.48)];b.box('white',(0,-.285,.32),(.2,.02,.2),1);b.done()
    b=B('hang') # 매달린 통나무 짐
    for k in range(5):b.cyl('bark',[(-1.0,.13),(1.0,.12)],9,(0,-.26+.26*(k%3)+.13*(k//3),.0+.23*(k//3)),2,ax=X90)
    for x in(-.6,.6):b.cyl('straw',[(-.18,.36),(-.12,.38)],10,(x,0,.08),2,ax=X90)
    b.done()
    b=B('pot');b.cyl('stone',[(0,.10),(.12,.17),(.26,.17),(.28,.14),(.24,.13)],12);b.done()
    b=B('cat') # 고양이 (앉은 자세)
    b.cyl('white',[(0,.10),(.05,.125),(.16,.10),(.26,.065),(.30,.055)],12);b.cyl('white',[(.28,.03),(.31,.062),(.36,.070),(.41,.055),(.435,.01)],12,(0,-.035))
    for s in(-1,1):b.beam('white',(s*.036,-.035,.40),(s*.045,-.035,.465),.036,.020);b.cyl('white',[(0,.030),(.03,.030),(.16,.022)],8,(s*.045,-.085));b.box('gold',(s*.026,-.101,.365),(.013,.006,.013),1)
    for k in range(9):a=.5+k*.28;b.beam('white',(.12*sin(a)+.02,.10+.09*cos(a)*.6,.03+.004*k),(.12*sin(a+.28)+.02,.10+.09*cos(a+.28)*.6,.034+.004*k),.036,.034)
    b.done()
    b=B('grass');r=R0(4)
    for k in range(46):
        x,y=r.normal(size=2)*.22;h=r.uniform(.22,.55);a=r.rand()*6.28;w=.012;dx,dy=cos(a),sin(a);l=r.uniform(.08,.22);px,py=-dy*w,dx*w
        b.quad('leaf',[(x-px,y-py,0),(x+px,y+py,0),(x+px*.7+dx*l*.4,y+py*.7+dy*l*.4,h*.62),(x-px*.7+dx*l*.4,y-py*.7+dy*l*.4,h*.62)],[(.45,.45),(.47,.45),(.47,.47),(.45,.47)],True);b.quad('leaf',[(x-px*.7+dx*l*.4,y-py*.7+dy*l*.4,h*.62),(x+px*.7+dx*l*.4,y+py*.7+dy*l*.4,h*.62),(x+dx*l,y+dy*l,h)],[(.45,.45),(.47,.45),(.46,.47)],True)
    b.done()
    b=B('bush');r=R0(6)
    for k in range(34):
        n_=Vector(r.normal(size=3)).normalized();n_.z=abs(n_.z);a=n_.orthogonal().normalized();c=n_.cross(a);p=Vector((n_.x*.42,n_.y*.42,.32+n_.z*.30));s=r.uniform(.26,.42);b.quad('leaf',[p-a*s-c*s,p+a*s-c*s,p+a*s+c*s,p-a*s+c*s],[(0,0),(1,0),(1,1),(0,1)],True)
    b.done()
    b=B('bamboos');r=R0(7)
    for k in range(9):
        x,y=r.uniform(-1.1,1.1),r.uniform(-.8,.8);h=r.uniform(6,8.5);lx,ly=r.normal(size=2)*.5;pr=[(h*t/8,.045*(1-.5*t/8)) for t in range(9)];d=b.m('bamboo');b0=len(d[0]);b.cyl('bamboo',pr,7,(x,y),1)
        for i in range(b0,len(d[0])):q=d[0][i];t=q[2]/h;d[0][i]=(q[0]+lx*t*t,q[1]+ly*t*t,q[2])
        for q in range(9):
            t=r.uniform(.45,1.);p=Vector((x+lx*t*t,y+ly*t*t,h*t))+Vector(r.normal(size=3))*.28;n_=Vector(r.normal(size=3)).normalized();a=n_.orthogonal().normalized();c=n_.cross(a);s=r.uniform(.4,.65);b.quad('leaf',[p-a*s-c*s,p+a*s-c*s,p+a*s+c*s,p-a*s+c*s],[(0,0),(1,0),(1,1),(0,1)],True)
    b.done()
    b=B('grave') # 도장 터의 작은 비석
    b.box('stone',(0,0,.12),(.8,.8,.24),1);b.box('stone',(0,0,.32),(.55,.55,.18),1);b.box('stone',(0,0,.80),(.28,.28,.80),1);b.cyl('bamboo',[(.24,.03),(.5,.035)],8,(.3,-.3));b.done()
MC.update(solid_a=(.06,.10,.24),solid_b=(.35,.05,.04),solid_c=(.16,.2,.13),cl_w=(.8,.78,.73),cl_f=(.75,.3,.24),flower=(.75,.20,.16),leaf=(.13,.2,.06))
ALL={'props3':props3,'shop_lamp':lambda:shop('shop_lamp','lamp'),'shop_soba':lambda:shop('shop_soba','soba'),'shop_cloth':lambda:shop('shop_cloth','cloth'),'shop_sake':lambda:shop('shop_sake','sake'),'machiya_a':lambda:machiya('machiya_a',5.7,11,2.75,4.75,0,1,0b0010011),'machiya_b':lambda:machiya('machiya_b',7.6,11,2.85,5.6,1,5,0b00110101),'machiya_c':lambda:machiya('machiya_c',5.7,11,2.75,5.5,2,3,0b0100110),'machiya_d':lambda:machiya('machiya_d',9.5,11,2.85,4.9,3,8,0b010001011),'machiya_e':lambda:machiya('machiya_e',7.6,11,2.75,5.9,4,12,0b01101001),'machiya_f':lambda:machiya('machiya_f',7.6,11,2.75,4.8,0,21,0b00000000),'kura':kura,'wall':wallseg,'gate':gate,'pagoda':pagoda,'hall':hall,'torii':torii,'props':props,'bridge':bridge,'sakura_a':lambda:tree('sakura_a','sakura',2,7.5),'sakura_b':lambda:tree('sakura_b','sakura',9,6),'pine_a':lambda:tree('pine_a','pine',4,8),'willow_a':lambda:tree('willow_a','willow',5,7)}
if __name__=='__main__':
    want=[a for a in sys.argv[1:] if a in ALL] or list(ALL)
    if PREV:
        bpy.ops.wm.read_factory_settings(use_empty=True);x=0
        for w in want:ALL[w]()
        k=[float(v) for v in sys.argv[sys.argv.index('-cam')+1].split(',')];render('/tmp/b.jpg',k[:3],k[3:6],(1000,750),24,k[6] if len(k)>6 else 35)
    else:
        for w in want:bpy.ops.wm.read_factory_settings(use_empty=True);ALL[w]()
