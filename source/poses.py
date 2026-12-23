"""직접 만든 동작: 기존 자세에서 팔다리 방향을 지정해 키를 만들고 보간한다. x=오른쪽 y=앞 z=위"""
import bpy,pickle,numpy as np,sys
from mathutils import Quaternion as Q,Vector as V
D=pickle.load(open('/home/claude/w/clips.pkl','rb'));C=D['clips'];N=list(D['rest'])
def par(n):
    if n in('root','Root'):return None
    if n=='pelvis':return [x for x in N if x.lower()=='root'][0] if any(x.lower()=='root' for x in N) else None
    s=n[-2:]
    m={'spine_01':'pelvis','spine_02':'spine_01','spine_03':'spine_02','neck_01':'spine_03','Head':'neck_01'}
    if n in m:return m[n]
    b=n[:-2]
    m={'clavicle':'spine_03','upperarm':'clavicle'+s,'lowerarm':'upperarm'+s,'hand':'lowerarm'+s,'thigh':'pelvis','calf':'thigh'+s,'foot':'calf'+s,'ball':'foot'+s}
    if b in m:return m[b]
    for f in('index','middle','ring','pinky','thumb'):
        if b.startswith(f):
            k=b.split('_')[1];return 'hand'+s if k=='01' else f'{f}_{int(k)-1:02d}{s}'
    return 'ball'+s if 'ball' in b else 'Head' if 'ead' in b else None
PAR={n:par(n) for n in N}
def desc(b):
    o=[b];ch=True
    while ch:
        ch=False
        for n in N:
            if n not in o and PAR[n] in o:o.append(n);ch=True
    return o
DE={n:desc(n) for n in N}
NX={'thigh':'calf','calf':'foot','foot':'ball','upperarm':'lowerarm','lowerarm':'hand','hand':'middle_01'}
def rotp(fr,b,q,piv=None):
    p=V(fr[b][1]) if piv is None else V(piv)
    for n in DE[b]:
        a,h=fr[n];fr[n]=(np.array(q@Q(a)),np.array(p+q@(V(h)-p)))
def eul(p,r,y):
    return Q((0,0,1),np.radians(-y))@Q((1,0,0),np.radians(-p))@Q((0,1,0),np.radians(r))
def pose(base,f=0,root=(0,0,0),pel=(0,0,0),sp=(0,0,0),hd=(0,0,0),**d):
    """root=(앞숙임,오른쪽기울임,오른쪽회전) sp=허리 hd=머리; ual=왼팔 위, lal=왼팔 아래, ulr.. """
    F=C[base] if isinstance(base,str) else [base];fr={k:(np.array(a),np.array(h)) for k,(a,h) in F[min(f,len(F)-1)].items()}
    if any(sp):
        q=eul(*[x/3 for x in sp])
        for b in('spine_01','spine_02','spine_03'):rotp(fr,b,q)
    if any(hd):rotp(fr,'neck_01',eul(*hd))
    K={'ua':'upperarm','la':'lowerarm','th':'thigh','ca':'calf','ft':'foot','ha':'hand','cl':'clavicle'}
    for k in('th','ca','ft','ua','la','ha'):
        for s in 'lr':
            v=d.get(k+s)
            if v is None:continue
            b=K[k]+'_'+s;c=NX[K[k]]+'_'+s;cur=V(fr[c][1])-V(fr[b][1]);rotp(fr,b,cur.rotation_difference(V(v)))
    for s in 'lr':
        v=d.get('grip'+s)
        if v is not None:
            cur=V(fr['index_01_'+s][1])-V(fr['pinky_01_'+s][1]);rotp(fr,'hand_'+s,cur.rotation_difference(V(v)))
    if any(root):rotp(fr,'pelvis',eul(*root))
    if any(pel):
        for n in DE['pelvis']:fr[n]=(fr[n][0],fr[n][1]+np.array(pel))
    return fr
def clip(name,keys,ease=True):
    """keys=[(프레임,자세)]"""
    o=[]
    for (t0,a),(t1,b) in zip(keys,keys[1:]):
        for t in range(t0,t1):
            k=(t-t0)/(t1-t0);e=ease if isinstance(ease,bool) else ease
            k=k*k*(3-2*k) if e else k;fr={}
            for n in N:
                q0=Q(a[n][0]);q1=Q(b[n][0])
                if q0.dot(q1)<0:q1.negate()
                fr[n]=(np.array(q0.slerp(q1,k)),a[n][1]*(1-k)+b[n][1]*k)
            o.append(fr)
    o.append(keys[-1][1]);C[name]=o
