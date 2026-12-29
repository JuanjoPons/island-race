from taller import *
materiales((.80,.36,.025))
P=[]; EJ=[1.50,-1.42]; VIA=.98
def T(p,g=.026,m='metal',f=.08,seg=10): o=tubo('t',p,g,m,seg,f); P.append(o); return o
# --- Carrocería
perfil=[(2.02,.18),(2.12,.30),(2.13,.80),(2.07,.90),(1.92,.945),(.86,1.015),(.70,1.0),(.62,.985),(-.70,.985),(-.76,.99),(-2.06,.97),(-2.13,.92),(-2.14,.34),(-2.05,.20),(-.9,.12),(.9,.12)]
c=prisma('carro',perfil,-.8,.8,'pintura')
bm=bmesh.new(); bm.from_mesh(c.data)
for z in (.22,.34,.44,.56,.68,.80,.90):
    bmesh.ops.bisect_plane(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:],plane_co=(0,0,z),plane_no=(0,0,1))
for y in (1.95,1.75,1.4,1.0,.62,.2,-.3,-.76,-1.4,-1.9): bmesh.ops.bisect_plane(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:],plane_co=(0,y,0),plane_no=(0,1,0))
def ancho(y,z):
    s=.815-.055*max(0,(.56-z)/.44)**1.5-.075*max(0,(z-.60)/.40)**1.6
    if y>1.2: s-=.085*((y-1.2)/.93)**2.2
    if y<-1.8: s-=.02*((-1.8-y)/.34)**2
    return s
for v in bm.verts: v.co.x=math.copysign(ancho(v.co.y,v.co.z),v.co.x)
bm.to_mesh(c.data); bm.free()
for y in EJ:
    for s in (1,-1): cortar(c,cil('a',(s*.48,y,.0),(s*1.2,y,.0),.690,'plastico',44))
cortar(c,caja('i',(0,-.05,.75),(1.40,1.22,1.12),'plastico',0)); cortar(c,caja('i2',(0,-1.42,1.0),(1.36,1.24,1.10),'plastico',0))
for s in (1,-1):
    for y in (.60,-.56): cortar(c,caja('j',(s*.81,y,.62),(.07,.009,.80),'plastico',0))
    cortar(c,caja('j',(s*.80,.02,.225),(.07,1.16,.009),'plastico',0)); cortar(c,caja('j',(s*.80,-.745,.62),(.09,.012,.9),'plastico',0))
    cortar(c,caja('j',(s*.79,1.42,.905),(.16,1.30,.008),'plastico',0))
F=lambda m,a,b,: franja(c,[(0,0,a),(0,0,b)],(0,0,1),lambda q,n,a=a,b=b:a<q.z<b and abs(n.x)>.75 and abs(q.x)>.70,m)
F('blanco',.60,.655); F('naranja',.545,.60); F('rojo',.49,.545); F('plastico',.10,.245)
bisel(c,.012,2,30); P.append(c)
# --- Capó con doble toma
bm=bmesh.new(); nx,ny=22,14; g=[]
for j in range(ny+1):
    t=j/ny; y=.78+1.26*t; f=[]
    for i in range(nx+1):
        u=-1+2*i/nx; w=ancho(y,.95)-.02; z=1.022-.075*t-.075*max(0,(t-.80)/.20)**2+.030*(1-u*u)
        z+=.038*(1/(1+math.exp((abs(abs(u)-.40)-.20)*46)))*(1-max(0,(t-.70)/.30)**2); f.append(bm.verts.new((u*w,y,z)))
    g.append(f)
for j in range(ny):
    for i in range(nx): bm.faces.new((g[j][i],g[j][i+1],g[j+1][i+1],g[j+1][i]))
bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
if bm.faces[0].normal.z<0: bmesh.ops.reverse_faces(bm,faces=bm.faces)
h=objeto('capo',bm,'pintura'); m=h.modifiers.new('s','SOLIDIFY'); m.thickness=.03; aplicar(h); bisel(h,.007,2,50); P.append(h)
for s in (1,-1):
    for k in range(5): P.append(caja('rej',(s*.29,1.10+k*.055,1.070-.0035*k),(.20,.030,.012),'plastico',.004,1,rot=(radians(-18),0,0)))
    T([(s*.52,1.90,.955),(s*.52,1.96,.985),(s*.52,2.02,.945)],.008,'claro',.02,8)
