from util import *
limpiar()
mat('pintura',(.13,.19,.10),.32,.25,Coat_Weight=.8,Coat_Roughness=.08)
mat('plastico',(.028,.030,.032),.72); mat('metal',(.10,.105,.11),.42,.85); mat('claro',(.55,.56,.57),.3,1)
mat('goma',(.022,.022,.023),.88); mat('cristal',(.55,.65,.66),.04,0,Transmission_Weight=1.0,Alpha=.25); mat('lente',(.9,.92,.95),.06,0,Alpha=.3)
mat('luz',(1,.95,.82),.3,0,Emission_Color=(1,.93,.78,1),Emission_Strength=2.5); mat('rojo',(.55,.01,.01),.25,0,Emission_Color=(1,.02,.01,1),Emission_Strength=.8)
mat('naranja',(.85,.20,.03),.45); mat('tela',(.05,.052,.055),.92); mat('blanco',(.86,.85,.80),.5); mat('arena',(.52,.42,.28),.85)
P=[]; EJ=[1.34,-1.24]; RA=.54; VIA=.94
# --- Carrocería
perfil=[(1.80,.10),(1.93,.30),(1.92,.70),(1.86,.78),(.66,.86),(.52,.86),(.44,.70),(.36,.66),(-.40,.66),(-.50,.72),(-.58,.88),(-1.80,.86),(-1.87,.78),(-1.88,.28),(-1.76,.10)]
c=prisma('carro',perfil,-.76,.76,'pintura')
bm=bmesh.new(); bm.from_mesh(c.data)
for z in (.24,.50,.62):
    bmesh.ops.bisect_plane(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:],plane_co=(0,0,z),plane_no=(0,0,1))
def ancho(y,z):
    s=.70+.075*min(1,max(0,(z-.10)/.4)) if z<.5 else .775-.10*(z-.5)
    if y>1.0: s-=.05*((y-1.0)/.93)**2
    return s
for v in bm.verts: v.co.x=math.copysign(ancho(v.co.y,v.co.z),v.co.x)
bm.to_mesh(c.data); bm.free()
for y in EJ:
    for s in (1,-1): cortar(c,cil('a',(s*.46,y,.0),(s*1.2,y,.0),.655,None,40))
cortar(c,caja('i',(0,-.09,.72),(1.36,1.20,1.12),None,0)); cortar(c,caja('i2',(0,-1.27,.86),(1.30,.94,1.0),None,0))
# Juntas: puertas, portón y aletas
for s in (1,-1):
    for y in (.42,-.46): cortar(c,caja('j',(s*.78,y,.45),(.05,.009,.62),None,0))
    cortar(c,caja('j',(s*.78,-.02,.155),(.05,.88,.009),None,0))
    cortar(c,caja('j',(s*.80,.95,.665),(.12,1.05,.009),None,0))
cortar(c,caja('j',(0,-1.88,.56),(1.16,.05,.44),None,0)) if 0 else None
P.append(bisel(c,.014,3,30))
# Capó abombado, con nervio y rejillas
bm=bmesh.new(); nx,ny=20,14; g=[]
for j in range(ny+1):
    y=.70+1.19*j/ny; f=[]
    for i in range(nx+1):
        u=-1+2*i/nx; w=ancho(y,.8)-.025
        z=.862-.075*(j/ny)+.035*(1-u*u)-(.045*max(0,(j/ny-.86)/.14)**2)
        z+=.040*(1/(1+math.exp((abs(u)-.42)*42)))*(1-max(0,(j/ny-.75)/.25)**2)
        f.append(bm.verts.new((u*w,y,z)))
    g.append(f)
for j in range(ny):
    for i in range(nx): bm.faces.new((g[j][i],g[j][i+1],g[j+1][i+1],g[j+1][i]))
bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
if bm.faces[0].normal.z<0: bmesh.ops.reverse_faces(bm,faces=bm.faces)
h=objeto('capo',bm,'pintura'); m=h.modifiers.new('s','SOLIDIFY'); m.thickness=.03; aplicar(h); P.append(bisel(h,.008,2,50))
for s in (1,-1):
    for k in range(6): P.append(caja('rej',(s*.40,1.02+k*.055,.915-.0035*k),(.17,.030,.012),'plastico',.004,1,rot=(radians(-18),0,0)))
    P.append(caja('cierre',(s*.60,1.66,.845),(.035,.09,.02),'plastico',.006,2))
# --- Frontal
P.append(caja('parr',(0,1.915,.53),(1.02,.05,.30),'plastico',.03,3))
for z in (.44,.50,.56,.62): P.append(caja('lam',(0,1.945,z),(.62,.022,.018),'metal',.005,2))
P.append(caja('marco',(0,1.945,.53),(.030,.03,.27),'pintura',.006,2))
for s in (1,-1):
    x=s*.415
    P.append(mover(torno('aro',[(-.02,.118),(.035,.122),(.045,.112),(.03,.098),(-.02,.094)],'metal',36),(x,1.935,.53),rz=pi/2))
    P.append(mover(torno('refl',[(-.02,.0),(-.018,.05),(.01,.096)],'claro',32),(x,1.94,.53),rz=pi/2))
    P.append(mover(torno('drl',[(.018,.094),(.026,.090),(.026,.078),(.018,.074)],'luz',36,True),(x,1.945,.53),rz=pi/2))
    P.append(mover(torno('foco',[(.0,.0),(.022,.02),(.018,.036),(0,.04)],'luz',20),(x,1.945,.53),rz=pi/2))
    P.append(mover(torno('lente',[(.052,.0),(.048,.05),(.032,.099)],'lente',32),(x,1.945,.53),rz=pi/2))
    P.append(caja('int',(s*.60,1.90,.70),(.13,.05,.045),'naranja',.012,2))
# Defensa, cabrestante y argollas
P.append(prisma('def',[(1.94,.04),(2.10,.10),(2.12,.27),(2.06,.31),(1.94,.31)],-.60,.60,'plastico')); bisel(P[-1],.018,3)
for s in (1,-1):
    q=prisma('def2',[(1.92,.10),(2.06,.13),(2.08,.27),(2.02,.31),(1.92,.31)],s*.60,s*.93,'plastico')
    for v in q.data.vertices:
        if abs(v.co.x)>.8: v.co.y-=.20; v.co.z+=.05*(v.co.z<.2)
    P.append(bisel(q,.018,3))
    P.append(mover(torno('niebla',[(0,.0),(.02,.05),(.05,.058),(.055,.050)],'metal',24),(s*.44,2.075,.20),rz=pi/2))
    P.append(mover(torno('nieblal',[(.050,.0),(.042,.05)],'luz',24),(s*.44,2.075,.20),rz=pi/2))
    P.append(tubo('arg',[(s*.27-.03,2.09,.13),(s*.27-.035,2.17,.125),(s*.27+.035,2.17,.125),(s*.27+.03,2.09,.13)],.013,'naranja',10,.04))
