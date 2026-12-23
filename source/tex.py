import numpy as np,cv2,os
O='/home/claude/g/art/tex/';rs=np.random.RandomState(1)
def fn(n,beta=2.,sx=1.,sy=1.,lo=0,hi=1e9,seed=None):
    """타일링되는 스펙트럼 잡음. sx,sy가 크면 그 축으로 늘어짐"""
    r=np.random.RandomState(seed) if seed is not None else rs
    f=np.fft.rfft2(r.normal(size=(n,n)));y=np.fft.fftfreq(n)[:,None]*n*sy;x=np.fft.rfftfreq(n)[None]*n*sx;k=np.hypot(x,y);k[0,0]=1
    f*=k**(-beta/2-.0)*((k>=lo)&(k<=hi));f[0,0]=0;o=np.fft.irfft2(f,(n,n));return o/o.std()
U=lambda x:(x-x.min())/(x.max()-x.min())
cl=lambda x:np.clip(x,0,1)
def save(n,alb=None,h=None,rough=None,ns=4.,q=93):
    if alb is not None:cv2.imwrite(O+n+'_a.jpg',(cl(alb)[...,::-1]*255).astype(np.uint8),[1,q])
    if h is not None:
        dx=(np.roll(h,-1,1)-np.roll(h,1,1))*ns;dy=(np.roll(h,-1,0)-np.roll(h,1,0))*ns;l=1/np.sqrt(dx*dx+dy*dy+1);N=np.stack([-dx*l,dy*l,l],2)*.5+.5
        cv2.imwrite(O+n+'_n.png',(N[...,::-1]*255).astype(np.uint8))
    if rough is not None:cv2.imwrite(O+n+'_r.jpg',(cl(rough)*255).astype(np.uint8),[1,90])
C=lambda c,s:np.array(c)[None,None]*s[...,None]
mix=lambda a,b,t:a*(1-t[...,None])+b*t[...,None]
n=1024;Y,X=np.mgrid[0:n,0:n]/n
# 나무 (결은 세로)
def wood(name,c1,c2,seed,pl=0,rg=.72):
    g=fn(n,1.6,1,14,seed=seed);f=fn(n,.9,1,30,30,seed=seed+1);w=fn(n,2.6,1,3,seed=seed+2);ring=np.sin((X*18+w*.35)*6.283)*.5+.5
    # X주기 유지
    h=.35*U(g)+.35*ring**2+.3*U(f);alb=mix(C(c1,np.ones((n,n))),C(c2,np.ones((n,n))),cl(h*1.1))*(1+.10*fn(n,2.4,seed=seed+3))[...,None]
    H=h*.35+.12*U(f);rr=rg+.12*(1-h)
    if pl:
        k=np.floor(X*pl);s=np.random.RandomState(seed).rand(pl)[k.astype(int)%pl];alb*=(.72+.5*s)[...,None];e=np.minimum((X*pl)%1,1-(X*pl)%1)/pl*n;gap=cl(1-e/4);H-=gap*1.5;alb*=(1-.85*gap)[...,None]
    save(name,alb,H,rr,3)