def layer(name,src,fn):C[name]=[fn(src,i,i/len(C[src])) for i in range(len(C[src]))]
S=lambda t:np.sin(2*np.pi*t)
NJ='NinjaJump_Idle_Loop';ID='Idle_Loop';SW='Sword_Idle'
# ── 파쿠르
def hang(sw=0,l=0,r=0,leg=0):return pose(NJ,0,root=(-4,sw,0),ual=(-.28,.30,1-.25*l),lal=(.06,.12+.2*l,1),uar=(.28,.30,1-.25*r),lar=(-.06,.12+.2*r,1),thl=(-.1,.28+leg,-1),cal=(0,-.38,-1),thr=(.1,.20-leg,-1),car=(0,-.5,-1),hd=(-14,0,0))
clip('Hang_Loop',[(0,hang(1.2)),(30,hang(-1.2,leg=.08)),(60,hang(1.2))])
clip('Shimmy_L_Loop',[(0,hang(0)),(6,hang(9,l=.9,leg=.15)),(12,hang(-3)),(18,hang(-7,r=.9,leg=-.12)),(24,hang(0))])
clip('Shimmy_R_Loop',[(0,hang(0)),(6,hang(-9,r=.9,leg=-.15)),(12,hang(3)),(18,hang(7,l=.9,leg=.12)),(24,hang(0))])
def wu(a):
    h=.5+.5*a;g=1-h
    return pose(NJ,0,root=(-10,3*(a),0),ual=(-.25,.45,-.3+1.3*h),lal=(0,.55,.2+.8*h),uar=(.25,.45,-.3+1.3*g),lar=(0,.55,.2+.8*g),thr=(.12,.25+.75*h,-1+1.0*h),car=(0,-.15+.1*h,-1),thl=(-.12,.25+.75*g,-1+1.0*g),cal=(0,-.15+.1*g,-1),hd=(-22,0,0))
