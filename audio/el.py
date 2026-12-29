import json,sys,subprocess,glob,numpy as np,scipy.io.wavfile as W,scipy.signal as S
d=json.load(open(sys.argv[1])); N={"3y383tISaBx1WcAHBHeN":"golpe1","R7KI9C9oH0ok7qFhx541":"golpe2","RDRksdbIKygsWyNIUjKw":"salto","gRXsn2afzZEF7m4yhohA":"rodar","IdbXUwZAbDJsjsgwakvi":"derrape","QA1e5zOHOPb6FInJX6F8":"publico","aMBDbfAas5FENEwwS8qQ":"taller","cnJC0ShuTqURZADfq2PI":"turbo","HcOoa6uXzu7gw77C3TGo":"averia","iqmcE79AqJU0r4GIYZ5M":"musica_carrera","uSYbUr8OGawp37iqSNVM":"musica_menu"}
for m in d['media']: subprocess.run(['curl','-sS','-m','60','-o',f"el/{N[m['generation_id']]}.mp3",m['url']],check=True)
def leer(n,ch,F):
    subprocess.run(['ffmpeg','-y','-v','error','-i',f'el/{n}.mp3','-ac',str(ch),'-ar',str(F),'/tmp/t.wav'],check=True); f,x=W.read('/tmp/t.wav'); x=x.astype(float)/32768; return x if x.ndim>1 else x[:,None]
def ogg(n,x,F,q,rms=None,pico=.9):
    if rms: x=x*rms/np.sqrt((x**2).mean())
    if abs(x).max()>pico: x=np.tanh(x/pico*1.0)*pico
    W.write('/tmp/o.wav',F,(x*32000).astype(np.int16)); subprocess.run(['ffmpeg','-y','-v','error','-i','/tmp/o.wav','-c:a','libvorbis','-q:a',str(q),f'son/{n}.ogg'],check=True)
def env(x,F): k=F//10; m=x.mean(1); return [round(float(20*np.log10(np.sqrt((m[i:i+k]**2).mean())+1e-5))) for i in range(0,len(m)-k,k)]
for n in ('golpe1','golpe2','salto','taller','turbo','averia','publico'):
    x=leer(n,1,32000); a=np.abs(x[:,0]); i=int(np.argmax(a>.08*a.max())); x=x[max(0,i-160):]; x[-1600:]*=np.linspace(1,0,1600)[:,None]; x*=.85/np.abs(x).max(); print(n,'recorte',round(i/32000,2),env(x,32000)[:26]); ogg(n,x,32000,3)
for n,F,ch in (('rodar',32000,1),('derrape',32000,1),('amb',32000,2)):
    x=leer(n,ch,F); print(n,len(x)/F,env(x,F)[::4]); k=int(.25*F)     # cruce propio: el mp3 añade silencio en los extremos
    x=x[1600:-1600]; w=np.linspace(0,1,k)[:,None]; y=x[:-k].copy(); y[:k]=y[:k]*np.sqrt(w)+x[-k:]*np.sqrt(1-w); ogg('ambiente' if n=='amb' else n,y,F,2,.12)
for n in ('musica_carrera','musica_menu'):
    F=44100; x=leer(n,2,F); m=x.mean(1); h=512; f,t,Z=S.stft(m,F,nperseg=2048,noverlap=2048-h); A=np.log1p(80*np.abs(Z)); b=np.stack([A[(f>=lo)&(f<hi)].mean(0) for lo,hi in zip(np.geomspace(40,9000,25)[:-1],np.geomspace(40,9000,25)[1:]) if ((f>=lo)&(f<hi)).any()]); fl=np.maximum(np.diff(b,axis=1),0).sum(0); fl-=fl.mean()
    ac=np.correlate(fl,fl,'full')[len(fl)-1:]; L=np.arange(len(ac)); bpm=60*F/h/np.maximum(L,1); q=(bpm>80)&(bpm<170); p=L[q][np.argmax(ac[q])]; P=p*h/F; print(n,'dur',len(m)/F,'bpm',60/P, env(x,F)[::30])
    bb=(b-b.mean(1,keepdims=True)); v=int(2.5*F/h); mejor=(-9,0,0); T=bb.shape[1]
    for i in range(int(1*F/h),int(16*F/h),2):
        for j in range(max(i+int(len(m)/F*.62*F/h),0),T-v-int(1.5*F/h)):
            if (j-i)%2: continue
            u,w=bb[:,i:i+v],bb[:,j:j+v]; c=(u*w).sum()/np.sqrt((u**2).sum()*(w**2).sum())
            if c>mejor[0]: mejor=(c,i,j)
    c,i,j=mejor; a0,b0=i*h,j*h; r=4096; u=m[a0:a0+r*4]; g=[(np.corrcoef(u,m[b0+s:b0+s+r*4])[0,1],s) for s in range(-900,900,3)]; s=max(g)[1]; b0+=s
    k=int(.08*F); y=x[a0:b0].copy(); w=np.linspace(0,1,k)[:,None]; y[:k]=y[:k]*np.sqrt(w)+x[b0:b0+k]*np.sqrt(1-w); print('  bucle',a0/F,b0/F,'dura',len(y)/F,'parecido',round(c,3),round(max(g)[0],2),'pulsos',(b0-a0)/F/P); ogg(n,y,F,2,.13)
