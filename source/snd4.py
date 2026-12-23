exec(open('/home/claude/w/snd.py').read().split("for i,(lo,hi) in enumerate([(120,900)")[0])
exec("def metal"+open('/home/claude/w/snd.py').read().split("def metal")[1].split("for i in range(3):save(f'clash")[0])
SC=[0,1,5,7,8];hz=lambda k,b=146.83:b*2**((12*(k//5)+SC[k%5])/12)
nt=lambda s:440*2**((s-9)/12)
def shaku(f,d,v=1.):
    t=T(d);vb=1+.006*np.sin(2*np.pi*5.2*t)*np.clip(t*1.6-.3,0,1);b=1-.035*np.exp(-t*14);ph=2*np.pi*np.cumsum(f*vb*b)/SR;e=np.minimum(1,t*9)*np.minimum(1,(d-t)*5);e=np.clip(e,0,1)*(.85+.15*np.sin(2*np.pi*.7*t))
    return v*e*(np.sin(ph)+.28*np.sin(2*ph)+.10*np.sin(3*ph)+.09*filt(N(d),f*.9,f*3.2)[:len(t)])
def taiko(f=62,d=1.3):t=T(d);return np.sin(2*np.pi*(f+38*np.exp(-t*28))*t)*np.exp(-t*4.2)+.35*filt(N(d),80,900)*np.exp(-t*32)
def seq(L,ev,tail=3):
    m=np.zeros(int(SR*(L+tail)))
    for b,x,g in ev:i=int(b*SR);m[i:i+len(x)]+=x[:len(m)-i]*g
    n=int(SR*L);m[:len(m)-n]+=m[n:];return m[:n]

def P(L,f,q,g=1.):t=T(L);return g*np.sin(2*np.pi*f*t)*np.exp(-t*q)
for i in range(3):t=T(.22);save(f'hoof{i}',P(.22,95+14*i,30)+.7*filt(N(.22),500,2600+300*i)*np.exp(-t*85),.6)
t=T(1.5);f=(900+500*np.sin(np.pi*np.clip(t/.5,0,1)))*np.exp(-t*.55)*(1+.09*np.sin(2*np.pi*11*t));ph=2*np.pi*np.cumsum(f)/SR;save('neigh',rev((np.sin(ph)+.6*np.sin(2*ph)+.45*np.sin(3*ph)+.5*filt(N(1.5),700,4000)*.6)*np.clip(t*18,0,1)*np.exp(-t*2.2)*(.7+.3*np.sin(2*np.pi*11*t)),.8,.2)[:int(SR*1.8)],.5)
for i in range(2):t=T(.28);save(f'punch{i}',P(.28,120-35*i,26)+(.8+.3*i)*filt(N(.28),200,1800)*np.exp(-t*55),.75)
x=np.zeros(int(SR*.9));
for k in range(16):
    i=int(SR*(r.rand()**1.8)*.5);L=.18;t=T(L);y=(np.sin(2*np.pi*r.uniform(180,900)*t)*np.exp(-t*r.uniform(25,60))+filt(N(L),400,5000)*np.exp(-t*70))*np.exp(-i/SR*4);x[i:i+len(y)]+=y[:len(x)-i]
save('crash',x+np.pad(P(.4,75,14),(0,len(x)-int(SR*.4)))[:len(x)],.8)
d=6;y=filt(N(d+1),300,9000)*.35+filt(N(d+1),60,300)*.25
for k in range(700):i=r.randint(0,int(SR*d));t=T(.02);y[i:i+len(t)]+=np.sin(2*np.pi*r.uniform(1200,5200)*t)*np.exp(-t*260)*r.rand()*.5
n=int(SR*d);f=np.linspace(0,1,SR);y[:SR]=y[:SR]*f+y[n:n+SR]*(1-f);save('rain',y[:n],.45)
d=4;y=filt(N(d+1),40,700)*(.8+.4*filt(N(d+1),1,6)*3)
for k in range(90):i=r.randint(0,int(SR*d));t=T(.03);y[i:i+len(t)]+=filt(N(.03),900,7000)*np.exp(-t*160)*r.uniform(.5,3)
n=int(SR*d);y[:SR]=y[:SR]*f+y[n:n+SR]*(1-f);save('fire',y[:n],.6)
t=T(.9);save('ignite',filt(N(.9),90,1900)*np.exp(-((t-.18)/.22)**2),.7)
t=T(5.);save('thunder',rev(filt(N(5.),25,260)*(np.exp(-t*.9)*(1+.8*np.sin(2*np.pi*1.7*t+1)**2))+.6*filt(N(5.),200,3000)*np.exp(-t*7),2.,.5)[:int(SR*6)],.85)
t=T(.75);f=430+160*np.sin(np.pi*np.clip(t/.5,0,1));ph=2*np.pi*np.cumsum(f)/SR;q=sum(np.sin(k*ph)/k*(1.6 if 2<=k<=4 else 1) for k in range(1,9));save('yell',rev(q*np.sin(np.pi*np.clip(t/.75,0,1))**.5,.6,.25)[:int(SR*1.1)],.45)
t=T(.9);f=1500+900*np.clip(t/.25,0,1)-500*np.clip((t-.5)/.3,0,1);ph=2*np.pi*np.cumsum(f)/SR;save('call',rev(np.sin(ph)*np.sin(np.pi*t/.9)**.4,1.,.3)[:int(SR*1.4)],.4)
