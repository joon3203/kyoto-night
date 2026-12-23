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
# 주제: 세 사람의 자장가 (라 시도 미 파 음계)
B=60/58;mel=[(0,9,1.5),(1.5,10,.5),(2,9,1),(3,4,1),(4,5,1.5),(5.5,4,.5),(6,0,2),(8,-1,1),(9,0,1),(10,4,1.5),(11.5,5,.5),(12,4,4),(16,9,1.5),(17.5,12,.5),(18,10,1),(19,9,1),(20,5,1.5),(21.5,4,.5),(22,0,2),(24,4,1),(25,0,1),(26,-1,1.5),(27.5,-3,.5),(28,-3,4)]
bass=[-15,-19,-12,-20,-15,-19,-20,-15];ev=[]
for bar in range(8):
    r_=bass[bar];
    for j,o in enumerate([0,7,12,19,12,7]):ev.append(((bar*4+j*.66)*B,pluck(nt(r_+o),3.2,.35),.42 if j else .6))
sh=[(b*B,shaku(nt(p),d*B*.98),.30) for b,p,d in mel]
save('theme',seq(32*B,[(b,rev(x,1.6,.5)[:len(x)+SR],g) for b,x,g in sh]+ev),.6)
save('ending',seq(32*B,ev+[(b*B+.02,pluck(nt(p+12),2.6,.5),.38) for b,p,d in mel]+[(b*B,pluck(nt(p),3,.4),.25) for b,p,d in mel]),.6)
# 결투: 느린 북과 낮은 샤미센, 숨소리 같은 퉁소
B=60/76;ev=[]
for bar in range(8):
    for b,g in((0,1),(.75,.35),(2.5,.6),(3.25,.4)):ev.append(((bar*4+b)*B,taiko(54),g))
    if bar%2:ev.append(((bar*4+3.5)*B,taiko(170,.3),.35))
    for j,b in enumerate((0,.5,1.5,2,3)):ev.append(((bar*4+b)*B,pluck(hz([0,2,3,1,0][j]+(5 if bar%4==3 else 0),110),1.4,1.,.992),.5))
for b,p,d in((4,9,3),(7.5,10,2.5),(12,5,3.5),(20,12,2),(22,10,1),(23,9,3),(28,4,3.6)):ev.append((b*B,shaku(nt(p),d*B),.30))
save('duel',seq(32*B,ev),.75)
# 거리 소리 (웅성거림)
d=12;x=np.zeros(int(SR*d))
for k in range(60):
    f=r.uniform(130,280);L=r.uniform(.12,.4);t=T(L);i=r.randint(0,len(x)-len(t));x[i:i+len(t)]+=filt(np.sign(np.sin(2*np.pi*f*t*(1+.1*np.sin(t*20)))),250,1500)*np.sin(np.pi*t/L)*r.uniform(.2,1)
save('crowd',rev(x,1.5,1.2)[:len(x)],.35)
t=T(.5);save('hook',filt(N(.5),1200,7000)*np.exp(-((t-.08)/.07)**2)+.4*metal(.5,2300,4)*np.exp(-np.maximum(0,.3-t)*60)*(t>.25),.5)
t=T(1.);save('zip',filt(N(1.),900,4200)*(.7+.3*np.sin(2*np.pi*38*t)),.35)
t=T(1.4);save('fall',filt(N(1.4),200,1800)*(t/1.4)**1.5,.6);t=T(.6);save('hay',filt(N(.6),700,6000)*np.exp(-t*7)*(1-np.exp(-t*60)),.6)
t=T(3.5);save('bell',sum(np.sin(2*np.pi*f*t)*np.exp(-t*q)*a for f,q,a in((620,1.2,1),(1240,1.9,.5),(1710,2.6,.45),(2630,4,.3)))+.6*filt(N(3.5),1000,6000)*np.exp(-t*40),.7)
t=T(6.);save('gong',sum(np.sin(2*np.pi*f*t)*np.exp(-t*q)*a for f,q,a in((98,.55,1),(197,.8,.55),(262,1.1,.3),(391,1.6,.2)))+.4*filt(N(6.),60,500)*np.exp(-t*14),.8)
t=T(.7);f=520+260*np.sin(np.pi*t/.7)-120*t;ph=2*np.pi*np.cumsum(f)/SR;save('meow',(np.sin(ph)+.5*np.sin(2*ph)+.3*np.sin(3*ph))*np.sin(np.pi*t/.7)**.7,.35);t=T(1.8);save('purr',filt(N(1.8),60,320)*(.5+.5*np.sign(np.sin(2*np.pi*24*t)))*np.sin(np.pi*t/1.8),.6)
t=T(2.2);save('boom',np.sin(2*np.pi*(48+70*np.exp(-t*9))*t)*np.exp(-t*2.4)+1.1*filt(N(2.2),30,1400)*np.exp(-t*3.4),.95)
t=T(.3);save('click',metal(.3,3100,7)*np.exp(-t*22)*.7+filt(N(.3),1500,7000)*np.exp(-t*130),.7);kk=np.sin(2*np.pi*210*T(.1))*np.exp(-T(.1)*45)+.4*filt(N(.1),300,2500)*np.exp(-T(.1)*70);save('knock',seq(.6,[(q,kk,1) for q in(0,.17,.34)],1),.6)
t=T(1.6);save('red',np.sin(2*np.pi*140*t)*np.exp(-t*4)*.8+metal(1.6,900,5)*np.exp(-t*2)*.5,.6);t=T(.5);save('glint',np.sin(2*np.pi*2900*t)*np.exp(-t*12)+.5*np.sin(2*np.pi*4350*t)*np.exp(-t*16),.4)
t=T(.8);save('heart',np.sin(2*np.pi*52*t)*np.exp(-t*16)+np.roll(np.sin(2*np.pi*46*t)*np.exp(-t*16),int(SR*.24))*.8,.9);t=T(.25);save('coin',np.sin(2*np.pi*2100*t)*np.exp(-t*22)+.7*np.sin(2*np.pi*3150*t)*np.exp(-t*18),.35)
t=T(1.8);save('moon',rev(np.sin(2*np.pi*(180+900*np.exp(-t*5))*t)*np.exp(-t*2.2)+.8*filt(N(1.8),2000,9000)*np.exp(-((t-.1)/.12)**2),2.,.6),.8)
t=T(.5);save('light',filt(N(.5),900,5000)*np.exp(-t*9)*.6+np.sin(2*np.pi*880*t)*np.exp(-t*7)*.5+np.sin(2*np.pi*1320*t)*np.exp(-t*7)*.35,.45);t=T(.09);save('type',filt(N(.09),300,1500)*np.exp(-t*60),.18)
for i in range(3):t=T(.35);save(f'heavy{i}',filt(N(.35),250+90*i,2600)*np.exp(-((t-.12)/.06)**2)+.4*np.sin(2*np.pi*90*t)*np.exp(-((t-.12)/.08)**2),.75)
