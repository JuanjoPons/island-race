import numpy as np, matplotlib; matplotlib.use("Agg"); import matplotlib.pyplot as plt
# x, z, altura, radio del barranco (0: campo de arriba)
P=[(110,-246,38,0),(20,-252,38,0),(-75,-240,37.5,0),(-150,-208,35.5,0),(-188,-150,31.5,11.5),(-152,-104,26.5,11.3),(-95,-98,21,11.3),(-52,-66,15,13),
(-55,-12,10,40),(-102,24,7.8,31),(-168,42,6.8,27),(-200,92,6,25),(-166,142,5.2,25),(-98,138,4.6,25),(-45,170,3.8,30),(-8,214,2.7,40),(52,226,2.6,42),(106,204,4.6,27),
(138,156,11,15),(112,106,18,13.5),(140,56,25,13),(200,38,31,12.5),(248,-8,36,0),(222,-62,38.5,0),(140,-46,40,0),(58,-50,40.5,0),(-10,-56,41,0),(4,-118,40,0),(72,-144,40,0),(150,-150,39.5,0),(222,-190,39,0),(190,-240,38.5,0)]
def cr(p,k=40):
    p=np.array(p,float);n=len(p);o=[]
    for i in range(n):
        a,b,c,d=p[i-1],p[i],p[(i+1)%n],p[(i+2)%n];t=np.linspace(0,1,k,endpoint=False)[:,None]
        o.append(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t**2+(3*b-a-3*c+d)*t**3))
    return np.concatenate(o)
T=cr(P);T2=np.r_[T,T[:1]]
s=np.r_[0,np.cumsum(np.hypot(*np.diff(T2,axis=0)[:,:2].T))];L=s[-1];N=int(L/2)
Q=np.stack([np.interp(np.linspace(0,L,N,endpoint=False),s,T2[:,i]) for i in range(4)],1)
d=np.roll(Q,-1,0)-np.roll(Q,1,0);an=np.arctan2(d[:,1],d[:,0]);k=(np.roll(an,-2)-np.roll(an,2));k=((k+np.pi)%(2*np.pi)-np.pi)/8
der=np.stack([-np.sin(an),np.cos(an)],1)
print("largo",L,N,"radio min",1/abs(k).max(),[(round(i/N,3),round(1/abs(k[i]))) for i in range(N) if abs(k[i])>.035 and abs(k[i])==abs(np.take(k,range(i-6,i+7),mode='wrap')).max()])
D=np.hypot(Q[:,None,0]-Q[None,:,0],Q[:,None,1]-Q[None,:,1]);I=np.abs(np.arange(N)[:,None]-np.arange(N)[None]);I=np.minimum(I,N-I);D[I<45]=1e9
print("cruce min",D.min(),[round(x/N,3) for x in np.unravel_index(D.argmin(),D.shape)],"pend",abs(np.gradient(Q[:,2])/2).max())
F=np.arange(N)/N
enK=Q[:,3]>6
f0,f1=F[enK].min(),F[enK].max();print("barranco",f0,f1)
def fr(j): return F[np.argmin(np.hypot(Q[:,0]-P[j][0],Q[:,1]-P[j][1]))]
for j in range(len(P)): print(j,P[j][:3],round(fr(j),3),end=" | ")
print()
gx,gz=np.meshgrid(np.arange(241)*3-360.,np.arange(201)*3-300.);sh=gx.shape
G=np.stack([gx.ravel(),gz.ravel()],1)
S=Q[enK][::2]
dist=np.hypot(G[:,None,0]-S[None,:,0],G[:,None,1]-S[None,:,1])
K=(S[None,:,3]-dist).max(1).reshape(sh)
# cala y mar abierto: la costa se mete hacia la playa
costa=lambda x:247+40*(1-np.exp(-(np.maximum(abs(x-38)-62,0)/46.)**2))+4*np.sin(x*.05)
M=gz-costa(gx)
K=np.maximum(K,M)
w=1/(dist**2+80)**1.6
IN=((w*S[None,:,2]).sum(1)/w.sum(1)).reshape(sh)
orilla=gz-(243+3*np.sin(gx*.04))
IN=np.minimum(IN,np.where(orilla>-14,2.4-(orilla+14)*.13,99)).clip(-8,99)
IN=np.maximum(IN,10*np.exp(-((gx-92)**2+(gz-277)**2)/(2*9.**2))-7) # islote
C=np.array([(a,b,c) for a,b,c,r in P if r==0]+[(-188,-150,38),(-120,-150,38.5),(-95,-60,39),(-120,-40,39),(-26,-44,35.5),(5,-5,37),(-250,20,37),(-250,150,34),(-120,90,30),(-60,80,36),(-40,110,33),(0,160,28),(70,160,27),(60,60,37),(200,110,33),(210,180,24),(-110,200,24),(-220,220,22),(-320,-200,38),(330,-250,40),(330,60,37),(300,220,24),(160,262,17),(-60,262,15)],float)
dc=np.hypot(G[:,None,0]-C[None,:,0],G[:,None,1]-C[None,:,1]);w=1/(dc**2+500)**1.5
OUT=((w*C[None,:,2]).sum(1)/w.sum(1)).reshape(sh)
# torrente: paralelo al camino, cruza en dos vados
VADOS=[.302,.428]
ini=F[np.argmin(abs(F-.335))]
def lado(f): return -15*np.tanh((f-VADOS[0])/.0055)*np.tanh((f-VADOS[1])/.0055)*-1
print("lado",[(round(f,3),round(float(lado(f)),1)) for f in np.arange(.33,.6,.02)])
sel=(F>.285)&(F<fr(15)-.008)
R=Q[sel,:2]+der[sel]*lado(F[sel])[:,None]
fin=R[-1];R=np.r_[R,np.array([fin+(np.array([-28,262])-fin)*t for t in np.linspace(.05,1,24)])]
rio=np.hypot(G[:,None,0]-R[None,:,0],G[:,None,1]-R[None,:,1]).min(1).reshape(sh)
np.stack([K*100,IN*100,OUT*100,rio*100]).clip(-32000,32000).astype('<i2').tofile("barranc.relieve")
H=np.where(K>0,IN,OUT)
plt.figure(figsize=(13,10));plt.contourf(gx,gz,H,30,cmap="terrain");plt.colorbar();plt.plot(Q[:,0],Q[:,1],'k',lw=5);plt.plot(*R.T,'b')
for i in range(0,N,N//40): plt.text(*Q[i,:2],f"{i/N:.2f}",color="r",fontsize=10)
plt.gca().invert_yaxis();plt.axis("equal");plt.savefig("plano.png",dpi=65)
print("min OUT-track",K[0,0]); 
pl=[i for i in range(N) if not enK[i]]
from scipy.interpolate import RegularGridInterpolator as RG
g=RG((gz[:,0],gx[0]),K);kk=g(Q[pl][:,[1,0]]);print("campo: cercanía al barranco",kk.max(),F[pl][kk.argmax()],[(round(F[i],2),round(float(v))) for i,v in list(zip(pl,kk))[::18]])
