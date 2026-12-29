from taller import *
from mathutils import noise
import random
limpiar()
# material: (color por vértice en sRGB)
COL={'cal':(.95,.93,.87),'mares':(.80,.66,.45),'teja':(.71,.40,.26),'verde':(.17,.37,.28),'madera':(.42,.33,.24),'acebuche':(.50,.41,.31),'piedra':(.80,.75,.65),'oscuro':(.07,.07,.08),
 'grafito':(.15,.17,.19),'azul':(.05,.36,.53),'naranja':(1.0,.46,.10),'claro':(.95,.93,.88),'acero':(.55,.57,.59),'paja':(.86,.70,.33),'red':(.93,.91,.84),'vaca':(1,1,1)}
for k,c in COL.items(): mat(k,tuple(x**2.2 for x in c),.8)
rnd=random.Random(4); FIN=[]
def pintar(o,fn=None):
    me=o.data; a=me.color_attributes.new('Col','FLOAT_COLOR','CORNER')
    for p in me.polygons:
        c=COL[me.materials[p.material_index].name] if me.materials[p.material_index] else (1,1,1)
        for l in p.loop_indices: d=fn(me.vertices[me.loops[l].vertex_index].co,c,me.materials[p.material_index].name) if fn else c; a.data[l].color=(*d,1)
    me.color_attributes.active_color=a
def cuadricula(o,paso):
    bm=bmesh.new(); bm.from_mesh(o.data)
    for e in range(3):
        v=[q.co[e] for q in bm.verts]; c=min(v)+paso; no=Vector([1 if i==e else 0 for i in range(3)])
        while c<max(v)-.05: bmesh.ops.bisect_plane(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:],plane_co=no*c,plane_no=no); c+=paso
    bm.to_mesh(o.data); bm.free(); return o
def acabar(P,n,ao=.75,suelo=True,dist=None):
    o=unir(P,n); pintar(o); FIN.append((o,ao,suelo)); print(n,tris(o)); return o
def tejado(x0,x1,y0,y1,z0,z1,paso=.40):
    "vertiente de tejas curvas de (y0,z0) alero a (y1,z1) cumbrera"
    bm=bmesh.new(); nx=int(round((x1-x0)/paso)); L=math.hypot(y1-y0,z1-z0); filas=max(2,int(L/.62)); K=4; ny,nz=-(z1-z0)/L*(1 if y1>y0 else -1),abs(y1-y0)/L
    for f in range(filas):
        an=[]
        for t,alza in ((f/filas,.055),((f+1.12)/filas,.0)):
            t=min(t,1); an.append([bm.verts.new((x0+(x1-x0)*i/(nx*K),y0+(y1-y0)*t+ny*(alza+.075*abs(sin(pi*i/K))),z0+(z1-z0)*t+nz*(alza+.075*abs(sin(pi*i/K))))) for i in range(nx*K+1)])
        for i in range(nx*K): bm.faces.new((an[0][i],an[0][i+1],an[1][i+1],an[1][i]))
    bm.normal_update()
    if sum(p.normal.z for p in bm.faces)<0: bmesh.ops.reverse_faces(bm,faces=bm.faces)
    o=objeto('tej',bm,'teja'); o.data.set_sharp_from_angle(angle=radians(50)); return o
def hueco(casa,P,x,z,w,h,lado,ycara,tipo):
    s=lado; cortar(casa,caja('h',(x,ycara*s,z),(w,.50,h),'claro',0))
    P.append(caja('vano',(x,(ycara-.24)*s,z),(w,.04,h),'oscuro' if tipo=='v' else 'madera',0))
    P.append(caja('alf',(x,(ycara+.05)*s,z-h/2-.05),(w+.28,.22,.10),'mares',.015,1)) if tipo=='v' else None
    for e in (1,-1): P.append(caja('jamba',(x+e*(w/2+.08),(ycara+.015)*s,z),(.16,.06,h+.02),'mares',.01,1))
    P.append(caja('dintel',(x,(ycara+.015)*s,z+h/2+.09),(w+.32,.06,.18),'mares',.01,1))
    if tipo=='v':
        for e in (1,-1):
            c=x+e*(w/2+w*.27+.03); P.append(caja('post',(c,(ycara+.075)*s,z),(w*.52,.05,h+.04),'verde',.008,1))
            for k in range(8): P.append(caja('lam',(c,(ycara+.108)*s,z-h/2+.12+k*(h-.2)/7),(w*.40,.025,.05),'verde',0,rot=(radians(35*s),0,0)))
        P.append(caja('cruz',(x,(ycara-.20)*s,z),(.05,.04,h),'claro',0)); P.append(caja('cruz',(x,(ycara-.20)*s,z+.1),(w,.04,.05),'claro',0))
    else:
        for k in range(5): P.append(caja('tab',(x-w/2+w*(k+.5)/5,(ycara-.20)*s,z),(w/5-.02,.05,h),'verde',.006,1))