wood('wood',(.085,.055,.04),(.24,.165,.115),10);wood('plank',(.05,.04,.036),(.17,.13,.105),20,6,.8);wood('deck',(.16,.125,.095),(.36,.29,.22),30,5,.6)
# 회벽
h=.6*fn(n,2.4,seed=40)+.4*fn(n,1.,seed=41);st=U(fn(n,2.6,1,.22,seed=42));save('plaster',C((.63,.58,.49),1+.05*fn(n,2.2,seed=43))*(1-.35*st**3)[...,None],U(h)*.5,.88+.05*h,2.5)
save('white',C((.80,.78,.73),1+.025*fn(n,2.4,seed=44))*(1-.25*st**4)[...,None],U(h)*.3,.8+.04*h,2)
save('earth',C((.52,.40,.26),1+.10*fn(n,1.8,seed=45)),U(.5*fn(n,1.4,seed=46)+h)*.8,.95+0*h,3)
# 기와
t=fn(n,1.8,seed=50);t2=fn(n,2.8,seed=51);l=cl((fn(n,2.,seed=52)-1.1)*1.2);save('kawara',mix(C((.17,.18,.20),1+.14*t+.12*t2),C((.22,.24,.17),1+.1*t),l*.6),U(t)*.35,.42+.10*t+.3*l,2)
# 판석길 (젖은 돌)
def stones(name,N,rows,base,seed,ro,wet,jit=.0,big=2048):
    r=np.random.RandomState(seed);H=np.zeros((N,N));I=np.zeros((N,N));e=np.zeros((N,N));y=0;hs=r.uniform(.8,1.2,rows);hs=np.round(np.cumsum(hs)/hs.sum()*N).astype(int);y0=0;k=0;yy,xx=np.mgrid[0:N,0:N]
    for y1 in hs:
        m=r.randint(3,6);ws=r.uniform(.7,1.3,m);ws=np.round(np.cumsum(ws)/ws.sum()*N).astype(int);off=r.randint(0,N);x0=0
        for x1 in ws:
            cols=(np.arange(x0,x1)+off)%N;a=np.minimum(np.arange(y1-y0),np.arange(y1-y0)[::-1])[:,None];b=np.minimum(np.arange(x1-x0),np.arange(x1-x0)[::-1])[None]
            R=22;d=np.minimum(a,b).astype(float);co=(a<R)&(b<R);d=np.where(co,R-np.hypot(R-a,R-b),d);e[y0:y1][:,cols]=d;I[y0:y1][:,cols]=r.rand();tl=r.uniform(-1,1,2);H[y0:y1][:,cols]=r.uniform(0,.16)+(tl[0]*np.linspace(-1,1,y1-y0)[:,None]+tl[1]*np.linspace(-1,1,x1-x0)[None])*.05;x0=x1
        y0=y1
    j=2.5*fn(N,2,lo=20,hi=200,seed=seed+1);d=e+j;top=cl((d-3)/12);top=top*top*(3-2*top);n1=fn(N,1.7,lo=6,seed=seed+2);n2=fn(N,2.6,seed=seed+3)
    H=top*(1+H+.05*n1)+.05*n2*top;alb=C(base,(.72+.5*I)*(1+.11*n1+.07*n2));alb=mix(C((.05,.045,.035),1+.2*n1),alb,top);pud=cl((n2-.35)*.9);R_=ro+.06*n1+.22*(1-top);R_=R_*(1-wet*pud)+.07*wet*pud
    save(name,alb*(1-.25*wet*pud)[...,None],H*2.2,R_,1.6*N/1024*.5+.8);return
stones('paving',2048,9,(.30,.30,.31),60,.42,.8);stones('ishigaki',1024,6,(.33,.32,.30),70,.85,0)
# 흙길·자갈
a=fn(n,1.2,lo=30,seed=80);b=fn(n,2.6,seed=81);save('dirt',C((.23,.19,.145),1+.16*a+.10*b),U(a+.6*b)*1.1,cl(.80-.35*cl(b-.6)),2.6)
a=fn(n,.3,lo=60,hi=170,seed=82);save('gravel',C((.40,.39,.37),1+.22*a),U(a)*1.6,.85+0*a,3)
a=fn(n,1.5,lo=10,seed=83);save('moss',C((.075,.105,.04),1+.35*a),U(a)*1.4,.95+0*a,3)
# 천
wv=(np.sin(X*6.283*128)*np.sin(Y*6.283*128));c=fn(n,1.4,seed=90);save('cloth',C((.86,.86,.86),1+.05*c+.07*wv),.5+.18*wv+.10*c,.86+.05*wv,2.2)
# 창호지, 종이
f=np.zeros((n,n),np.float32);r=np.random.RandomState(5)
for _ in range(900):
    x,y=r.randint(0,n,2);an=r.rand()*6.28;L=r.randint(15,60);cv2.line(f,(x,y),(int(x+L*np.cos(an)),int(y+L*np.sin(an))),float(r.uniform(.2,1)),1,cv2.LINE_AA)