clip('WallUp_Loop',[(0,wu(1)),(5,wu(-1)),(10,wu(1))])
layer('WallRun_R_Loop','Sprint_Loop',lambda s,i,t:pose(s,i,root=(4,-20,0),uar=(.95,.15,.35),lar=(.8,.5,.5),hd=(0,10,-12)))
layer('WallRun_L_Loop','Sprint_Loop',lambda s,i,t:pose(s,i,root=(4,20,0),ual=(-.95,.15,.35),lal=(-.8,.5,.5),hd=(0,-10,12)))
A0=pose('Sprint_Loop',4);A1=pose(NJ,0,root=(38,0,0),pel=(0,0,.12),ual=(-.22,.35,-1),lal=(.0,.45,-1),uar=(.22,.35,-1),lar=(0,.45,-1),thl=(-.18,.45,-1),cal=(0,-.9,-.5),thr=(.18,.15,-1),car=(0,-1,-.3))
A2=pose(NJ,0,root=(48,0,0),pel=(0,0,.22),ual=(-.2,-.35,-1),lal=(0,-.15,-1),uar=(.2,-.35,-1),lar=(0,-.15,-1),thl=(-.26,1,.0),cal=(0,-.4,-1),thr=(.26,1,.0),car=(0,-.4,-1),hd=(-30,0,0));A3=pose('Sprint_Loop',10,root=(4,0,0))
clip('Vault',[(0,A0),(4,A1),(9,A2),(14,A3)])
B1=pose(NJ,0,root=(12,-46,0),pel=(0,0,.15),ual=(-.35,.1,-1),lal=(-.1,.1,-1),uar=(1,.1,.4),lar=(.8,.5,.4),thl=(.25,.6,-.7),cal=(.3,.2,-1),thr=(.5,.8,-.2),car=(.4,.2,-.8))
clip('Vault_Side',[(0,A0),(6,B1),(9,B1),(14,A3)])
def leap(w):return pose(NJ,0,root=(14+3*w,0,0),ual=(-1,-.35,.45+.15*w),lal=(-.8,.1,.8),uar=(1,-.45,.25-.15*w),lar=(.9,-.1,.5),thr=(.12,1,.10+.1*w),car=(0,.15,-1),thl=(-.12,-.75,-.75),cal=(0,-1,-.15),hd=(-12,0,0))
clip('Leap_Loop',[(0,leap(0)),(12,leap(1)),(24,leap(0))])
clip('Leap_Start',[(0,pose('Sprint_Loop',6,root=(10,0,0),pel=(0,0,-.12))),(6,leap(0)),(8,leap(0))])
d0=pose(ID,0,ual=(-1,.1,.25),lal=(-1,.2,.35),uar=(1,.1,.25),lar=(1,.2,.35));d1=pose(ID,0,root=(60,0,0),ual=(-1,.1,.1),lal=(-1,.1,.1),uar=(1,.1,.1),lar=(1,.1,.1),thl=(-.05,-.1,-1),thr=(.05,-.1,-1));d2=pose(ID,0,root=(150,0,0),ual=(-1,-.1,.1),lal=(-1,.1,.1),uar=(1,-.1,.1),lar=(1,.1,.1),thl=(-.06,.12,-1),thr=(.06,.05,-1));d3=pose(ID,0,root=(265,0,0),ual=(-1,.3,.2),lal=(-.7,.6,.3),uar=(1,.3,.2),lar=(.7,.6,.3),thl=(-.1,.5,-1),thr=(.1,.6,-1))
clip('Dive',[(0,d0),(8,d1),(20,d2),(30,d3)])
def grp(w):return pose(NJ,0,root=(22,8*w,0),uar=(.10,.55,1),lar=(-.02,.5,1),ual=(-.7,-.5,-.5),lal=(-.6,-.1,-.8),thr=(.1,.65,-.7),car=(0,-.5,-1),thl=(-.1,-.35,-1),cal=(0,-.9,-.5),hd=(-24,0,0))
clip('Grapple_Loop',[(0,grp(-1)),(10,grp(1)),(20,grp(-1))])
def zp(w):return pose(NJ,0,root=(-14,5*w,0),uar=(.12,.12,1),lar=(-.05,.0,1),ual=(-.12,.12,1),lal=(.05,.0,1),thr=(.06,.75+.1*w,-.7),car=(0,.05,-1),thl=(-.06,.55-.1*w,-.8),cal=(0,-.15,-1))
clip('Zip_Loop',[(0,zp(-1)),(14,zp(1)),(28,zp(-1))])
layer('Balance_Loop','Walk_Loop',lambda s,i,t:pose(s,i,root=(0,4*S(t),0),ual=(-1,.05,.10+.22*S(t)),lal=(-1,.15,.2),uar=(1,.05,.10-.22*S(t)),lar=(1,.15,.2)))
clip('Hang_Drop',[(0,hang(0)),(8,pose(NJ,0))])
# ── 검술
g=lambda **k:pose(SW,0,**k)
clip('Slash_Up',[(0,g()),(4,g(root=(14,0,-38),pel=(0,0,-.16),sp=(12,0,-20),uar=(-.35,.2,-.9),lar=(-.7,.35,-.5),gripr=(-.5,-.5,-.7))),(8,g(root=(-4,0,30),pel=(0,.10,.0),sp=(-8,0,26),uar=(.55,.5,.75),lar=(.45,.35,.9),gripr=(.3,-.3,1))),(15,g(root=(-2,0,24),sp=(-4,0,18),uar=(.7,.3,.6),lar=(.5,.2,.8),gripr=(.5,-.6,.7))),(22,g())])
def spin(y,z=-.2):return g(root=(10,-6,y),pel=(0,0,z),sp=(6,0,14),uar=(.95,.4,-.05),lar=(.9,.55,-.05),gripr=(1,.35,0),ual=(-.8,-.3,-.2),lal=(-.5,.4,-.4),thr=(.35,.35,-.9),thl=(-.35,-.35,-.9))
clip('Slash_Spin',[(0,g()),(3,spin(-70)),(6,spin(40)),(9,spin(150)),(12,spin(260)),(15,spin(330,-.12)),(22,pose(g(root=(0,0,360))))],True)
clip('Thrust',[(0,g()),(5,g(root=(6,0,40),pel=(0,-.1,-.12),uar=(.5,-.6,-.5),lar=(.1,.85,.1),gripr=(0,1,.05))),(8,g(root=(16,0,-26),pel=(0,.34,-.26),uar=(.15,1,.12),lar=(.0,1,.05),gripr=(0,1,.0),thr=(.1,.95,-.5),car=(0,-.1,-1),thl=(-.15,-.8,-.7),cal=(0,-.7,-.7),ual=(-.6,-.7,-.2))),(18,g(root=(14,0,-22),pel=(0,.32,-.24),uar=(.15,1,.1),lar=(0,1,.02),gripr=(0,1,0),thr=(.1,.95,-.5),car=(0,-.1,-1),thl=(-.15,-.8,-.7),cal=(0,-.7,-.7),ual=(-.6,-.7,-.2))),(26,g())])
hv=g(root=(-8,0,0),sp=(-14,0,0),uar=(.25,.25,1),lar=(-.15,-.4,.9),gripr=(0,-.8,.4),ual=(-.25,.25,1),lal=(.15,-.4,.9));hs=g(root=(24,0,0),pel=(0,.22,-.24),sp=(18,0,0),uar=(.15,.85,-.45),lar=(-.15,.8,-.5),gripr=(0,.8,-.45),ual=(-.1,.85,-.5),lal=(.2,.8,-.45),thr=(.12,.85,-.6),car=(0,-.1,-1),thl=(-.12,-.6,-.8))
clip('Heavy',[(0,g()),(10,hv),(13,hv),(17,hs),(28,hs),(38,g())])
ir=g(root=(24,0,-26),pel=(0,-.05,-.27),sp=(10,0,-16),hd=(-26,0,26),uar=(-.1,.35,-.8),lar=(-.85,.35,-.1),gripr=(.5,.8,.1),ual=(-.45,-.25,-.9),lal=(-.1,.6,-.6),thr=(.18,.9,-.45),car=(0,-.12,-1),thl=(-.2,-.55,-.85),cal=(0,-.6,-.8))
clip('Iai_Ready_Loop',[(0,ir),(40,pose(ir,0,pel=(0,0,-.012))),(80,ir)])
ie=g(root=(20,0,34),pel=(0,.5,-.30),sp=(4,0,30),hd=(-18,0,-30),uar=(.95,.3,.1),lar=(.95,.15,.12),gripr=(1,-.2,.1),ual=(-.6,-.5,-.6),lal=(-.4,-.2,-.8),thr=(.15,1,-.35),car=(0,-.1,-1),thl=(-.15,-.9,-.55),cal=(0,-.8,-.55))
clip('Iai_Slash',[(0,ir),(4,ie),(30,ie),(44,g())])
sh=pose(ID,0,sp=(6,0,-14),hd=(8,0,0),uar=(.05,.35,-.85),lar=(-.85,.35,-.15),gripr=(.3,.9,.1),ual=(-.45,-.2,-.9),lal=(.0,.6,-.55))
clip('Sheathe',[(0,ie),(12,sh),(34,sh),(46,pose(ID,0))])
ex=C['Thrust'][10]
clip('Exec_Stab',[(0,g(root=(0,0,30),uar=(.5,-.5,-.5),lar=(.1,.8,.1),gripr=(0,1,.05))),(5,ex),(18,ex),(22,pose(ex,0,root=(0,8,12))),(30,g(root=(-6,0,34),uar=(.7,-.4,-.2),lar=(.6,.4,.2),gripr=(.4,.8,.3))),(42,g())])
clip('Exec_Pass',[(0,ir),(5,ie),(26,ie),(40,sh),(56,pose(ID,0))])
clip('Kick',[(0,g()),(6,g(root=(-14,0,0),thr=(.05,.9,.1),car=(0,-.6,-.8))),(9,g(root=(-24,0,0),thr=(.05,1,.05),car=(0,1,.05),ual=(-.8,-.2,.1),uar=(.8,-.2,.1))),(14,g(root=(-20,0,0),thr=(.05,1,-.05),car=(0,1,-.1))),(22,g())])
# ── 창, 활
def spr(y,arm,lean=8,step=0.):return pose(SW,0,root=(lean,0,y),pel=(0,step*.4,-.10-step*.2),sp=(0,0,0),uar=(.35,-.45+arm,-.75+.5*arm),lar=(-.25,.8,.05),gripr=(-.18,1,.03),ual=(-.05,.75,-.55),lal=(.35,.8,-.15),thl=(-.12,.45+step*.5,-.9),cal=(0,-.2,-1),thr=(.2,-.35-step*.5,-.9),car=(0,-.4,-.9))
clip('Spear_Idle_Loop',[(0,spr(34,0)),(30,spr(33,.06,9)),(60,spr(34,0))])
clip('Spear_Thrust',[(0,spr(34,0)),(9,spr(48,-.35,2)),(12,spr(-6,1.35,20,1)),(18,spr(-4,1.3,19,1)),(30,spr(34,0))])
clip('Spear_Sweep',[(0,spr(34,0)),(10,pose(spr(34,.3),0,root=(8,0,80),pel=(0,0,-.2))),(17,pose(spr(34,.3),0,root=(10,0,-90),pel=(0,.1,-.25))),(30,spr(34,0))])
def bw(p,lean=0):return pose(ID,0,root=(lean,0,62),pel=(0,0,-.05),hd=(0,0,-55),ual=(-1,.12,.05),lal=(-1,.10,.06),uar=(.75-.2*p,.35,.05),lar=(-1+.35*p,.35,.12),thl=(-.35,.1,-1),thr=(.35,-.1,-1))
clip('Bow_Aim',[(0,pose(ID,0)),(10,bw(0)),(26,bw(1)),(50,bw(1.02))]);clip('Bow_Shoot',[(0,bw(1)),(3,pose(bw(1),0,uar=(1,-.3,.1),lar=(1,-.2,.2))),(24,bw(0))])
# ── 쓰러짐
f0=pose('Hit_Chest',3)
clip('Death_Back',[(0,f0),(5,pose(NJ,0,root=(-34,8,0),pel=(0,-.25,.05),ual=(-.8,.6,.4),lal=(-.6,.7,.4),uar=(.8,.6,.3),lar=(.7,.7,.2),thl=(-.15,.6,-.8),thr=(.15,.4,-.9))),(12,pose(ID,0,root=(-84,6,10),pel=(0,-.75,-.80),ual=(-1,.1,.5),lal=(-.7,.1,.8),uar=(1,.2,.0),lar=(.9,.1,.5),thl=(-.2,.35,-1),cal=(0,-.4,-1),thr=(.25,.05,-1))),(16,pose(ID,0,root=(-87,3,12),pel=(0,-.85,-.86),ual=(-1,-.05,.3),lal=(-.6,-.05,.8),uar=(1,-.05,.0),lar=(1,-.05,.5),thl=(-.2,.15,-1),cal=(0,-.2,-1),thr=(.3,.0,-1))),(24,pose(ID,0,root=(-88,3,12),pel=(0,-.86,-.87),ual=(-1,-.1,.3),lal=(-.6,-.1,.8),uar=(1,-.1,.0),lar=(1,-.1,.5),thl=(-.2,.05,-1),thr=(.3,-.02,-1)))])
kn=pose(ID,0,root=(6,0,0),pel=(0,0,-.46),thl=(-.14,.12,-1),cal=(0,-1,-.08),ftl=(0,-.8,-.6),thr=(.14,.12,-1),car=(0,-1,-.08),ftr=(0,-.8,-.6),hd=(24,0,0),ual=(-.25,.05,-1),uar=(.25,.05,-1))
clip('Death_Kneel',[(0,f0),(9,pose(kn,0,root=(-8,0,0))),(26,pose(kn,0,root=(8,3,0))),(38,pose(kn,0,root=(74,10,6),pel=(0,.35,-.30),ual=(-.6,.3,.7),uar=(.5,.5,.6))),(48,pose(kn,0,root=(80,8,8),pel=(0,.42,-.34),ual=(-.6,.0,.8),uar=(.6,.0,.7)))])
clip('Death_Spin',[(0,f0),(6,g(root=(6,14,120),pel=(0,0,-.05),ual=(-1,0,.2),uar=(1,0,.3))),(12,g(root=(20,20,215),pel=(.1,0,-.3),ual=(-1,.2,0),uar=(1,0,.2))),(20,pose(ID,0,root=(84,0,250),pel=(.2,-.25,-.84),ual=(-.7,0,.7),lal=(-.2,0,1),uar=(1,-.05,.1),lar=(.8,0,.5),thl=(-.1,.05,-1),thr=(.2,.2,-1),car=(0,-.4,-1))),(26,pose(ID,0,root=(87,0,252),pel=(.2,-.26,-.87),ual=(-.7,0,.7),lal=(-.2,0,1),uar=(1,-.05,.1),lar=(.8,0,.5),thl=(-.1,.02,-1),thr=(.2,.1,-1),car=(0,-.3,-1)))])
kw=pose(kn,0,root=(14,4,0),hd=(12,0,0),uar=(.2,.55,-.8),lar=(-.1,.7,-.7),gripr=(0,-.2,1),thr=(.18,.95,-.15),car=(0,-.15,-1),ftr=(0,.95,-.3))
clip('Kneel_Wounded_Loop',[(0,kw),(28,pose(kw,0,sp=(5,0,0))),(56,kw)])
sz=pose(ID,0,root=(2,0,0),pel=(0,0,-.70),thl=(-.10,1,-.12),cal=(0,-1,-.10),ftl=(0,-1,-.3),thr=(.10,1,-.12),car=(0,-1,-.10),ftr=(0,-1,-.3),ual=(-.22,.18,-1),lal=(.28,.75,-.45),uar=(.22,.18,-1),lar=(-.28,.75,-.45))
clip('Seiza_Loop',[(0,sz),(40,pose(sz,0,sp=(1.5,0,0))),(80,sz)])
clip('Seiza_Work_Loop',[(0,pose(sz,0,sp=(10,0,0),hd=(14,0,0))),(20,pose(sz,0,sp=(12,0,4),hd=(16,0,-4),lar=(-.1,.9,-.2))),(40,pose(sz,0,sp=(10,0,-2),hd=(12,0,3),lal=(.4,.8,-.2))),(60,pose(sz,0,sp=(10,0,0),hd=(14,0,0)))])
clip('Bow',[(0,pose(ID,0)),(14,pose(ID,0,root=(0,0,0),sp=(48,0,0),hd=(12,0,0))),(34,pose(ID,0,sp=(48,0,0),hd=(12,0,0))),(50,pose(ID,0))])
clip('Pray',[(0,pose(ID,0)),(10,pose(ID,0,sp=(16,0,0),hd=(14,0,0),ual=(-.2,.45,-.85),lal=(.35,.55,.75),uar=(.2,.45,-.85),lar=(-.35,.55,.75))),(60,pose(ID,0,sp=(20,0,0),hd=(16,0,0),ual=(-.2,.45,-.85),lal=(.35,.55,.75),uar=(.2,.45,-.85),lar=(-.35,.55,.75))),(74,pose(ID,0))])
clip('Umbrella_Idle_Loop',[(0,pose(ID,0,uar=(.2,.35,-.8),lar=(-.1,.45,.9),gripr=(.0,.0,1))),(38,pose(ID,30,uar=(.2,.35,-.8),lar=(-.1,.45,.9),gripr=(.0,.03,1))),(76,pose(ID,0,uar=(.2,.35,-.8),lar=(-.1,.45,.9),gripr=(0,0,1)))])
# ── v4: 말, 맨손, 물건, 사람들 반응
def rd(b,arm=0.,lean=8):return pose(ID,0,root=(lean+b*3,0,0),pel=(0,0,-.10+b*.02),thl=(-.62,.62,-.62),cal=(-.05,-.30,-1),ftl=(-.1,.9,-.3),thr=(.62,.62,-.62),car=(.05,-.30,-1),ftr=(.1,.9,-.3),ual=(-.20,.55,-.85),lal=(.12,.95,.10+.1*b),uar=(.20,.55,-.85),lar=(-.12,.95,.10+.1*b),hd=(-lean*.6,0,0))
clip('Ride_Loop',[(0,rd(0)),(30,rd(.5)),(60,rd(0))])
clip('Ride_Fast_Loop',[(0,rd(0,lean=30)),(7,rd(2.4,lean=34)),(14,rd(0,lean=30))])
def rs(s,u,f,z,y):
    k={'ua'+s:(u,f,z),'la'+s:(u,f,z*1.1)};q=rd(0,lean=14);return pose(q,0,sp=(6,0,y),**k)
