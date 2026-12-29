import subprocess,numpy as np,scipy.io.wavfile as W
def leer(n,ch,F):
    subprocess.run(['ffmpeg','-y','-v','error','-i',f'el/{n}.mp3','-ac',str(ch),'-ar',str(F),'/tmp/t.wav'],check=True); f,x=W.read('/tmp/t.wav'); x=x.astype(float)/32768; return x if x.ndim>1 else x[:,None]
def ogg(n,x,F,q,rms=None,pico=.9):
    if rms: x=x*rms/np.sqrt((x**2).mean())
    if abs(x).max()>pico: x=np.tanh(x/pico*1.0)*pico
    W.write('/tmp/o.wav',F,(x*32000).astype(np.int16)); subprocess.run(['ffmpeg','-y','-v','error','-i','/tmp/o.wav','-c:a','libvorbis','-q:a',str(q),f'son/{n}.ogg'],check=True)
def env(x,F): k=F//10; m=x.mean(1); return [round(float(20*np.log10(np.sqrt((m[i:i+k]**2).mean())+1e-5))) for i in range(0,len(m)-k,k)]

from scipy.ndimage import uniform_filter1d as U
F=32000
def igualar(x,v): m=np.sqrt(U((x**2).mean(1),int(v*F),mode='wrap')+1e-9); return x/m[:,None]
def cruce(x,s): k=int(s*F); w=np.linspace(0,1,k)[:,None]; y=x[:-k].copy(); y[:k]=y[:k]*np.sqrt(w)+x[-k:]*np.sqrt(1-w); return y
x=leer('amb',2,F); print('ambiente',env(x,F)[::8]); ogg('ambiente',cruce(x[1600:-1600],.4),F,2,.12)
x=leer('derrape',1,F); y=cruce(igualar(x[1600:-1600],.5),.3); print('derrape',env(y*.1,F)[::4]); ogg('derrape',y,F,2,.13)
# rodadura: grava granular en bucle circular
n=6*F; r=np.random.default_rng(5); f=np.fft.rfftfreq(n,1/F); fil=lambda z,c,a:np.fft.irfft(np.fft.rfft(z)*np.exp(-((np.log(np.maximum(f,1)/c))/a)**2),n); u=lambda z:z/np.sqrt((z**2).mean())
base=u(fil(r.normal(size=n),170,.75))*.75+u(fil(r.normal(size=n),900,.6))*.30
g=np.zeros(n)
for k in range(5200):
    fc=np.exp(r.normal(np.log(1900),.55)); d=int(r.uniform(.002,.009)*F); t=np.arange(d)/F; a=np.exp(r.normal(0,.7))
    np.add.at(g,(r.integers(n)+np.arange(d))%n,a*np.sin(2*np.pi*fc*t+r.uniform(0,6))*np.exp(-t/(d/F/4)))
y=u(base*(1+.18*fil(r.normal(size=n),3,.5)/.02*0)+u(g)*.55); print('rodar',env(y[:,None]*.1,F)[::6]); ogg('rodar',y[:,None],F,2,.13)
