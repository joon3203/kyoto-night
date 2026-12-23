import numpy as np,wave
O='/home/claude/g/snd/';SR=44100;r=np.random.RandomState(2)
def save(n,x,g=.8):
    x=np.asarray(x);x=x/np.abs(x).max()*g
    with wave.open(O+n+'.wav','wb') as w:w.setnchannels(1 if x.ndim==1 else 2);w.setsampwidth(2);w.setframerate(SR);w.writeframes((x*32767).astype(np.int16).tobytes())
T=lambda d:np.arange(int(SR*d))/SR
def filt(x,lo,hi):f=np.fft.rfft(x);k=np.fft.rfftfreq(len(x),1/SR);return np.fft.irfft(f/(1+(k/hi)**6)*(1-1/(1+(k/max(lo,1))**6)),len(x))
N=lambda d:r.normal(size=int(SR*d))
def rev(x,d=1.6,mix=.25):
    ir=filt(N(d),200,5000)*np.exp(-T(d)*4.5);n=len(x)+len(ir);y=np.fft.irfft(np.fft.rfft(x,n)*np.fft.rfft(ir,n),n);return np.pad(x,(0,n-len(x)))+y/np.abs(y).max()*np.abs(x).max()*mix
def pluck(f,d=2.6,br=.5,damp=.9965):
    n=int(SR/f);b=filt(r.uniform(-1,1,4096),80,9000*br+1500)[:n];o=np.zeros(int(SR*d));o[:n]=b
    for i in range(n,len(o),n):
        m=min(n,len(o)-i);p=o[i-n:i];o[i:i+m]=(damp*(.5+.0)*(p+np.roll(p,1)))[:m]
    t=T(d);return o*np.minimum(1,t*400)
for i,(lo,hi) in enumerate([(120,900),(150,1200),(100,800)]):
    t=T(.16);save(f'step{i}',filt(N(.16),lo,hi)*np.exp(-t*38)+.7*np.sin(2*np.pi*(85-120*t)*t)*np.exp(-t*50)+.15*filt(N(.16),1500,5000)*np.exp(-t*70),.6)
for i in range(3):t=T(.2);save(f'tile{i}',sum(np.sin(2*np.pi*f*(1+.04*i)*t)*np.exp(-t*d)*a for f,d,a in((610,55,1),(1130,70,.6),(1870,90,.4)))+.6*filt(N(.2),400,3000)*np.exp(-t*50),.55)
for i in range(2):t=T(.45);save(f'splash{i}',filt(N(.45),300,4200)*np.exp(-t*11)*(1-np.exp(-t*90)),.55)
for i in range(3):t=T(.32);e=np.exp(-((t-.11)/.055)**2);save(f'swing{i}',filt(N(.32),700+200*i,5200)*e,.6)
def metal(d,base,seed):
    q=np.random.RandomState(seed);t=T(d);x=np.zeros(len(t))
    for k in range(16):f=base*(1+k*.73+q.rand()*.4);x+=np.sin(2*np.pi*f*t+q.rand()*6)*np.exp(-t*(3.5+k*1.1))/(1+k*.35)
    return x+1.2*filt(q.normal(size=len(t)),2500,12000)*np.exp(-t*60)
for i in range(3):save(f'clash{i}',rev(metal(1.1,1500+230*i,i),1.2,.3),.85)
t=T(.7);save('draw',metal(.7,2600,9)*np.minimum(1,t*6)*np.exp(-t*2)*.5+filt(N(.7),3000,9000)*np.exp(-((t-.12)/.09)**2),.55)
t=T(.6);save('cut',filt(N(.6),300,3800)*np.exp(-t*16)+1.1*np.sin(2*np.pi*(95-60*t)*t)*np.exp(-t*14)+.4*filt(N(.6),2500,8000)*np.exp(-((t-.05)/.03)**2),.9)
t=T(.5);save('hurt',np.sin(2*np.pi*(120-90*t)*t)*np.exp(-t*9)+.6*filt(N(.5),100,900)*np.exp(-t*15),.9)
t=T(.4);save('body',np.sin(2*np.pi*(70-40*t)*t)*np.exp(-t*12)+.5*filt(N(.4),60,500)*np.exp(-t*18),.8)
t=T(.95);f=2350+130*np.sin(2*np.pi*27*t);w=np.sin(2*np.pi*np.cumsum(f)/SR)*(t<.38)+np.sin(2*np.pi*np.cumsum(f*1.05)/SR)*(t>.46)*(t<.9);save('whistle',rev(w*.7+.12*filt(N(.95),2000,4000)*(np.abs(w)>0),1.8,.5),.5)
t=T(.3);save('hm',np.sin(2*np.pi*523*t)*np.exp(-t*12)+.4*np.sin(2*np.pi*784*t)*np.exp(-t*14),.35)
t=T(.7);save('douse',filt(N(.7),900,6500)*np.exp(-t*7),.5);t=T(1.4);save('poof',filt(N(1.4),40,700)*np.exp(-t*3.5)*(1-np.exp(-t*60)),.9)
t=T(.25);save('stone',np.sin(2*np.pi*900*t)*np.exp(-t*60)+filt(N(.25),800,4000)*np.exp(-t*55),.6)
# 고토·샤미센: 미야코부시
SC=[0,1,5,7,8];hz=lambda k:146.83*2**((12*(k//5)+SC[k%5])/12)
for i in range(12):save(f'koto{i:02d}',rev(pluck(hz(i+2),3.0,.45),2.2,.35),.6)
def taiko(f=62,d=1.3):t=T(d);return np.sin(2*np.pi*(f+38*np.exp(-t*28))*t)*np.exp(-t*4.2)+.35*filt(N(d),80,900)*np.exp(-t*32)
B=60/104;L=int(SR*B*16);mix=np.zeros(L+SR*3)
def put(x,b,g):i=int(b*B*SR);mix[i:i+len(x)]+=x[:len(mix)-i]*g
for bar in range(4):
    for b,g in((0,1),(1.5,.55),(2,.75),(3,.6),(3.5,.45)):put(taiko(),bar*4+b,g)
    for b in np.arange(0,4,.5):put(taiko(180,.25),bar*4+b,.16 if b%1 else .24)
    for j,b in enumerate([0,.5,.75,1.5,2,2.5,2.75,3.25]):put(pluck(hz([10,11,10,8,7,8,10,6][j]+(bar%2)*(-1 if j>4 else 0)),1.0,1.0,.99),bar*4+b,.55)
mix[:SR*3]+=mix[L:];save('fight',rev(mix[:L],1.2,.0)[:L],.75)
# 배경: 바람+풀벌레 / 강
d=16;x=filt(N(d),60,600);t=T(d);x*=.6+.4*np.sin(2*np.pi*t/8);c=np.zeros(len(t))
for k,(f,rt,ph) in enumerate(((4300,2.0,.0),(3700,1.5,.3),(5100,2.5,.7))):e=(((t*rt+ph)%1)<.55)*np.abs(np.sin(2*np.pi*t*22));c+=np.sin(2*np.pi*f*t)*e*(.5+.5*np.sin(2*np.pi*t/(16/(k+1))))
def loopy(x,n=SR):h=np.linspace(0,1,n);y=x[:-n].copy();y[:n]=y[:n]*np.sqrt(h)+x[-n:]*np.sqrt(1-h);return y
save('night',loopy(x/np.abs(x).max()*.5+filt(c,2000,8000)*.045),.4);w=filt(N(12),250,2400)*(1+.3*filt(N(12),.2,3)*20);save('river',loopy(w),.5)
