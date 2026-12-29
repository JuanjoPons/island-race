"Motores sintetizados: explosiones de cada cilindro + resonancia del escape. Bucle perfecto por construcción circular."
import numpy as np, scipy.io.wavfile as W
F=32000
def res(n,picos,suelo=.02,caida=2600):
    f=np.fft.rfftfreq(n,1/F); H=np.full_like(f,suelo)
    for fc,q,g in picos: H=H+g/np.sqrt(1+(q*(f/fc-fc/np.maximum(f,1)))**2)
    H=H*np.clip(f/160,.6,14)**.42
    return H/np.sqrt(1+(f/caida)**4)*(1-np.exp(-(f/38)**2))
def motor(rpm,cil,picos,caida,saturar,meca,aspero,semilla,seg=2.2):
    r=np.random.default_rng(semilla); ciclo=120/rpm; nc=round(seg/ciclo); n=round(nc*ciclo*F); x=np.zeros(n); m=np.zeros(n)
    L=int(.03*F); t=np.arange(L)/F
    for c in range(nc):
        for a,g,banco in cil:
            p=((c+a)*n/nc+r.normal(0,aspero*F*.0004)); i=int(p); am=g*(1+r.normal(0,.10*aspero+.03))
            pul=am*(np.exp(-t/.0022)-np.exp(-t/.0005))*(1 if banco==0 else .82)+am*.16*r.normal(size=L)*np.exp(-t/.006)
            np.add.at(x,(i+np.arange(L))%n,pul)
            k=int(.006*F); np.add.at(m,(i+int(.0015*F)+np.arange(k))%n,r.normal(size=k)*np.exp(-np.arange(k)/(.0012*F))*am)
    y=np.fft.irfft(np.fft.rfft(x)*res(n,picos,caida=caida),n); y/=np.sqrt(np.mean(y**2)); y=np.tanh(y*saturar)
    f=np.fft.rfftfreq(n,1/F); mm=np.fft.irfft(np.fft.rfft(m)*np.exp(-((np.log(np.maximum(f,1)/3200))/.55)**2),n); mm/=np.sqrt(np.mean(mm**2))+1e-9
    ad=np.fft.irfft(np.fft.rfft(r.normal(size=n))*np.exp(-((np.log(np.maximum(f,1)/900))/.7)**2),n); ad/=np.sqrt(np.mean(ad**2))
    y=y/np.sqrt(np.mean(y**2))+mm*meca+ad*.05*(rpm/3000); y-=y.mean(); return y/np.sqrt(np.mean(y**2))
q=lambda k,a=0,g=1:[(i/k+a,g,0) for i in range(k)]
V8=[(i/8+d,g,b) for i,(d,g,b) in enumerate([(0,1,0),(.006,.8,1),(0,.95,1),(-.006,1,0),(.0,.85,1),(.007,1,0),(0,.9,0),(-.007,.8,1)])]
BOX=[(0,1,0),(.255,.9,1),(.5,1,0),(.745,.88,1)]
T={'buggy':(BOX,[(115,2.0,.7),(260,2.6,1.1),(640,2.4,1.3),(1400,2.2,.95),(2600,2,.45)],5200,1.7,.17,1.0),
   '4x4':(q(4),[(90,2.2,.9),(185,2.6,1.1),(430,2.4,1.0),(1050,2.2,.6),(2000,2,.3)],3800,1.3,.36,.8),
   'pickup':(V8,[(75,1.9,1.0),(150,2.4,1.1),(340,2.4,1.1),(800,2.2,.7),(1700,2,.35)],4000,1.5,.12,.9)}
R={'buggy':(1300,3000,5400),'4x4':(1000,2100,3700),'pickup':(900,2200,4200)}
import os; os.makedirs('son',exist_ok=True)
for v,(c,p,ca,s,me,a) in T.items():
    for i,rpm in enumerate(R[v]):
        y=motor(rpm,c,p,ca*(1+.35*i),s,me,a,7+i); y=np.tanh(y*.27*1.0)/1.0
        W.write(f'son/motor_{v}_{i}.wav',F,(y*30000).astype(np.int16)); print(v,rpm,len(y)/F,'pico',abs(y).max().round(2),'salto',abs(y[0]-y[-1]).round(3),'medio',np.abs(np.diff(y)).mean().round(3))
def esc(n,y,niv=.7): y=np.asarray(y); W.write(f'son/{n}.wav',F,(y/abs(y).max()*niv*32000).astype(np.int16))
t=lambda s:np.arange(int(s*F))/F
def nota(f,s,a=.006,d=.18): x=t(s); return (np.sin(2*np.pi*f*x)+.35*np.sin(4*np.pi*f*x)*np.exp(-x/.05)+.15*np.sin(6*np.pi*f*x)*np.exp(-x/.03))*np.minimum(1,x/a)*np.exp(-x/d)*np.minimum(1,(s-x)/.02)
def sec(ns,paso,s,d): y=np.zeros(int((paso*(len(ns)-1)+s)*F)+8); [np.add.at(y,int(i*paso*F)+np.arange(int(s*F)),nota(f,s,d=d)) for i,f in enumerate(ns) if f]; return y
esc('semaforo',nota(523.25,.35,d=.12),.6); esc('salida',nota(1046.5,.9,d=.35)+np.pad(nota(783.99,.85,d=.35),(0,int(.9*F)-int(.85*F))),.7)
esc('control',sec([659.25,987.77],.07,.35,.12),.5); esc('recoge',sec([587.33,880,1174.66,1760],.055,.4,.14),.6)
esc('acierto',sec([523.25,659.25,783.99,1046.5],.085,.6,.2),.65); esc('pregunta',sec([783.99,0,783.99],.11,.4,.12),.5)
x=t(.6); esc('fallo',(np.sign(np.sin(2*np.pi*np.cumsum(np.where(x<.22,196,147))/F))*.4+np.sin(2*np.pi*np.cumsum(np.where(x<.22,196,147))/F))*np.minimum(1,x/.01)*np.exp(-((x%.24)/.16))*np.minimum(1,(.6-x)/.05),.45)
esc('meta',np.concatenate([sec([523.25,659.25,783.99],.12,.14,.2)[:int(.36*F)],sum(nota(f,1.6,d=.6) for f in (523.25,659.25,783.99,1046.5))]),.75)
n=4*F; r=np.random.default_rng(3); f=np.fft.rfftfreq(n,1/F); w=np.fft.irfft(np.fft.rfft(r.normal(size=n))*np.exp(-((np.log(np.maximum(f,1)/480))/.8)**2),n); w*=1+.25*np.sin(2*np.pi*2*np.arange(n)/n)*np.sin(2*np.pi*np.arange(n)/n+1); esc('viento',w,.6)
esc('boton',nota(880,.09,d=.03),.35)
