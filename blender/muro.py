import numpy as np
from PIL import Image
from scipy import ndimage as nd
rng=np.random.default_rng(12); W,H=1024,512; MX,MY=2.6,1.3   # metros por mosaico
R='/home/claude/fuentes3d/godot_hterrain_demo/addons/zylann.hterrain_demo/textures/ground/src/rocks07/'; T='/home/claude/fuentes3d/Terrain3D/project/demo/assets/textures/'
def lee(p,s=1024): return np.asarray(Image.open(p).convert('RGB').resize((s,s),Image.LANCZOS)).astype(float)/255
rk=lee(T+'rock023_alb_ht.png'); r7=lee(R+'Rocks07_col.png'); rh=np.asarray(Image.open(T+'rock023_alb_ht.png').split()[3]).astype(float)/255
# piedras: puntos en hiladas irregulares, periódicos
pts=[]
fil=7
for j in range(fil):
    n=rng.integers(9,14)
    for i in range(n): pts.append(((i+.5+rng.uniform(-.34,.34)+(j%2)*.5)/n*MX%MX,(j+.5+rng.uniform(-.30,.30))/fil*MY,rng.uniform(.75,1.25)))
pts=np.array(pts); N=len(pts); yy,xx=np.mgrid[0:H,0:W]; px=(xx+.5)/W*MX; py=(yy+.5)/H*MY
w1=nd.gaussian_filter(rng.normal(size=(H,W)),14,mode='wrap'); w2=nd.gaussian_filter(rng.normal(size=(H,W)),14,mode='wrap'); w1/=w1.std(); w2/=w2.std(); qx=px+w1*.014; qy=py+w2*.012
D=np.full((3,H,W),9.); I=np.zeros((3,H,W),int); 
for k,(a,b,s) in enumerate(pts):
    dx=(qx-a+MX/2)%MX-MX/2; dy=(qy-b+MY/2)%MY-MY/2; d=np.sqrt((dx*.80)**2+(dy*1.18)**2)/s**.5
    for r in range(3):
        m=d<D[r]
        if r==0: D[2]=np.where(m,D[1],D[2]);I[2]=np.where(m,I[1],I[2]);D[1]=np.where(m,D[0],D[1]);I[1]=np.where(m,I[0],I[1]);D[0]=np.where(m,d,D[0]);I[0]=np.where(m,k,I[0]); hecho=m
        elif r==1: m=m&~hecho; D[2]=np.where(m,D[1],D[2]); D[1]=np.where(m,d,D[1]); I[1]=np.where(m,k,I[1]); hecho|=m
borde=D[1]-D[0]; id=I[0]
sal=rng.uniform(.35,1,N); tx=rng.uniform(-1,1,N); ty=rng.uniform(-1,1,N)
dx=(px-pts[id,0]+MX/2)%MX-MX/2; dy=(py-pts[id,1]+MY/2)%MY-MY/2
e=np.clip(borde/.050,0,1); perf=1-(1-e)**2.4
ox=rng.integers(0,1024,N); oy=rng.integers(0,1024,N); sx=((px/MX*W*1.1).astype(int)+ox[id])%1024; sy=((py/MY*H*1.1).astype(int)+oy[id])%1024
giro=rng.random(N)>.5; a,b=np.where(giro[id],sx,sy),np.where(giro[id],sy,sx)
h=perf*(.45+.55*sal[id]+(tx[id]*dx+ty[id]*dy)*1.1)+rh[b,a]*.16*perf
g=nd.gaussian_filter(h,.7,mode='wrap')
nx=-(np.roll(g,-1,1)-np.roll(g,1,1))*W/MX*.055/2; ny=(np.roll(g,-1,0)-np.roll(g,1,0))*H/MY*.055/2; nz=np.ones_like(nx); l=np.sqrt(nx**2+ny**2+1); nor=np.stack([nx/l,ny/l,nz/l],-1)
ao=np.clip(1-(nd.gaussian_filter(h,9,mode='wrap')-h)*1.7,0,1)*np.clip(.25+perf*.8,0,1)
base=rk[b,a]*.75+r7[b,a]*.25; base=base/base.mean((0,1))*np.array([.66,.61,.51]); base=np.clip(base.mean(-1,keepdims=True)+(base-base.mean(-1,keepdims=True))*.8,0,1)
tono=np.stack([rng.uniform(.80,1.18,N)]*3,-1)*np.stack([rng.uniform(.98,1.04,N),np.ones(N),rng.uniform(.90,1.03,N)],-1)
col=base*tono[id]
li=nd.gaussian_filter(rng.normal(size=(H,W)),5,mode='wrap'); li/=li.std(); li2=nd.gaussian_filter(rng.normal(size=(H,W)),1.4,mode='wrap'); li2/=li2.std()
m=np.clip((li*.7+li2*.5-1.25)*2.2,0,1)[...,None]*perf[...,None]; col=col*(1-m*.7)+np.array([.62,.60,.50])*m*.7
m=np.clip((-li*.8+li2*.4-1.5)*2.2,0,1)[...,None]*perf[...,None]; col=col*(1-m*.7)+np.array([.60,.42,.16])*m*.7
col=col*(.30+.70*ao[...,None]); s=lambda x,n:Image.fromarray((np.clip(x,0,1)*255).astype('uint8')).save(n)
s(col,'out/muro_alb.png'); s(nor*.5+.5,'out/muro_nrm.png'); print(N,col.mean((0,1)))
# Suelos: a 1024 y tileables
G='/home/claude/fuentes3d/godot_hterrain_demo/addons/zylann.hterrain_demo/textures/ground/src/'
for n,al,no in (('tierra',G+'sand/sand_albedo.png',G+'sand/sand_normal.png'),('hierbas',G+'grass/grass_albedo.png',G+'grass/grass_normal.png'),('piedras',R+'Rocks07_col.png',R+'Rocks07_nrm.jpg'),('hojarasca',G+'leaves/leaves_albedo.png',G+'leaves/leaves_normal.png')):
    A=Image.open(al).convert('RGB').resize((1024,1024),Image.LANCZOS); A.save(f'out/{n}_alb.png'); Image.open(no).convert('RGB').resize((1024,1024),Image.LANCZOS).save(f'out/{n}_nrm.png'); print(n,np.asarray(A).mean((0,1))/255)
# Cielo
import subprocess
