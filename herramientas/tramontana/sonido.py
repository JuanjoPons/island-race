import numpy as np, scipy.signal as S, soundfile as sf
R=44100;rng=np.random.default_rng(2);L=20;X=3;n=R*(L+X)
def ru(a,b):
    return S.sosfilt(S.butter(2,[a,b],'band',fs=R,output='sos'),rng.standard_normal(n))
def lenta(f,s):
    r=np.random.default_rng(s);k=int((L+X)*f)+4;return np.interp(np.arange(n)/R*f,np.arange(k),r.random(k))
def bucle(x):
    k=X*R;f=np.linspace(0,1,k);x[:k]=x[:k]*np.sqrt(f)+x[L*R:L*R+k]*np.sqrt(1-f);return x[:L*R]
out=[]
for ch in range(2):
    g=.35+.65*lenta(.45,ch+1)**1.4
    v=ru(90,420)*1.2*g+ru(380,900)*.5*g**2
    # silbido de ráfaga
    t=np.arange(n)/R;f=430+230*lenta(.6,9);ph=2*np.pi*np.cumsum(f)/R
    env=S.sosfiltfilt(S.butter(1,14,fs=R,output='sos'),rng.standard_normal(n));env/=env.std()
    v+=np.sin(ph)*(1+.5*env)*.045*g**3
    m=np.zeros(n);b=ru(120,1500);a=ru(1500,7000)
    for k,t0 in enumerate(np.arange(-1,L+X,4.1)+np.random.default_rng(5).random(6)[:len(np.arange(-1,L+X,4.1))]*1.2):
        u=t-t0;e=np.where(u<0,0,np.where(u<.9,(u/.9)**2,np.exp(-(u-.9)/1.3)))
        m+=b*e*.9+a*np.where(u<.5,0,np.exp(-np.abs(u-1.3)/1.1))*.55
    out.append(bucle(v*.75+m*.75))
y=np.stack(out,1);y*=.13/np.sqrt((y**2).mean());y=np.tanh(y*1.1)
sf.write('costa.ogg',y,R,format='OGG',subtype='VORBIS')
# chapuzón
n=int(R*2.4);t=np.arange(n)/R
def ru2(a,b):return S.sosfilt(S.butter(2,[a,b],'band',fs=R,output='sos'),rng.standard_normal(n))
y=ru2(60,400)*np.exp(-t/.22)*2.2+ru2(400,5000)*np.minimum(t/.03,1)*np.exp(-t/.5)*1.1+ru2(2500,9000)*np.exp(-np.abs(t-.75)/.35)*.35
for k in range(26):
    t0=.35+rng.random()*1.5;u=np.clip(t-t0,0,None);y+=np.sin(2*np.pi*(500+900*rng.random())*(u+u*u*3))*np.exp(-u/.03)*(t>t0)*.10
y/=abs(y).max()*1.1;y*=np.minimum(1,(2.4-t)/.3);sf.write('chapuzon.ogg',y,R,format='OGG',subtype='VORBIS')
# gaviota
n=int(R*2.6);t=np.arange(n)/R;y=np.zeros(n)
for t0,d,a in [(0.05,.42,1),(.62,.3,.8),(1.02,.28,.7),(1.4,.27,.6),(1.78,.3,.45)]:
    u=np.clip((t-t0)/d,0,1);f=900+650*np.sin(np.pi*u**.7)-150*u;ph=2*np.pi*np.cumsum(f)/R
    y+=a*np.sin(np.pi*u)**.6*(np.sin(ph)+.6*np.sin(2*ph+.4)+.45*np.sin(3*ph)+.2*np.sin(4*ph))*(1+.25*np.sin(2*np.pi*55*t))
for d,g in [(.09,.35),(.21,.25),(.37,.15)]: k=int(d*R);y[k:]+=g*y[:-k]
y/=abs(y).max()*1.3;sf.write('gaviota.ogg',y,R,format='OGG',subtype='VORBIS')
