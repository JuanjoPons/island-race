import numpy as np
from PIL import Image
from scipy.ndimage import map_coordinates
W,H=2048,1024
rng=np.random.default_rng(4)
B=[rng.random((256,256)).astype('f4') for _ in range(8)]
def ru(x,y,k): 
    return map_coordinates(B[k%8],[np.mod(y,256),np.mod(x,256)],order=3,mode='grid-wrap')
def fbm(x,y,o=6,k=0):
    s=0;a=.5;t=0
    for i in range(o): s=s+a*ru(x*2**i+i*17.3,y*2**i+i*9.1,i+k);t+=a;a*=.52
    return s/t
u=(np.arange(W)+.5)/W;v=(np.arange(H)+.5)/H
az,el=np.meshgrid((u-.5)*2*np.pi,(.5-v)*np.pi)
dx=np.sin(az)*np.cos(el);dz=-np.cos(az)*np.cos(el);dy=np.sin(el)
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
sr=np.radians(36);sa=np.radians(60);S=np.array([np.sin(sa)*np.cos(sr),np.sin(sr),np.cos(sa)*np.cos(sr)])
c=np.clip(dx*S[0]+dy*S[1]+dz*S[2],-1,1)
y=np.clip(dy,0,1)[...,None]
cen=np.array([.075,.19,.46]);med=np.array([.20,.42,.76]);hor=np.array([.56,.72,.86])
sky=med+(cen-med)*ss(.12,.85,y);sky=sky+(hor-sky)*np.exp(-y*9)
sky=sky*(1+.5*np.exp(-(1-c[...,None])*3))+np.array([1.,.93,.8])*(.35*np.exp(-(1-c)*18)+2.2*np.exp(-(1-c)*420)+18*(c>.99992))[...,None]
def capa(h,sx,sy,o,k,w):
    t=1/np.maximum(dy+.05,.05)*h; px=dx*t;pz=dz*t
    q=fbm(px*.9+3,pz*.9,3,k+3)-.5; r=fbm(px*.9+40,pz*.9+9,3,k+5)-.5
    return fbm(px*sx+q*w,pz*sy+r*w,o,k)
# cirros estirados norte-sur
ci=capa(1.,3.6,.45,7,0,.9);mas=ss(.42,.66,capa(1.,.5,.35,3,2,1.))
A=ss(.50,.80,ci)*mas*.75*ss(.02,.16,dy)
sky=sky*(1-A[...,None])+A[...,None]*np.array([1.02,1.04,1.08])*(1+.5*np.exp(-(1-c)*4))[...,None]
# nubes lenticulares y jirones medianos con base en sombra
cu=capa(1.7,1.3,.62,8,1,.75)+.10*(capa(1.7,.3,.3,2,4,0)-.5)*4
M=ss(.57,.80,cu)*ss(.05,.14,dy); d=ss(.66,.98,cu)
lum=np.array([1.25,1.22,1.17])*(1-d[...,None]*.55)+np.array([.1,.13,.2])*d[...,None]
sky=sky*(1-.93*M[...,None])+.93*M[...,None]*lum*(1+.6*np.exp(-(1-c)*5))[...,None]
# hilera de cúmulos en el horizonte: ángulo continuo
ang=az/(2*np.pi)
cx=np.cos(az)*9+60;cz=np.sin(az)*9+60
perfil=fbm(cx*.55,cz*.55,4,6);e=np.degrees(el)
bul=fbm((az/(2*np.pi)+.5)*256,e/1.4+50,6,2)
top=2.0+np.clip(perfil-.44,0,1)*17
Q=ss(0,1.,(top*(.35+1.3*bul)-(e))/1.1)*ss(1.1,2.0,e+bul)
luz=ss(.0,1.,(e-1.5)/np.maximum(top,3)+(bul-.45)*2.2)
col=np.array([.60,.68,.78])*(1-luz[...,None])+np.array([1.15,1.13,1.08])*luz[...,None]
Q=(Q*.8)[...,None];sky=sky*(1-Q)+Q*col
suelo=np.array([.10,.17,.23]);g=ss(0,-.12,dy)[...,None];sky=np.where(dy[...,None]<0,hor*(1-g)+suelo*g,sky)
out=(sky/(1+sky))**(1/2.2);out+=rng.normal(0,.0016,out.shape)
Image.fromarray((np.clip(out,0,1)*255+.5).astype('u1')).save('cielo_tramontana.png',optimize=True)