P.append(tubo('arco',[(-.40,2.03,.30),(-.36,2.07,.62),(-.26,2.06,.69),(.26,2.06,.69),(.36,2.07,.62),(.40,2.03,.30)],.024,'metal',12,.07))
P.append(cil('cab',(-.13,2.04,.355),(.13,2.04,.355),.052,'metal',18,w=.006)); P.append(cil('cuerda',(-.10,2.04,.355),(.10,2.04,.355),.060,'naranja',18))
P.append(caja('caja',(.19,2.03,.36),(.11,.12,.12),'plastico',.015,2)); P.append(caja('caja',(-.19,2.03,.36),(.09,.11,.11),'plastico',.015,2))
# --- Aletas: perfil barrido alrededor de la rueda
for y in EJ:
    for s in (1,-1):
        bm=bmesh.new(); sec=[(.70,.655),(1.03,.665),(1.065,.655),(1.065,.615),(1.04,.622),(.70,.632)]; an=[]
        for k in range(25):
            a=radians(-14+208*k/24); ca,sa=cos(a),sin(a); e=(abs(ca)**5+abs(sa)**5)**(-1/5)
            an.append([bm.verts.new((s*x,y+ca*r*e,sa*r*e*.985)) for x,r in sec])
        for k in range(24):
            for i in range(6): bm.faces.new((an[k][i],an[k][(i+1)%6],an[k+1][(i+1)%6],an[k+1][i]))
        bm.faces.new(an[0]); bm.faces.new(an[-1][::-1]); bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
        o=objeto('aleta',bm,'plastico'); P.append(bisel(o,.010,2,45))
        for k in range(7):
            a=radians(12+26*k); ca,sa=cos(a),sin(a); e=(abs(ca)**5+abs(sa)**5)**(-1/5)*.668
            P.append(mover(torno('torn',[(0,.012),(.006,.011),(.009,0)],'metal',8),(s*.80,y+ca*e,sa*e*.985),ry=0 if s>0 else pi))
# --- Laterales
for s in (1,-1):
    P.append(caja('tirador',(s*.785,-.34,.55),(.022,.13,.030),'plastico',.008,2)); P.append(caja('bis',(s*.778,.42,.30),(.02,.05,.09),'plastico',.006,2)); P.append(caja('bis',(s*.782,.42,.58),(.02,.05,.07),'plastico',.006,2))
    P.append(caja('moldura',(s*.775,-.02,.235),(.030,.84,.075),'plastico',.012,2))
    P.append(tubo('estribo',[(s*.62,.60,.06),(s*.86,.52,.0),(s*.86,-.50,.0),(s*.62,-.58,.06)],.036,'metal',12,.10))
    P.append(caja('pisa',(s*.86,0,.036),(.09,.62,.012),'plastico',.005,1))
    P.append(tubo('ret',[(s*.70,.56,.86),(s*.86,.54,.94),(s*.90,.54,.98)],.013,'plastico',8,.03)); P.append(caja('retro',(s*.92,.54,1.04),(.17,.07,.13),'plastico',.028,3)); P.append(caja('esp',(s*.92,.503,1.04),(.145,.004,.105),'claro',.01,2))
P.append(tubo('snork',[(.72,1.15,.72),(.80,1.05,.80),(.80,.74,.90),(.755,.38,1.60),(.755,.36,1.66)],.034,'plastico',12,.08)); P.append(caja('toma',(.755,.40,1.71),(.10,.12,.10),'plastico',.02,3))
# --- Parabrisas y jaula
A=[(-.70,.60,.86),(-.64,.24,1.60)]
P.append(tubo('marco',[(-.69,.60,.88),(-.64,.27,1.55),(.64,.27,1.55),(.69,.60,.88)],.028,'plastico',12,.07,True))
bm=bmesh.new(); bm.faces.new([bm.verts.new(q) for q in ((-.67,.585,.91),(.67,.585,.91),(.62,.285,1.525),(-.62,.285,1.525))]); P.append(objeto('luna',bm,'cristal'))
for x in (-.30,.12): P.append(tubo('limpia',[(x,.605,.895),(x+.03,.575,.95),(x+.30,.545,1.01)],.006,'plastico',6,.02))
for s in (1,-1):
    P.append(tubo('jaula',[(s*.66,.55,.60),(s*.66,.52,.90),(s*.61,.20,1.63),(s*.61,-.66,1.63),(s*.66,-1.60,.92),(s*.66,-1.66,.80)],.030,'metal',12,.12))
    P.append(tubo('jaula',[(s*.61,-.62,1.63),(s*.66,-.70,.90),(s*.66,-.70,.40)],.030,'metal',12,.08))
    P.append(tubo('acol',[(s*.61,.10,1.63),(s*.61,-.52,1.63)],.044,'tela',12,0))