# --- Casa (lloc): cuerpo, anejo, porche de arcos
P=[]
c=prisma('casa',[(-4,-.8),(4,-.8),(4,5.7),(0,7.62),(-4,5.7)],-6.5,6.5,'cal'); a=prisma('anejo',[(-3.8,-.8),(2.2,-.8),(2.2,3.7),(-.8,5.0),(-3.8,3.7)],6.4,12,'cal')
for lado in (1,-1):
    for x in (-4.4,0,4.4): hueco(c,P,x,4.1,1.0,1.4,lado,4,'v')
    for x in (-4.4,4.4): hueco(c,P,x,1.45,1.0,1.4,lado,4,'v')
    hueco(c,P,0,1.12,1.4,2.3,lado,4,'p')
hueco(a,P,9.2,1.6,1.0,1.2,-1,3.8,'v')
P+= [cuadricula(c,.8),cuadricula(a,.8)]
P+= [tejado(-6.8,6.8,-4.45,0,5.50,7.70),tejado(-6.8,6.8,4.45,0,5.50,7.70),tejado(6.5,12.3,-4.2,-.8,3.55,5.08),tejado(6.5,12.3,2.6,-.8,3.55,5.08)]
for x0,x1,y,z in ((-6.85,6.85,0,7.78),(6.5,12.35,-.8,5.16)):
    for k in range(int((x1-x0)/.5)): P.append(cil('cumb',(x0+k*.5,y,z),(x0+k*.5+.56,y,z+.02),.15,'teja',10))