clip('Ride_Slash_R',[(0,rs('r',.55,-.35,.75,30)),(5,rs('r',.8,-.45,.5,46)),(9,rs('r',.95,.55,-.35,-10)),(13,rs('r',.5,.95,-.30,-30)),(24,rd(0))])
clip('Ride_Slash_L',[(0,rs('r',-.2,.55,.8,-30)),(5,rs('r',-.55,.45,.6,-52)),(9,rs('r',-.7,.75,-.45,-46)),(13,rs('r',.3,.9,-.4,-6)),(24,rd(0))])
hu=dict(ual=(-.35,.12,1),lal=(.05,.12,1),uar=(.35,.12,1),lar=(-.05,.12,1))
clip('Lift_Loop',[(0,pose(ID,0,root=(-3,0,0),**hu)),(30,pose(ID,30,root=(-2,0,0),**hu)),(60,pose(ID,0,root=(-3,0,0),**hu))])
clip('Lift_Throw',[(0,pose(ID,0,root=(-3,0,0),**hu)),(7,pose(ID,0,root=(-20,0,0),pel=(0,-.05,-.05),ual=(-.35,-.35,1),lal=(.05,-.5,.8),uar=(.35,-.35,1),lar=(-.05,-.5,.8),thl=(-.1,.35,-1))),(12,pose(ID,0,root=(24,0,0),pel=(0,.12,-.08),ual=(-.2,1,.15),lal=(0,1,-.1),uar=(.2,1,.15),lar=(0,1,-.1),thr=(.1,-.5,-.9),car=(0,-.7,-.8),thl=(-.1,.5,-.9))),(26,pose(ID,0))])
clip('Shove',[(0,pose(ID,0)),(5,pose(ID,0,root=(-6,0,0),ual=(-.3,.3,-.7),lal=(.0,.8,.4),uar=(.3,.3,-.7),lar=(0,.8,.4))),(9,pose(ID,0,root=(20,0,0),pel=(0,.16,-.08),ual=(-.2,1,-.05),lal=(.02,1,.05),uar=(.2,1,-.05),lar=(-.02,1,.05),thl=(-.1,.6,-.85),thr=(.1,-.5,-.9),car=(0,-.75,-.7))),(14,pose(ID,0,root=(16,0,0),pel=(0,.14,-.07),ual=(-.2,1,-.1),lal=(.02,1,0),uar=(.2,1,-.1),lar=(-.02,1,0),thl=(-.1,.6,-.85),thr=(.1,-.5,-.9),car=(0,-.75,-.7))),(24,pose(ID,0))])
clip('Kick_Side',[(0,g()),(6,g(root=(-4,-16,-70),thr=(.35,.75,.15),car=(0,-.3,-.9))),(10,g(root=(-6,-42,-84),thr=(1,.12,.42),car=(1,.05,.35),ftr=(.5,.8,.3),ual=(-.8,.2,-.2),uar=(.5,-.4,-.2))),(15,g(root=(-6,-38,-84),thr=(1,.12,.38),car=(1,.05,.30),ftr=(.5,.8,.3),ual=(-.8,.2,-.2),uar=(.5,-.4,-.2))),(26,g())])
clip('Hands_Up_Loop',[(0,pose(ID,0,root=(-4,0,0),ual=(-.8,.15,.45),lal=(-.15,.1,1),uar=(.8,.15,.45),lar=(.15,.1,1))),(14,pose(ID,10,root=(-6,1,0),ual=(-.8,.18,.50),lal=(-.10,.12,1),uar=(.8,.12,.42),lar=(.18,.1,1))),(28,pose(ID,0,root=(-4,0,0),ual=(-.8,.15,.45),lal=(-.15,.1,1),uar=(.8,.15,.45),lar=(.15,.1,1)))])
cw=dict(pel=(0,-.05,-.52),thl=(-.2,.95,.0),cal=(0,-.45,-1),thr=(.2,.95,.0),car=(0,-.45,-1),ual=(-.55,.45,.55),lal=(.55,.05,.85),uar=(.55,.45,.55),lar=(-.55,.05,.85),hd=(26,0,0))
clip('Cower_Loop',[(0,pose(ID,0,root=(26,0,0),**cw)),(5,pose(ID,0,root=(28,1.4,0),**cw)),(10,pose(ID,0,root=(26,0,0),**cw)),(15,pose(ID,0,root=(27,-1.4,0),**cw)),(20,pose(ID,0,root=(26,0,0),**cw))])
clip('Point_Loop',[(0,pose(ID,0,root=(6,0,-8),uar=(.18,1,.12),lar=(.02,1,.12))),(8,pose(ID,4,root=(9,0,-8),uar=(.14,1,.2),lar=(.0,1,.2))),(16,pose(ID,8,root=(6,0,-8),uar=(.18,1,.12),lar=(.02,1,.12)))])
WK=C['Walk_Loop'];clip_=[pose(WK[i],0,root=(8*np.sin(i/len(WK)*6.283),13*np.sin(i/len(WK)*6.283+1),0),hd=(12,-8*np.sin(i/len(WK)*6.283),0),ual=(-.5,.2+.3*np.sin(i/len(WK)*6.283),-.8)) for i in range(len(WK))];C['Drunk_Loop']=clip_
clip('Counter',[(0,g(root=(6,0,70),pel=(0,0,-.10),uar=(-.3,.6,.1),lar=(-.8,.3,.2),gripr=(-.8,.3,.4))),(4,g(root=(12,0,40),pel=(0,.1,-.18),uar=(.2,.9,.0),lar=(-.4,.9,.0),gripr=(-.3,1,.1))),(9,g(root=(16,0,-60),pel=(0,.25,-.24),uar=(1,.3,.1),lar=(.9,.3,.2),gripr=(1,.1,.1),thr=(.15,-.6,-.8),car=(0,-.7,-.7),thl=(-.1,.75,-.7))),(18,g(root=(14,0,-66),pel=(0,.25,-.22),uar=(1,.1,.1),lar=(1,.1,.2),gripr=(1,-.1,.1),thr=(.15,-.6,-.8),car=(0,-.7,-.7),thl=(-.1,.75,-.7))),(30,g())])
clip('Stab_Down',[(0,g()),(6,g(root=(-8,0,0),ual=(.05,.55,.85),lal=(.25,.3,.9),uar=(.1,.55,.85),lar=(-.1,.3,.9),gripr=(0,1,-.6))),(11,g(root=(34,0,0),pel=(0,.08,-.12),ual=(.05,.8,-.6),lal=(.2,.6,-.9),uar=(.1,.8,-.6),lar=(-.1,.6,-.9),gripr=(0,.9,.5),thl=(-.2,.8,-.6),thr=(.2,-.1,-1),car=(0,-1,-.3))),(20,g(root=(32,0,0),pel=(0,.08,-.11),ual=(.05,.8,-.6),lal=(.2,.6,-.9),uar=(.1,.8,-.6),lar=(-.1,.6,-.9),gripr=(0,.9,.5),thl=(-.2,.8,-.6),thr=(.2,-.1,-1),car=(0,-1,-.3))),(32,g())])
pickle.dump(D,open('/home/claude/w/clips3.pkl','wb'));print(len(C))
if '-s' in sys.argv:
    import cv2
    L=sys.argv[sys.argv.index('-s')+1].split(',');H=170;W=np.full((H*2*len(L),H*9,3),245,np.uint8)
    for r,n in enumerate(L):
        F=C[n]
        for c in range(9):
            fr=F[min(len(F)-1,round(c*(len(F)-1)/8))]
            for vw in(0,1):
                ox=c*H+H//2;oy=r*2*H+vw*H+int(H*.80);p=lambda b:(int(ox+(fr[b][1][1] if vw==0 else fr[b][1][0])*62),int(oy-fr[b][1][2]*62))
                cv2.line(W,(c*H,oy),(c*H+H-4,oy),(200,200,200),1)
                for b in N:
                    q=PAR[b]
                    if q and q.lower()!='root':
                        co=(40,40,220) if b.endswith('_l') else (220,90,30) if b.endswith('_r') else (30,30,30);cv2.line(W,p(q),p(b),co,2,cv2.LINE_AA)
                cv2.circle(W,p('Head'),6,(30,30,30),-1)
        cv2.putText(W,n,(4,r*2*H+14),0,.5,(0,120,0),1,cv2.LINE_AA)
    cv2.imwrite('/tmp/pose.jpg',W)