for y,z in ((.18,1.63),(-.64,1.63)): P.append(tubo('trav',[(-.61,y,z),(.61,y,z)],.028,'metal',12,0))
P.append(tubo('trav',[(-.66,-.70,1.02),(.66,-.70,1.02)],.024,'metal',10,0)); P.append(tubo('diag',[(-.62,-.66,1.60),(.65,-.70,1.02)],.020,'metal',10,0)); P.append(tubo('diag',[(.62,-.66,1.60),(-.65,-.70,1.02)],.020,'metal',10,0))
# Barra de luces
P.append(caja('barra',(0,.27,1.735),(1.12,.075,.085),'plastico',.015,3))
for i in range(14):
    x=-.494+i*.076; P.append(caja('led',(x,.309,1.735),(.066,.012,.062),'claro',.006,2)); P.append(mover(torno('bomb',[(.012,0),(.008,.016),(0,.021)],'luz',12),(x,.313,1.735),rz=pi/2))
P.append(caja('cub',(0,.322,1.735),(1.08,.006,.070),'lente',0))
for s in (1,-1): P.append(caja('sop',(s*.45,.24,1.675),(.05,.05,.08),'metal',.008,2))
# --- Interior
P.append(caja('suelo',(0,-.09,.17),(1.34,1.16,.02),'plastico',0)); P.append(caja('tunel',(0,-.05,.27),(.18,1.05,.20),'plastico',.03,3))
P.append(prisma('salp',[(.50,.62),(.50,.88),(.36,.90),(.27,.84),(.30,.62)],-.67,.67,'plastico')); bisel(P[-1],.025,3)
P.append(caja('panel',(-.34,.275,.86),(.30,.03,.10),'plastico',.012,2,rot=(radians(-18),0,0))); P.append(caja('pant',(-.34,.256,.862),(.26,.008,.075),'luz',.004,1,rot=(radians(-18),0,0))) if 0 else None
for x in (-.34,.34):
    P.append(caja('asi',(x,-.24,.36),(.46,.48,.13),'tela',.045,4)); P.append(caja('resp',(x,-.50,.72),(.46,.13,.66),'tela',.05,4,rot=(radians(12),0,0))); P.append(caja('cab',(x,-.60,1.10),(.26,.10,.15),'tela',.035,3,rot=(radians(12),0,0)))
    for s in (1,-1): P.append(caja('ore',(x+s*.20,-.45,.70),(.07,.16,.50),'plastico',.03,3,rot=(radians(12),0,0))); 
P.append(cil('col',(-.34,.30,.78),(-.34,.14,.84),.022,'plastico',10))
vol=unir([torno('v',[(.012*cos(t),.165+.014*sin(t)) for t in [2*pi*k/8 for k in range(8)]],'tela',32,True),caja('v2',(0,0,0),(.016,.30,.035),'metal',.004,1),caja('v3',(0,0,-.08),(.016,.035,.16),'metal',.004,1),caja('v4',(0,0,0),(.03,.085,.085),'plastico',.012,2)],'volante')
P.append(mover(vol,(-.34,.12,.85),rz=pi/2,ry=radians(-22)))
P.append(tubo('pal',[(.0,.10,.36),(.0,.06,.52)],.012,'metal',8,0)); P.append(caja('pomo',(0,.055,.54),(.045,.045,.055),'plastico',.015,3))
# --- Zaga: portón, rueda, pilotos, matrícula, carga
P.append(caja('porton',(0,-1.90,.58),(1.18,.03,.46),'pintura',.014,3)); P.append(caja('tir',(.42,-1.925,.70),(.14,.02,.035),'plastico',.008,2))
for s in (1,-1):
    P.append(caja('pil',(s*.685,-1.895,.60),(.105,.05,.27),'plastico',.016,3)); P.append(caja('pilr',(s*.685,-1.922,.65),(.080,.014,.13),'rojo',.008,2)); P.append(caja('piln',(s*.685,-1.922,.52),(.080,.014,.07),'naranja',.008,2))
    P.append(tubo('argt',[(s*.38-.03,-2.0,.16),(s*.38-.03,-2.09,.15),(s*.38+.03,-2.09,.15),(s*.38+.03,-2.0,.16)],.013,'naranja',10,.03))