P.append(caja('chim',(3.6,1.4,7.75),(.8,.8,1.7),'cal',.03,2)); P.append(caja('chimt',(3.6,1.4,8.66),(1.05,1.05,.12),'teja',.02,1))
for y in (4.03,-4.03): P.append(cuadricula(caja('zoc',(0,y,.15),(13.1,.10,1.1),'piedra',.02,1),.9))
# porche
fr=caja('porche',(-.2,-6.55,1.45),(9.4,.42,3.7),'cal',0)
for x in (-3.3,-.2,2.9): cortar(fr,unir([caja('h',(x,-6.55,.70),(2.2,1,2.4),'cal',0),cil('h',(x,-7.1,1.85),(x,-6,1.85),1.1,'cal',28)],'h') if 0 else caja('h',(x,-6.55,.65),(2.2,1,2.4),'cal',0)); cortar(fr,cil('h',(x,-7.1,1.84),(x,-6,1.84),1.099,'cal',28))
P.append(cuadricula(fr,.7))
for x in (-4.72,4.32): q=caja('lat',(x,-5.3,1.3),(.36,2.6,3.4),'cal',0); P.append(cuadricula(q,.8))
P.append(tejado(-5.2,4.8,-7.0,-3.95,3.20,4.02)); P.append(caja('losa',(-.2,-5.6,-.05),(9.8,3.2,.22),'mares',.03,1))
for x in (-4.4,4.1): P.append(mover(torno('mac',[(.0,.0),(.0,.24),(.42,.34),(.46,.36),(.46,.28),(.40,.0)],'teja',18),(x,-7.35,-.02),ry=-pi/2)); b=caja('pl',(x,-7.35,.75),(.6,.6,.7),'verde',.2,3); P.append(b)
acabar(P,'casa')
# --- Barrera menorquina de acebuche entre dos pilares encalados
P=[]
for s in (1,-1): P.append(cuadricula(caja('pil',(s*1.85,0,.55),(.55,.55,2.1),'cal',.05,2),.5)); P.append(caja('cap',(s*1.85,0,1.66),(.68,.68,.14),'mares',.03,2))
W=lambda x,z:.045*sin(x*2.7+z*5)+.03*sin(x*6+z*3)
for z in (.22,.50,.80,1.10,1.40): P.append(tubo('l',[(x,.02*sin(x*4+z*9),z+W(x,z)+.05*(x+1.5)*.3) for x in [-1.5+3*i/9 for i in range(10)]],.030,'acebuche',8,0))
for x in (-1.45,1.45,0): P.append(tubo('v',[(x+W(z,x),-.045,z) for z in (.08,.4,.8,1.2,1.62)],.040,'acebuche',8,0))
P.append(tubo('d',[(-1.4,-.08,.2),(-.6,-.09,.75),(.3,-.08,1.12),(1.35,-.08,1.5)],.032,'acebuche',8,.2)); P.append(tubo('d',[(-1.4,.06,1.45),(-.2,.07,1.0),(1.4,.06,.2)],.028,'acebuche',8,.2))
acabar(P,'barrera')
# --- Talayot
P=[]; z=-.9; cap=0
while z<5.7:
    h=.62+rnd.random()*.22; r=6.35-.40*(z+.9)*.98; nb=int(2*pi*r/(1.05+rnd.random()*.35))
    for i in range(nb):
        an=2*pi*(i+rnd.random()*.18+.5*(cap%2))/nb
        if abs(math.atan2(sin(an+pi/2),cos(an+pi/2)))<.13 and z<1.0: continue
        b=caja('b',(0,0,0),(.9+rnd.random()*.3,2*pi*r/nb*.99,h*1.03),'piedra',.09,1); 
        for v in b.data.vertices: v.co+=Vector([rnd.uniform(-.06,.06) for _ in range(3)])
        b.data.transform(Matrix.Rotation(an,4,'Z')@Matrix.Translation((r-.35+rnd.uniform(-.07,.07),0,z+h/2))@Matrix.Rotation(rnd.uniform(-.05,.05),4,'X')); P.append(b)
    z+=h; cap+=1
P.append(cil('nuc',(0,0,-1),(0,0,5.5),5.5,'piedra',24,r2=3.1)); P.append(caja('ent',(0,-5.75,.1),(1.2,1.2,1.7),'oscuro',0)); P.append(caja('dint',(0,-6.05,1.25),(2.1,.9,.45),'piedra',.09,1))
for i in range(9): an=rnd.random()*6.28; q=6.6+rnd.random()*2; b=caja('s',(q*cos(an),q*sin(an),.05),(.9,.7,.6),'piedra',.12,1,rot=(rnd.random(),rnd.random(),rnd.random())); P.append(b)
acabar(P,'talayot')
# --- Arco de salida
P=[]
def celosia(a,b,l,m,n):
    a,b=Vector(a),Vector(b); d=(b-a); u=d.normalized(); s=Vector((0,1,0)); t=u.cross(s); e=[(s*i+t*j)*l/2 for i,j in ((1,1),(1,-1),(-1,-1),(-1,1))]
    for q in e: P.append(cil('t',a+q,b+q,.045,m,8))
    for k in range(n+1):
        c=a+d*k/n
        for i in range(4):
            P.append(cil('t',c+e[i],c+e[(i+1)%4],.022,m,6))
            if k<n: P.append(cil('t',c+e[i],c+d/n+e[(i+1)%4],.022,m,6))
for s in (1,-1):
    celosia((s*7.6,0,-.2),(s*7.6,0,5.35),.55,'acero',7); P.append(caja('base',(s*7.6,0,.02),(1.5,1.5,.16),'grafito',.03,2))
    P.append(caja('lona',(s*7.6,0,1.7),(.70,.70,2.6),'azul',.03,2)); P.append(caja('l2',(s*7.6,0,3.08),(.72,.72,.16),'naranja',.02,1)); P.append(caja('l3',(s*7.6,0,.33),(.72,.72,.16),'naranja',.02,1))
    P.append(caja('alt',(s*6.75,0,4.62),(.55,.5,.85),'grafito',.05,2)); P.append(mover(torno('con',[(0,.0),(.01,.16),(.03,.2)],'acero',20),(s*6.75,-.26,4.55),rz=-pi/2)); P.append(mover(torno('con',[(0,.0),(.01,.16),(.03,.2)],'acero',20),(s*6.75,.26,4.55),rz=pi/2))
    for k in range(3): P.append(caja('foco',(s*(2.2+1.9*k),-.42,7.12),(.42,.22,.30),'grafito',.03,1)); P.append(caja('fl',(s*(2.2+1.9*k),-.54,7.12),(.34,.02,.22),'claro',0))
