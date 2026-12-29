import numpy as np, matplotlib; matplotlib.use("Agg"); import matplotlib.pyplot as plt
# x, z, altura
P=[(-70,150,9),(20,158,11),(110,170,13),(190,150,15),(228,85,18),(196,15,20),(222,-58,23),(180,-122,25),(104,-128,24),
(66,-176,24),(40,-236,25),(-14,-250,26),(-50,-206,24),(-46,-148,20),(-92,-112,13),(-160,-124,5.5),(-222,-92,4),(-224,-26,6),(-158,-2,10),(-96,-34,13),(-22,-60,17),(58,-52,19),(112,-8,18),(104,56,14),(34,84,11),(-40,60,10),(-116,62,9),(-196,56,8),(-226,112,7),(-164,152,8)]
COSTA=[(300,240),(292,150),(276,60),(262,-10),(270,-80),(232,-150),(170,-176),(118,-170),(112,-206),(86,-262),(20,-284),(-50,-278),(-88,-236),(-84,-180),(-112,-152),(-160,-160),(-215,-140),(-262,-150),(-292,-90),(-276,-10),(-292,80),(-270,170),(-200,215),(-90,232),(20,238),(130,252),(230,262)]
def cr(p,k=40):
    p=np.array(p,float);n=len(p);o=[]
    for i in range(n):
        a,b,c,d=p[i-1],p[i],p[(i+1)%n],p[(i+2)%n]
        t=np.linspace(0,1,k,endpoint=False)[:,None]
        o.append(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t**2+(3*b-a-3*c+d)*t**3))
    return np.concatenate(o)
T=cr(P);C=cr(COSTA,12)
s=np.r_[0,np.cumsum(np.hypot(*np.diff(np.r_[T,T[:1]],axis=0)[:,:2].T))];L=s[-1];N=int(L/2)
q=np.linspace(0,L,N,endpoint=False);Q=np.stack([np.interp(q,s,np.r_[T,T[:1]][:,i]) for i in range(3)],1)
d=np.roll(Q,-1,0)-np.roll(Q,1,0);an=np.unwrap(np.arctan2(d[:,1],d[:,0]));k=(np.roll(an,-2)-np.roll(an,2))
k=(k+np.pi)%(2*np.pi)-np.pi;k/=8
print("largo",L,"radio min",1/abs(k).max(), "curvas cerradas",[(round(i/N,3),round(1/abs(k[i]))) for i in range(N) if abs(k[i])>.04 and abs(k[i])==abs(np.take(k,range(i-6,i+7),mode='wrap')).max()])
D=np.hypot(Q[:,None,0]-Q[None,:,0],Q[:,None,1]-Q[None,:,1]);I=np.abs(np.arange(N)[:,None]-np.arange(N)[None]);I=np.minimum(I,N-I);D[I<45]=1e9
print("cruce min",D.min(),[round(x/N,3) for x in np.unravel_index(D.argmin(),D.shape)])
def seg(p,C):
    a=C;b=np.roll(C,-1,0);ab=b-a;t=np.clip(((p-a)*ab).sum(1)/(ab**2).sum(1),0,1);return np.hypot(*(p-a-ab*t[:,None]).T).min()
dc=np.array([seg(p[:2],C) for p in Q]);print("costa min",dc.min(),dc.argmin()/N)
pend=np.gradient(Q[:,2])/2;print("pendiente max",abs(pend).max())
plt.figure(figsize=(11,9));plt.fill(C[:,0],C[:,1],"#ddd6c0");plt.scatter(Q[:,0],Q[:,1],c=Q[:,2],s=22);plt.colorbar()
der=np.stack([-np.sin(an),np.cos(an)],1)
for i in range(0,N,int(N/40)): plt.text(*Q[i,:2],f"{i/N:.2f}",fontsize=8)
plt.gca().invert_yaxis();plt.axis("equal");plt.grid(alpha=.3);plt.savefig("plano.png",dpi=70)
# --- Costa definitiva -----------------------------------------------------
rng=np.random.default_rng(8)
ext=[]
for f in np.arange(.165,.556,.0045):
    i=int(f*N)%N
    o=13.2+1.3*np.sin(f*95)+1.1*np.sin(f*233+1)
    if .455<f<.475: o+=5
    if f>=.475: o=18.5+2.0*np.sin(f*70)
    ext.append(Q[i,:2]+der[i]*o)
RESTO=[(-262,-20),(-284,30),(-292,90),(-272,170),(-200,214),(-90,226),(20,234),(130,246),(226,250),(282,220),(284,150),(262,84)]
C=np.r_[np.array(ext),cr(RESTO,6)[:-6]]
def sd(p):
    a=C;b=np.roll(C,-1,0);ab=b-a
    ap=p[:,None]-a[None];t=np.clip((ap*ab).sum(2)/(ab**2).sum(1),0,1)
    d=np.sqrt(((ap-ab*t[...,None])**2).sum(2)).min(1)
    y=p[:,1:2];c=((a[None,:,1]>y)!=(b[None,:,1]>y))&(p[:,0:1]<(b[None,:,0]-a[None,:,0])*(y-a[None,:,1])/(b[None,:,1]-a[None,:,1]+1e-12)+a[None,:,0])
    return np.where(c.sum(1)%2==1,d,-d)
gx,gz=np.meshgrid(np.arange(121)*6-360.,np.arange(101)*6-300.)
G=np.stack([gx.ravel(),gz.ravel()],1)
DC=sd(G).reshape(gx.shape)
q8=Q[::8];w=1/(((G[:,None]-q8[None,:,:2])**2).sum(2)+60)**1.5
HB=((w*q8[None,:,2]).sum(1)/w.sum(1)).reshape(gx.shape)
for cx,cz,r,h in [(-10,5,42,9),(150,-60,40,5),(-150,-60,30,4),(160,60,36,4)]:
    HB+=h*np.exp(-((gx-cx)**2+(gz-cz)**2)/(2*r*r))
np.stack([DC*100,HB*100]).clip(-32000,32000).astype('<i2').tofile("tramontana.costa")
dt=sd(Q[:,:2]);print("costa a la pista",dt.min(),dt.argmin()/N)
plt.figure(figsize=(12,10));plt.contourf(gx,gz,np.where(DC>0,HB,0),20);plt.colorbar();plt.plot(*Q[:,:2].T,'w');plt.gca().invert_yaxis();plt.axis("equal");plt.savefig("plano2.png",dpi=60)
print("PUNTOS",", ".join(f"Vector2({a}, {b})" for a,b,_ in P));print("ALTURAS",[c for *_,c in P])