P.append(prisma('deft',[(-1.86,.08),(-2.0,.10),(-2.03,.24),(-1.98,.29),(-1.86,.29)],-.88,.88,'plastico')); bisel(P[-1],.018,3)
P.append(caja('bidon',(-.36,-1.45,.60),(.17,.36,.46),'naranja',.04,4)); P.append(caja('bidt',(-.36,-1.30,.85),(.06,.06,.05),'plastico',.012,2))
for k in (-1,1): P.append(tubo('asa',[(-.36+k*.045,-1.38,.82),(-.36+k*.045,-1.40,.88),(-.36+k*.045,-1.54,.88),(-.36+k*.045,-1.56,.82)],.011,'naranja',8,.03))
P.append(caja('nev',(.24,-1.42,.55),(.62,.42,.36),'blanco',.035,4)); P.append(caja('nevt',(.24,-1.42,.755),(.64,.44,.065),'metal',.02,3))
P.append(cil('petate',(-.52,-1.00,.52),(.52,-1.00,.52),.13,'arena',20,w=.04))
for x in (-.28,.28): P.append(mover(torno('cor',[(-.02,.134),(.02,.134)],'plastico',24),(x,-1.0,.52)))
# --- Bajos y suspensión
P.append(caja('bast',(0,.05,.06),(.92,3.5,.10),'metal',.02,2)); P.append(caja('mot',(0,1.25,.24),(.80,.95,.40),'plastico',.04,2))
for y in EJ:
    P.append(cil('eje',(-VIA+.1,y,0),(VIA-.1,y,0),.045,'metal',14)); P.append(mover(torno('dif',[(-.15,.04),(-.10,.12),(0,.15),(.10,.12),(.15,.04)],'metal',20),(.10,y,0)))
    for s in (1,-1):
        P.append(tubo('brazo',[(s*.62,y,-.04),(s*.42,y-math.copysign(.62,y),.05)],.026,'metal',10,0))
        P.append(tubo('muelle',[(s*.60+.052*cos(t),y+.10+.052*sin(t),.05+.30*t/(2*pi*6)) for t in [2*pi*6*k/72 for k in range(73)]],.010,'naranja',6,0)); P.append(cil('amor',(s*.60,y+.10,.02),(s*.58,y+.10,.44),.024,'claro',12))
# --- Rótulos
fu=bpy.data.fonts.load('/home/claude/blender/barlow.ttf')
def rotulo(t,tam,m,loc,rot):
    c=bpy.data.curves.new('t','FONT'); c.body=t; c.font=fu; c.size=tam; c.align_x='CENTER'; c.align_y='CENTER'; c.extrude=.0015; c.resolution_u=3
    o=bpy.data.objects.new('t',c); bpy.context.collection.objects.link(o); activar(o); bpy.ops.object.convert(target='MESH'); o=bpy.context.object; o.data.materials.clear(); o.data.materials.append(MATS[m])
    o.data.transform(Matrix.Translation(loc)@rot); P.append(o)