celosia((-8,0,6.1),(8,0,6.1),.50,'acero',16)
P.append(caja('pan',(0,0,6.12),(15.4,.60,1.62),'azul',.04,2)); P.append(caja('r1',(0,0,5.24),(15.5,.64,.14),'naranja',.02,1)); P.append(caja('r2',(0,0,7.0),(15.5,.64,.10),'claro',.02,1))
for s in (1,-1):
    for y in (.305,-.305):
        for i in range(3):
            for j in range(4): P.append(caja('aj',(s*(5.9+.36*i),y,5.62+.36*j),(.36,.02,.36),'claro' if (i+j)%2 else 'grafito',0))
acabar(P,'arco',.6)
P=[]
for i in range(24):
    for j in range(4): P.append(caja('aj',(-5.75+.5*i,-.75+.5*j,.03),(.5,.5,.05),'claro' if (i+j)%2 else 'grafito',0))
acabar(P,'linea',0)
# --- Paneles de curva
for nom,s in (('panel_d',1),('panel_i',-1)):
    P=[]
    for x in (-.62,.62): P.append(cil('p',(x,.07,-.5),(x,.07,1.98),.055,'madera',10,r2=.048,w=.01))
    P.append(caja('marco',(0,0,1.45),(1.92,.06,1.02),'claro',.05,3)); P.append(caja('tab',(0,-.028,1.45),(1.80,.03,.90),'naranja',.04,3))
    for x in (-.42,.18):
        q=[(-.20,.31),(.04,.31),(.27,0),(.04,-.31),(-.20,-.31),(.03,0)]; bm=bmesh.new(); f=[[bm.verts.new((s*(x+.09+a),y,1.45+b)) for a,b in q] for y in (-.062,-.04)]
        for a,b,c,d in ((0,1,2,5),(5,2,3,4)): bm.faces.new([f[0][k] for k in (a,b,c,d)])
        for k in range(6): bm.faces.new((f[0][k],f[1][k],f[1][(k+1)%6],f[0][(k+1)%6]))
        bmesh.ops.recalc_face_normals(bm,faces=bm.faces); P.append(objeto('fl',bm,'claro',False))
    for x in (-.62,.62):
        for z in (1.12,1.78): P.append(cil('t',(x,-.06,z),(x,-.045,z),.022,'acero',8))
    acabar(P,nom,.5)
# --- Bala redonda de paja con malla
r=random.Random(2); pf=[(-.62,.0),(-.63,.18),(-.60,.22),(-.63,.36),(-.60,.40),(-.62,.56),(-.55,.66),(-.45,.69),(.45,.69),(.55,.66),(.62,.56),(.60,.40),(.63,.36),(.60,.22),(.63,.18),(.62,0)]
b=torno('bala',pf,'paja',36)
for v in b.data.vertices: v.co+=Vector((r.uniform(-.018,.018),r.uniform(-.018,.018),r.uniform(-.018,.018)))
P=[b]
for x in (-.40,-.13,.13,.40): P.append(torno('cu',[(x-.012,.688),(x,.706),(x+.012,.688)],'red',36))
for k in range(150):
    an=r.random()*6.28; q=.69; x=r.uniform(-.55,.55); a=Vector((x,q*cos(an),q*sin(an))); d=Vector((r.uniform(-.12,.12),r.uniform(-.1,.1),r.uniform(-.1,.1)))+a.normalized()*.03; d.x+=0
    P.append(cil('br',a,a+d,.006,'paja',3))