P.append(pegar(rotulo('33',.26,'plastico',(0,1.62,2),Matrix.Rotation(pi,4,'Z'),0),h,(0,0,-1)))
# --- Cabina: cascarón con ventanas
def tronco(n,b,t,m):
    "b,t: (y0,y1,semiancho,z)"
    bm=bmesh.new(); v=[bm.verts.new((sx*q[2],q[i],q[3])) for q in (b,t) for sx,i in ((-1,0),(1,0),(1,1),(-1,1))]
    for f in ((0,1,2,3),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)): bm.faces.new([v[i] for i in f])
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces); return objeto(n,bm,m,False)
def trapecio(n,q,y0,y1):
    bm=bmesh.new(); a=[bm.verts.new((x,y0,z)) for x,z in q]; b=[bm.verts.new((x,y1,z)) for x,z in q]; bm.faces.new(a); bm.faces.new(b); k=len(q)
    for i in range(k): bm.faces.new((a[i],b[i],b[(i+1)%k],a[(i+1)%k]))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces); return objeto(n,bm,'plastico',False)
k=tronco('cab',(.74,-.72,.745,.97),(.27,-.60,.635,1.79),'pintura'); bisel(k,.055,4,30)
cortar(k,tronco('d',(.80,-.67,.70,.90),(.24,-.555,.592,1.745),'plastico'))
cortar(k,prisma('v',[(.50,1.03),(.135,1.665),(.09,1.70),(-.46,1.70),(-.50,1.665),(-.57,1.03)],-1,1,'plastico'))
cortar(k,trapecio('v',[(-.655,1.045),(.655,1.045),(.565,1.69),(-.565,1.69)],.20,1.2)); cortar(k,trapecio('v',[(-.58,1.13),(.58,1.13),(.52,1.62),(-.52,1.62)],-1.2,-.40))
bisel(k,.006,2,40); P.append(k)
bm=bmesh.new(); bm.faces.new([bm.verts.new(q) for q in ((-.675,.690,1.035),(.675,.690,1.035),(.575,.312,1.695),(-.575,.312,1.695))]); P.append(objeto('luna',bm,'cristal'))
for x in (-.36,.06): T([(x,.735,1.03),(x+.03,.70,1.06),(x+.34,.665,1.12)],.006,'plastico',.02,6)
P.append(pegar(rotulo('33',.52,'plastico',(0,-.16,2.4),Matrix.Identity(4),0),k,(0,0,-1)))
# visera, barra de luces y antenas
P+=barra_led(.23,1.875,1.14,15)
for s in (1,-1): P.append(caja('sop',(s*.44,.20,1.815),(.05,.05,.08),'metal',.008,2))
T([(-.55,-.52,1.78),(-.56,-.56,2.0),(-.58,-.72,2.45)],.005,'plastico',.1,6)
# --- Frontal
P.append(caja('parr',(0,2.125,.62),(1.20,.05,.27),'plastico',.035,3))
for z in (.545,.595,.645,.695): P.append(caja('lam',(0,2.150,z),(.70,.022,.016),'metal',.005,2))
P.append(rotulo('ISLAND RACE',.105,'blanco',(0,2.166,.62),RF,.006))
for s in (1,-1):
    P.append(caja('caj',(s*.505,2.128,.62),(.27,.06,.22),'metal',.03,3)); P+=faro(s*.505,2.135,.62,.088)
    P.append(caja('int',(s*.690,2.02,.62),(.07,.12,.12),'naranja',.02,3))
q=prisma('def',[(2.10,.10),(2.27,.15),(2.30,.36),(2.24,.41),(2.10,.42)],-.56,.56,'plastico'); P.append(bisel(q,.018,3))
P.append(prisma('chapa',[(2.255,.12),(2.10,-.04),(1.75,-.12),(1.75,-.10),(2.09,-.02),(2.235,.13)],-.40,.40,'claro'))
for s in (1,-1):
    q=prisma('def2',[(2.08,.17),(2.24,.19),(2.27,.36),(2.21,.41),(2.08,.41)],s*.56,s*.94,'plastico')
    for v in q.data.vertices:
        if abs(v.co.x)>.8: v.co.y-=.24; v.co.z+=.05*(v.co.z<.3)
    P.append(bisel(q,.018,3))
    P.append(mover(torno('nie',[(0,.0),(.02,.05),(.05,.058),(.055,.050)],'metal',22),(s*.42,2.265,.28),rz=pi/2)); P.append(mover(torno('nil',[(.050,.0),(.042,.05)],'luz',20),(s*.42,2.265,.28),rz=pi/2))
    T([(s*.20-.03,2.28,.20),(s*.20-.035,2.36,.195),(s*.20+.035,2.36,.195),(s*.20+.03,2.28,.20)],.013,'naranja',.04)
    T([(s*.30,2.20,.40),(s*.30,2.235,.86)],.024,'metal',0)