RD=Matrix.Rotation(pi/2,4,'Z')@Matrix.Rotation(pi/2,4,'X'); RI=Matrix.Rotation(-pi/2,4,'Z')@Matrix.Rotation(pi/2,4,'X'); RF=Matrix.Rotation(pi,4,'Z')@Matrix.Rotation(pi/2,4,'X'); RT=Matrix.Rotation(pi/2,4,'X')
for s,R in ((1,RD),(-1,RI)): rotulo('07',.36,'blanco',(s*.7665,.00,.445),R); rotulo('ISLAND RACE',.115,'blanco',(s*.7490,-1.14,.775),R)
P.append(caja('mat',(0,1.99,.0),(.0,.0,.0),'blanco',0)) if 0 else None
P.append(caja('matt',(-.0,-2.036,.19),(.40,.008,.09),'blanco',.004,1)); rotulo('ISLA 07',.085,'plastico',(0,-2.042,.19),RT)
cuerpo=unir(P,'cuerpo')
# --- Rueda (eje X, cara exterior hacia +X)
R=[]
R.append(torno('neu',[(-.13,.30),(-.165,.33),(-.178,.40),(-.168,.47),(-.140,.505),(-.06,.512),(.06,.512),(.140,.505),(.168,.47),(.178,.40),(.165,.33),(.13,.30)],'goma',44))
for k in range(26):
    a=2*pi*k/26
    for s in (1,-1):
        b=a+(pi/26 if s>0 else 0)
        for (x,w,l,d) in ((s*.045,.072,.070,.12),(s*.118,.062,.074,-.10)):
            q=caja('t',(0,0,0),(w,l,.034),'goma',0); mover(q,(x,0,.520),rz=d*s*2); q.data.transform(Matrix.Rotation(b,4,'X')); R.append(q)
        q=caja('h',(0,0,0),(.022,.052,.075),'goma',0); mover(q,(s*.166,0,.478),ry=s*.35); q.data.transform(Matrix.Rotation(b,4,'X')); R.append(q)
R.append(torno('llanta',[(-.13,.305),(-.12,.275),(.03,.262),(.085,.268),(.125,.285),(.135,.302),(.15,.306),(.155,.296),(.140,.280)],'metal',44))
R.append(torno('anillo',[(.142,.312),(.158,.310),(.162,.300),(.156,.284),(.142,.282)],'claro',44))
for k in range(16):
    a=2*pi*k/16; R.append(mover(torno('p',[(0,.0095),(.008,.009),(.010,0)],'metal',6),(.158,.298*cos(a),.298*sin(a))))
for k in range(6):
    a=2*pi*k/6
    for e in (-.13,.13):
        q=prisma('rad',[(.045,.050),(-.045,.050) ,(-.024,.275),(.024,.275)],-.020,.020,'metal')
        for v in q.data.vertices: v.co.x+= .105-.055*(1-(v.co.z-.05)/.225)*.4
        bisel(q,.007,2); q.data.transform(Matrix.Rotation(a+e,4,'X')); R.append(q)
R.append(torno('buje',[(.06,.085),(.118,.080),(.126,.066),(.126,.044),(.142,.040),(.146,.030),(.146,0)],'metal',24)); R.append(torno('tapa',[(.146,.026),(.150,.022),(.150,0)],'naranja',20))
for k in range(6): a=2*pi*(k+.5)/6; R.append(cil('tu',(.12,.058*cos(a),.058*sin(a)),(.138,.058*cos(a),.058*sin(a)),.0095,'claro',6))
R.append(torno('disco',[(.0,.07),(.0,.205),(.018,.205),(.018,.07)],'claro',36)); R.append(torno('fondo',[(-.09,.0),(-.09,.27)],'plastico',24))
rueda=unir(R,'rueda')
rep=copia(rueda); rep.data.transform(Matrix.Translation((.0,-2.06,.62))@Matrix.Rotation(-pi/2,4,'Z')@Matrix.Scale(.80,4)); rep.name='rep'
cuerpo=unir([cuerpo,rep],'cuerpo')
print('TRIS cuerpo',tris(cuerpo),'rueda',tris(rueda))
bpy.ops.wm.save_as_mainfile(filepath='/home/claude/blender/coche.blend')