o=acabar([mover(q,(0,0,.64)) for q in P],'bala',.7)
# --- Bandera de control tipo vela
P=[tubo('m',[(0,0,-.3),(0,0,3.2),(.10,0,4.1),(.42,0,4.62),(.80,0,4.66)],.030,'acero',8,.4),caja('pie',(0,0,.03),(.6,.6,.08),'grafito',.02,1)]
bm=bmesh.new(); f=[]
for i in range(17):
    t=i/16; z=.75+3.85*t; x0=.03+(.0 if z<3.2 else .42*((z-3.2)/1.42)**2); x1=.88-.10*t*0+.0-(.0 if z>1.35 else (1.35-z)*.75)
    f.append([bm.verts.new((x0+(x1-x0)*u,.05*sin(z*2.2+u*2)*u,z)) for u in (0,.33,.66,1)])
for i in range(16):
    for j in range(3): bm.faces.new((f[i][j],f[i][j+1],f[i+1][j+1],f[i+1][j]))
o=objeto('vela',bm,'naranja'); franja(o,[(0,0,1.7),(0,0,2.0),(0,0,3.3),(0,0,3.45)],(0,0,1),lambda c,n:1.7<c.z<2.0 or 3.3<c.z<3.45,'claro'); m=o.modifiers.new('s','SOLIDIFY'); m.thickness=.012; P.append(aplicar(o))
acabar(P,'bandera',.3)
# --- Vacas frisonas
def elipse(n,claves,pasos=5): # (y,z,rx,rz)
    bm=bmesh.new(); an=[]; T=(len(claves)-1)*pasos
    for i in range(T+1):
        y,z,a,b,x=(_cr([(*c,0)[:5] if len(c)==4 else c for c in claves],i/pasos)); an.append([bm.verts.new((x+max(a,.01)*cos(2*pi*k/14),y,z+max(b,.01)*sin(2*pi*k/14))) for k in range(14)])
    for i in range(T):
        for k in range(14): bm.faces.new((an[i][k],an[i][(k+1)%14],an[i+1][(k+1)%14],an[i+1][k]))
    bm.faces.new(an[0]); bm.faces.new(an[-1]); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); return objeto(n,bm,'vaca')
from taller import _cr
def pata(x,y,z,s):
    pts=[((x*.85,y,z),.15),((x,y+.02*s,.62),.105),((x,y-.03*s,.50),.075),((x,y-.01,.30),.052),((x,y,.13),.060),((x,y+.03,.0),.078)]
    return [cil('p',a,b,ra,'vaca',12,r2=rb) for (a,ra),(b,rb) in zip(pts,pts[1:])]+[(lambda bm:objeto('e',bm,'vaca'))(esfera(a,ra)) for a,ra in pts[1:5]]
def esfera(c,r,e=(1,1,1)):
    bm=bmesh.new(); bmesh.ops.create_uvsphere(bm,u_segments=14,v_segments=9,radius=r); bmesh.ops.scale(bm,vec=e,verts=bm.verts); bmesh.ops.translate(bm,vec=c,verts=bm.verts); return bm