T([(-.62,2.05,.41),(-.58,2.235,.52),(-.52,2.24,.84),(-.44,2.235,.90),(.44,2.235,.90),(.52,2.24,.84),(.58,2.235,.52),(.62,2.05,.41)],.027,'metal',.08,12)
# --- Aletas anchas del color de la carrocería, con reborde negro
P+=aletas(EJ,'pintura',.665,.70,1.10,2.7,-8,188,'plastico')
for y in EJ:
    for s in (1,-1):
        for i in range(6):
            a=radians(20+28*i); ca,sa=cos(a),sin(a); e=(abs(ca)**2.7+abs(sa)**2.7)**(-1/2.7)*.703; P.append(mover(torno('torn',[(0,.011),(.006,.010),(.009,0)],'plastico',8),(s*.865,y+ca*e,sa*e),rx=a-pi/2)) if 0 else None
# --- Laterales
for s in (1,-1):
    R=RD if s>0 else RI
    P.append(caja('tir',(s*.808,-.42,.80),(.026,.16,.032),'plastico',.008,2))
    P.append(pegar(rotulo('33',.40,'plastico',(s*1.3,.02,.46),R,0),c,(-s,0,0),.04,.005)); P.append(pegar(rotulo('33',.40,'blanco',(s*1.3,.02+s*.012,.472),R,0),c,(-s,0,0),.04,.009))
    P.append(pegar(rotulo('ISLAND RACE',.115,'blanco',(s*1.3,-1.42,.855),R,0),c,(-s,0,0),.04))
    T([(s*.66,.66,.10),(s*.90,.58,.03),(s*.90,-.58,.03),(s*.66,-.66,.10)],.038,'metal',.10,12); P.append(caja('pisa',(s*.90,0,.068),(.10,.74,.012),'plastico',.005,1))
    T([(s*.70,.52,1.02),(s*.86,.50,1.08),(s*.92,.50,1.12)],.014,'plastico',.03,8); P.append(caja('ret',(s*.95,.50,1.19),(.17,.08,.19),'plastico',.03,3)); P.append(caja('esp',(s*.95,.458,1.19),(.14,.004,.155),'claro',.01,2))
    T([(s*.60,-.30,.0),(s*.80,-.52,-.02),(s*.93,-.62,.0)],.040,'claro',.10,12)
# --- Interior
P.append(caja('suelo',(0,-.05,.20),(1.38,1.18,.02),'plastico',0)); P.append(caja('tunel',(0,-.05,.30),(.18,1.05,.20),'plastico',.03,3))
P.append(prisma('salp',[(.60,.72),(.62,1.0),(.42,1.02),(.33,.95),(.36,.72)],-.68,.68,'plastico')); bisel(P[-1],.025,3)
P+=asiento(-.34,-.24,.44)+asiento(.34,-.24,.44); P+=volante(-.34,.17,.93)
T([(.0,.12,.38),(.0,.08,.58)],.012,'metal',0,8); P.append(caja('pomo',(0,.075,.60),(.045,.045,.055),'naranja',.015,3))
for s in (1,-1): T([(s*.60,-.52,.25),(s*.60,-.54,1.10),(s*.53,-.50,1.66),(0,-.50,1.69)],.022,'metal',.08)
T([(-.60,-.54,1.0),(.60,-.54,1.0)],.02,'metal',0)
# --- Caja: arco, rueda, bidones, caja de herramientas
P.append(caja('fon',(0,-1.42,.46),(1.35,1.24,.02),'plastico',0))
for i in range(9): P.append(caja('ner',(-.56+.14*i,-1.42,.474),(.05,1.20,.014),'plastico',.004,1))
for s in (1,-1):
    T([(s*.62,-.86,.48),(s*.60,-.88,1.40),(s*.54,-.88,1.50),(0,-.88,1.50)],.034,'metal',.12,12); T([(s*.58,-.90,1.42),(s*.62,-1.90,.99)],.028,'metal',0,12)
    T([(s*.60,-.88,1.05),(s*.62,-1.42,.98)],.02,'metal',0); T([(s*.56,-.88,1.46),(-s*.60,-.88,1.02)],.02,'metal',0)
    P+=[mover(o,(0,0,0)) for o in []]
    T([(s*.76,-.80,.995),(s*.755,-2.04,.985)],.022,'plastico',0)
    G=[torno('f',[(-.05,.055),(.0,.078),(.025,.080),(.028,.072)],'plastico',22),torno('fl',[(.024,0),(.018,.07)],'claro',22),torno('fz',[(.026,0),(.024,.035)],'luz',16)]
    for x in (.18,.42): P+=[mover(copia(g),(s*x,-.86,1.59),rz=pi/2) for g in G]
    for g in G: bpy.data.objects.remove(g)
    P.append(caja('bid',(s*.52,-1.86,.70),(.19,.34,.44),'naranja' if s>0 else 'arena',.04,4)); P.append(caja('bidt',(s*.52,-1.76,.935),(.06,.06,.05),'plastico',.012,2))