save('paper',C((.93,.87,.74),1-.12*f+.04*fn(n,2.2,seed=91)),None,.9+0*f)
# 삿갓·짚
k=(Y*40)%1;s=np.sin((X*160+np.floor(Y*40)*.5)*6.283)*.5+.5;save('straw',C((.52,.40,.22),(.6+.3*s+.25*np.sin(k*3.14))*(1+.08*fn(n,1.4,seed=92))),.5*np.sin(k*3.1416)+.3*s,.8+0*k,3)
wood('bamboo',(.30,.235,.12),(.50,.41,.23),95,0,.55)
# 나무껍질
g=fn(n,1.5,3,.7,seed=97);save('bark',C((.13,.10,.085),1+.25*g),U(np.abs(g))*2,.92+0*g,3)
# 잎 카드
def card(name,cols,shape,cnt,seed,sz):
    r=np.random.RandomState(seed);N=1024;im=np.zeros((N,N,4),np.float32);im[...,:3]=np.array(cols[0])[::-1]
    cen=[(N/2+np.cos(q)*N*.36*r.rand()**.5,N/2+np.sin(q)*N*.36*r.rand()**.5) for q in r.rand(17)*6.283]
    for i in range(cnt):
        if shape=='sakura':
            c_=cen[r.randint(17)];x,y=c_[0]+r.normal()*52,c_[1]+r.normal()*42;x,y=np.clip([x,y],30,N-30)
        else:
            an=r.rand()*6.283;rd=N*.44*r.rand()**.6;x,y=N/2+np.cos(an)*rd,N/2+np.sin(an)*rd
        s=sz*r.uniform(.7,1.3);sh=.55+.45*i/cnt;col=np.array(cols[r.randint(len(cols))])*sh*r.uniform(.85,1.1)
        m=np.zeros((N,N),np.uint8);a0=r.rand()*6.28
        if shape=='sakura':
            for q in range(5):
                a=a0+q*1.2566;cv2.ellipse(m,(int(x+np.cos(a)*s*.55),int(y+np.sin(a)*s*.55)),(int(s*.55),int(s*.40)),np.degrees(a),0,360,255,-1,cv2.LINE_AA)
        elif shape=='needle':
            for q in range(26):
                a=a0+q*.242+r.normal()*.05;cv2.line(m,(int(x),int(y)),(int(x+np.cos(a)*s),int(y+np.sin(a)*s)),255,2,cv2.LINE_AA)
        else:cv2.ellipse(m,(int(x),int(y)),(int(s),int(s*.42)),np.degrees(a0),0,360,255,-1,cv2.LINE_AA)
        x0,x1,y0,y1=[int(np.clip(v,0,N)) for v in(x-s*1.3,x+s*1.3,y-s*1.3,y+s*1.3)];A=(m[y0:y1,x0:x1]/255.)[...,None];im[y0:y1,x0:x1,:3]=im[y0:y1,x0:x1,:3]*(1-A)+np.array(col)[::-1]*A
        if shape=='sakura':cv2.circle(im[...,:3].view(),(int(x),int(y)),int(s*.14),(float(col[2]*.6),float(col[1]*.45),float(col[0]*.8)),-1,cv2.LINE_AA) if False else None
        im[y0:y1,x0:x1,3:]=np.maximum(im[y0:y1,x0:x1,3:],A)
    cv2.imwrite(O+name+'.png',(np.clip(im,0,1)*255).astype(np.uint8))
card('sakura',[(.96,.74,.80),(1,.86,.89),(.90,.62,.71)],'sakura',1500,3,15);card('pine',[(.10,.19,.10),(.14,.25,.12),(.07,.14,.08)],'needle',110,4,120);card('leaf',[(.16,.24,.07),(.20,.30,.09),(.12,.19,.06)],'leaf',380,5,34)
# 버들가지 (세로로 늘어짐)
N=1024;im=np.zeros((N,N//2,4),np.float32);im[...,:3]=(.08,.22,.15);r=np.random.RandomState(6)
for i in range(13):
    x=r.uniform(.08,.92)*N/2;ph=r.rand()*6;L=r.uniform(.7,1)
    for t in np.linspace(0,L,70):
        px=x+np.sin(t*4+ph)*14;py=t*N;s=r.uniform(20,34)*(1-.5*t);d=1 if r.rand()<.5 else -1;c=np.array([.09,.27,.17])*r.uniform(.7,1.3);m=np.zeros((N,N//2),np.uint8);cv2.ellipse(m,(int(px+d*6),int(py+s*.6)),(int(s),4),90-d*18,0,360,255,-1,cv2.LINE_AA);cv2.line(m,(int(px),int(py)),(int(px),int(py+16)),255,2);A=(m/255.)[...,None];im[...,:3]=im[...,:3]*(1-A)+c*A;im[...,3:]=np.maximum(im[...,3:],A)
cv2.imwrite(O+'willow.png',(np.clip(im,0,1)*255).astype(np.uint8))