def vaca(nom,pasta,sem):
    Q=[elipse('cu',[(-.92,1.12,.14,.20),(-.84,1.08,.27,.33),(-.45,1.02,.34,.37),(.05,.98,.38,.40),(.45,1.04,.32,.38),(.70,1.10,.24,.33),(.86,1.14,.15,.24)])]
    for x in (.21,-.21): Q+=pata(x,.60,.95,1)+pata(x,-.72,.95,-1)
    Q.append(objeto('ub',esfera((0,-.48,.66),.19,(1,1.1,.8)),'vaca'))
    if pasta: cu=[(.72,1.12,.16,.25),(1.00,.92,.12,.18),(1.22,.62,.105,.15),(1.34,.42,.11,.14)]; H=Vector((0,1.40,.30)); an=radians(-68)
    else: cu=[(.70,1.14,.16,.25),(.95,1.28,.12,.19),(1.12,1.42,.105,.15),(1.20,1.48,.10,.13)]; H=Vector((0,1.26,1.50)); an=radians(-24)
    Q.append(elipse('ne',cu)); M=Matrix.Translation(H)@Matrix.Rotation(an,4,'X')
    hd=elipse('ca',[(-.12,.02,.09,.10),(0,.02,.125,.135),(.16,-.01,.105,.115),(.32,-.03,.082,.088),(.42,-.03,.088,.082),(.47,-.03,.05,.05)]); hd.data.transform(M); Q.append(hd)
    u=unir(Q,'v'); m=u.modifiers.new('r','REMESH'); m.mode='VOXEL'; m.voxel_size=.022; m2=u.modifiers.new('s','SMOOTH'); m2.factor=.6; m2.iterations=5; aplicar(u)
    m=u.modifiers.new('d','DECIMATE'); m.ratio=4200/max(1,tris(u)); aplicar(u)
    for p in u.data.polygons: p.use_smooth=True
    E=[]
    for s in (1,-1):
        o=objeto('or',esfera((s*.20,.0,.05),.10,(1.15,.35,.6)),'vaca'); o.data.transform(M@Matrix.Rotation(radians(-s*18),4,'Y')); E.append(o)
        o=cil('cu',(s*.07,.0,.12),(s*.13,.02,.21),.022,'claro',7,r2=.006); o.data.transform(M); E.append(o)
        o=objeto('oj',esfera((s*.108,.13,.045),.022),'oscuro'); o.data.transform(M); E.append(o)
        o=objeto('na',esfera((s*.035,.455,-.02),.016),'oscuro'); o.data.transform(M); E.append(o)
    E.append(tubo('co',[(0,-.90,1.30),(0,-1.00,1.22),(.02,-1.02,.85),(.0,-1.0,.62)],.020,'vaca',8,.1)); E.append(objeto('pl',esfera((0,-1.0,.54),.05,(1,1,1.9)),'oscuro'))
    o=unir([u]+E,nom); Mi=M.inverted()
    def color(v,c,m):
        if m!='vaca': return c
        h=Mi@v; b=(.95,.93,.88); ne=(.10,.09,.09); cab=(h-Vector((0,.15,0))).length<.42 and h.y>-.16
        k=noise.noise(v*1.55+Vector((sem,sem*2.1,0)))+.35*noise.noise(v*4+Vector((sem,0,0)))
        if cab:
            if h.y>.385: return (.80,.58,.53)
            return b if abs(h.x)<.035+.02*h.y and h.z>0 else ne
        if v.z<.075: return (.16,.14,.12)
        if v.z<.42: return b
        if (v-Vector((0,-.48,.64))).length<.19 and v.z<.66: return (.86,.66,.60)
        return ne if k>-.02 else b
    pintar(o,color); FIN.append((o,.7,True)); print(nom,tris(o)); l=copia(o); l.name=l.data.name=nom+'_lejos'; m=l.modifiers.new('d','DECIMATE'); m.ratio=.14; aplicar(l); FIN.append((l,0,False))
vaca('vaca_a',False,3.7); vaca('vaca_b',True,9.2)
# --- Sombra de contacto en los vértices
s=bpy.context.scene; bpy.ops.preferences.addon_enable(module='cycles'); s.render.engine='CYCLES'; s.cycles.samples=64; w=bpy.data.worlds.new('w'); s.world=w; w.light_settings.distance=2.5
pl=caja('suelo',(0,0,-.03),(60,60,.02),'claro',0)
for o,_,_ in FIN: o.hide_render=True
for o,k,su in FIN:
    if not k: continue
    o.hide_render=False; pl.hide_render=not su; me=o.data; a=me.color_attributes.new('ao','FLOAT_COLOR','CORNER'); me.color_attributes.active_color=a; me.color_attributes.render_color_index=me.color_attributes.find('ao'); activar(o)
    bpy.ops.object.bake(type='AO',target='VERTEX_COLORS'); a=me.color_attributes['ao']; b=me.color_attributes['Col']
    for i in range(len(b.data)):
        q=(1-k+k*min(1,a.data[i].color[0]*1.08))**.55; c=b.data[i].color; b.data[i].color=(c[0]*q,c[1]*q,c[2]*q,1)
    me.color_attributes.remove(a); me.color_attributes.active_color=me.color_attributes['Col']; me.color_attributes.render_color_index=0; o.hide_render=True
bpy.data.objects.remove(pl); bpy.ops.object.select_all(action='DESELECT')
for o,_,_ in FIN: o.hide_render=False; o.select_set(True)
bpy.ops.wm.save_as_mainfile(filepath='/home/claude/blender/decorado.blend')
bpy.ops.export_scene.gltf(filepath='decorado.glb',use_selection=True,export_materials='EXPORT',export_vertex_color='ACTIVE',export_texcoords=False)