P.append(caja('herr',(0,-1.02,.62),(1.02,.24,.28),'claro',.02,2)); P.append(caja('herr2',(0,-1.02,.775),(1.04,.26,.035),'metal',.01,2))
# --- Zaga
P.append(caja('port',(0,-2.145,.69),(1.26,.03,.44),'pintura',.014,3)); P.append(caja('tir',(0,-2.165,.86),(.20,.02,.045),'plastico',.01,2))
P.append(rotulo('ISLAND RACE',.215,'blanco',(0,-2.163,.665),RT,.005))
for s in (1,-1):
    P.append(caja('pil',(s*.715,-2.135,.70),(.11,.07,.38),'plastico',.018,3)); P.append(caja('pr',(s*.715,-2.172,.775),(.082,.014,.18),'rojo',.008,2)); P.append(caja('pn',(s*.715,-2.172,.635),(.082,.014,.07),'naranja',.008,2)); P.append(caja('pb',(s*.715,-2.172,.560),(.082,.014,.05),'blanco',.008,2))
    T([(s*.34-.03,-2.27,.22),(s*.34-.03,-2.36,.21),(s*.34+.03,-2.36,.21),(s*.34+.03,-2.27,.22)],.013,'naranja',.03)
q=prisma('deft',[(-2.10,.13),(-2.26,.15),(-2.30,.32),(-2.24,.38),(-2.10,.38)],-.90,.90,'plastico'); P.append(bisel(q,.018,3))
P.append(caja('matr',(0,-2.300,.255),(.42,.010,.10),'blanco',.004,1)); P.append(rotulo('ISLA 33',.092,'plastico',(0,-2.3065,.255),RT))
# --- Bajos y suspensión
for s in (1,-1): P.append(caja('lar',(s*.36,0,.06),(.09,4.1,.12),'metal',.015,2))
P.append(caja('mot',(0,1.35,.30),(.70,.95,.44),'plastico',.04,2)); P.append(cil('cardan',(0,1.4,.0),(0,-1.3,.0),.035,'claro',12)); P.append(caja('dep',(.0,-.2,.03),(.55,.8,.18),'plastico',.03,2))
for y in EJ:
    P.append(cil('eje',(-VIA+.1,y,0),(VIA-.1,y,0),.052,'metal',16)); P.append(mover(torno('dif',[(-.16,.05),(-.11,.13),(0,.165),(.11,.13),(.16,.05)],'naranja',22),(0,y,0)))
    for s in (1,-1):
        T([(s*.62,y,-.05),(s*.40,y-math.copysign(.78,y),.04)],.028,'metal',0); P+=amortiguador((s*.66,y+.11,.03),(s*.56,y+.13,.60),.056,7,'rojo'); P+=amortiguador((s*.70,y-.12,.03),(s*.58,y-.16,.60),.042,7,'naranja')
ru=rueda(.56,'pickup','naranja','metal','claro',24)
cerrar(P,ru,(0,-1.50,.92),Matrix.Rotation(radians(14),4,'X')@Matrix.Rotation(-pi/2,4,'Y'),.78,'pickup')
