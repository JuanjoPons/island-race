"Piezas comunes del buggy y la pickup. +Y es el morro, z=0 la altura del eje."
from util import *
import util
def materiales(pintura):
    limpiar()
    mat('pintura',pintura,.28,.1,Coat_Weight=.8,Coat_Roughness=.08)
    mat('plastico',(.028,.030,.032),.72); mat('metal',(.10,.105,.11),.42,.85); mat('claro',(.55,.56,.57),.3,1)
    mat('goma',(.022,.022,.023),.88); mat('cristal',(.55,.65,.66),.04,0,Alpha=.18); mat('lente',(.9,.92,.95),.06,0,Alpha=.3)
    mat('luz',(1,.95,.82),.3,0,Emission_Color=(1,.93,.78,1),Emission_Strength=2.5); mat('rojo',(.55,.01,.01),.25,0,Emission_Color=(1,.02,.01,1),Emission_Strength=.8)
    mat('naranja',(.85,.20,.03),.45); mat('tela',(.05,.052,.055),.92); mat('blanco',(.86,.85,.80),.5); mat('arena',(.52,.42,.28),.85)
def rr(cx,wb,wt,z0,z1,r,k=4):
    "contorno redondeado (x,z); wb y wt: semianchos abajo y arriba"
    r=min(r,(z1-z0)*.45,wb*.9,wt*.9); q=[]
    for sx,x,z,a0 in ((1,wb,z0,-pi/2),(1,wt,z1,0),(-1,-wt,z1,pi/2),(-1,-wb,z0,pi)):
        for i in range(k+1):
            a=a0+pi/2*i/k; q.append((cx+x-sx*r+r*cos(a),(z+r if z==z0 else z-r)+r*sin(a)))
    return q
def _cr(p,t):
    n=len(p)-1; i=min(int(t),n-1); f=t-i; g=lambda j:p[max(0,min(n,j))]
    a,b,c,d=g(i-1),g(i),g(i+1),g(i+2)
    return [.5*(2*B+(C-A)*f+(2*A-5*B+4*C-D)*f*f+(3*B-A-3*C+D)*f**3) for A,B,C,D in zip(a,b,c,d)]
def loft(n,claves,m,pasos=6,k=4):
    "claves (y,cx,wb,wt,z0,z1,r)"
    bm=bmesh.new(); T=(len(claves)-1)*pasos; an=[]
    for i in range(T+1):
        y,cx,wb,wt,z0,z1,r=_cr(claves,i/pasos); an.append([bm.verts.new((x,y,z)) for x,z in rr(cx,wb,wt,z0,z1,max(.004,r),k)])
    N=len(an[0])
    for i in range(T):
        for j in range(N): bm.faces.new((an[i][j],an[i][(j+1)%N],an[i+1][(j+1)%N],an[i+1][j]))
    bm.faces.new(an[0]); bm.faces.new(an[-1]); bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    o=objeto(n,bm,m); o.data.set_sharp_from_angle(angle=radians(48)); return o
def franja(o,co,no,fn,m):
    "corta la malla por planos y pinta las caras que cumplen fn"
    bm=bmesh.new(); bm.from_mesh(o.data)
    for c in co: bmesh.ops.bisect_plane(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:],plane_co=c,plane_no=no)
    ms=[x.name for x in o.data.materials]
    if m not in ms: o.data.materials.append(MATS[m]); ms.append(m)
    i=ms.index(m); bm.normal_update()
    for f in bm.faces:
        if fn(f.calc_center_median(),f.normal): f.material_index=i
    bm.to_mesh(o.data); bm.free(); return o
def faro(x,y,z,r=.095,ang=0):
    G=[torno('aro',[(-.05,r*1.05),(.03,r*1.10),(.042,r),(.028,r*.9),(-.02,r*.88)],'metal',32),torno('refl',[(-.02,0),(-.018,r*.5),(.012,r*.9)],'claro',28),
       torno('drl',[(.018,r*.88),(.026,r*.84),(.026,r*.72),(.018,r*.68)],'luz',32,True),torno('foco',[(0,0),(.022,r*.2),(.018,r*.36),(0,r*.4)],'luz',16),torno('lente',[(.05,0),(.046,r*.5),(.03,r*.92)],'lente',28)]
    return [mover(g,(x,y,z),rz=pi/2,rx=ang) for g in G]
def barra_led(y,z,an,n):
    G=[caja('barra',(0,y,z),(an,.075,.085),'plastico',.015,3)]; p=(an-.06)/n
    for i in range(n):
        x=-(an-.06)/2+p*(i+.5); G.append(caja('led',(x,y+.039,z),(p*.87,.012,.062),'claro',.006,2)); G.append(mover(torno('bomb',[(.012,0),(.008,.016),(0,.021)],'luz',10),(x,y+.043,z),rz=pi/2))
    G.append(caja('cub',(0,y+.052,z),(an-.04,.006,.070),'lente',0)); return G
def amortiguador(a,b,r=.05,v=7,color='naranja'):
    a,b=Vector(a),Vector(b); d=b-a; u=d.normalized(); s=u.orthogonal().normalized(); t=u.cross(s); L=d.length
    pts=[a+u*L*(.12+.62*k/(v*12))+(s*cos(2*pi*k/12)+t*sin(2*pi*k/12))*r for k in range(v*12+1)]
    return [tubo('muelle',pts,r*.19,color,6,0),cil('vast',a,a+d*.55,r*.34,'claro',10),cil('cuerpo',a+d*.45,b,r*.62,'claro',14),cil('tope',a+u*L*.09,a+u*L*.125,r*1.2,'metal',14),cil('tope2',a+u*L*.735,a+u*L*.77,r*1.2,'metal',14),
            cil('bot',b+u*.0+s*r*1.5-u*.20,b+s*r*1.5-u*.02,r*.42,'metal',10)]
def asiento(x,y,z,m='tela',bordes='plastico',arnes='naranja'):
    G=[caja('asi',(x,y+.02,z),(.46,.48,.13),m,.045,4),caja('resp',(x,y-.24,z+.36),(.46,.13,.66),m,.05,4,rot=(radians(12),0,0)),caja('cab',(x,y-.34,z+.74),(.26,.10,.15),m,.035,3,rot=(radians(12),0,0))]
    for s in (1,-1): G.append(caja('ore',(x+s*.22,y-.19,z+.34),(.07,.16,.50),bordes,.03,3,rot=(radians(12),0,0))); G.append(caja('arn',(x+s*.09,y-.205,z+.42),(.045,.02,.50),arnes,.004,1,rot=(radians(12),0,0)))
    return G
def volante(x,y,z,aro='tela'):
    v=unir([torno('v',[(.012*cos(t),.155+.014*sin(t)) for t in [2*pi*k/8 for k in range(8)]],aro,28,True),caja('v2',(0,0,0),(.016,.29,.035),'metal',.004,1),caja('v3',(0,0,-.08),(.016,.035,.15),'metal',.004,1),caja('v4',(0,0,0),(.03,.085,.085),'plastico',.012,2),caja('v5',(0,0,.155),(.032,.04,.032),'naranja',.006,1)],'volante')
    return [mover(v,(x,y,z),rz=pi/2,ry=radians(-22)),cil('col',(x,y+.02,z-.01),(x,y+.24,z-.09),.022,'plastico',10)]
def aletas(ejes,m,r,x0,x1,ex=5,a0=-14,a1=194,borde=None):
    G=[]
    for y in ejes:
        for s in (1,-1):
            bm=bmesh.new(); sec=[(x0,r+.03),(x1-.10,r+.034),(x1-.03,r+.022),(x1,r-.012),(x1,r-.055),(x1-.025,r-.05),(x1-.04,r-.012),(x0,r)]; an=[]; N=len(sec)
            for k in range(29):
                a=radians(a0+(a1-a0)*k/28); ca,sa=cos(a),sin(a); e=(abs(ca)**ex+abs(sa)**ex)**(-1/ex)
                an.append([bm.verts.new((s*x,y+ca*q*e,sa*q*e)) for x,q in sec])
            for k in range(28):
                for i in range(N): bm.faces.new((an[k][i],an[k][(i+1)%N],an[k+1][(i+1)%N],an[k+1][i]))
            bm.faces.new(an[0]); bm.faces.new(an[-1][::-1]); bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
            o=objeto('aleta',bm,m)
            if borde: franja(o,[],(0,0,1),lambda c,n,s=s:abs(c.x)>x1-.028,borde)
            G.append(bisel(o,.007,2,45))
    return G
_fu=None
RD=Matrix.Rotation(pi/2,4,'Z')@Matrix.Rotation(pi/2,4,'X'); RI=Matrix.Rotation(-pi/2,4,'Z')@Matrix.Rotation(pi/2,4,'X'); RF=Matrix.Rotation(pi,4,'Z')@Matrix.Rotation(pi/2,4,'X'); RT=Matrix.Rotation(pi/2,4,'X')
def rotulo(t,tam,m,loc,rot,ex=.0015):
    f=bpy.data.fonts.get('BarlowC') or bpy.data.fonts.load('/home/claude/blender/barlow.ttf'); f.name='BarlowC'
    c=bpy.data.curves.new('t','FONT'); c.body=t; c.font=f; c.size=tam; c.align_x='CENTER'; c.align_y='CENTER'; c.extrude=ex; c.resolution_u=3
    o=bpy.data.objects.new('t',c); bpy.context.collection.objects.link(o); activar(o); bpy.ops.object.convert(target='MESH'); o=bpy.context.object; o.data.materials.clear(); o.data.materials.append(MATS[m])
    o.data.transform(Matrix.Translation(loc)@rot); return o
def rueda(radio,estilo,aro='claro',llanta='metal',tapa='naranja',bandas=26):
    "cara exterior hacia +X. Se modela con radio .54 y se escala"
    R=[torno('neu',[(-.13,.30),(-.165,.33),(-.178,.40),(-.168,.47),(-.140,.505),(-.06,.512),(.06,.512),(.140,.505),(.168,.47),(.178,.40),(.165,.33),(.13,.30)],'goma',44)]
    for k in range(bandas):
        a=2*pi*k/bandas
        for s in (1,-1):
            b=a+(pi/bandas if s>0 else 0)
            if estilo=='buggy': T=((s*.040,.066,.052,.45),(s*.115,.070,.056,.25))
            else: T=((s*.048,.080,.060,-.20),(s*.122,.058,.088,.06))
            for x,w,l,d in T:
                q=caja('t',(0,0,0),(w,l,.034),'goma',0); mover(q,(x,0,.520),rz=d*s); q.data.transform(Matrix.Rotation(b,4,'X')); R.append(q)
            q=caja('h',(0,0,0),(.022,.052 if estilo=='buggy' else .070,.075),'goma',0); mover(q,(s*.166,0,.478),ry=s*.35); q.data.transform(Matrix.Rotation(b,4,'X')); R.append(q)
    R.append(torno('llanta',[(-.13,.305),(-.12,.275),(.03,.262),(.085,.268),(.125,.285),(.135,.302),(.15,.306),(.155,.296),(.140,.280)],llanta,44))
    R.append(torno('anillo',[(.142,.314),(.160,.312),(.166,.300),(.158,.282),(.142,.280)],aro,44))
    for k in range(20):
        a=2*pi*k/20; R.append(mover(torno('p',[(0,.0095),(.008,.009),(.010,0)],'claro' if aro!='claro' else 'metal',6),(.160,.298*cos(a),.298*sin(a))))
    if estilo=='buggy':       # disco macizo con ventanas redondas
        d=torno('cara',[(.03,.268),(.075,.262),(.085,.20),(.125,.10),(.125,.045),(.06,.045),(.055,.20)],llanta,48,True)
        for k in range(8):
            a=2*pi*k/8; cortar(d,cil('v',(-.05,.185*cos(a),.185*sin(a)),(.25,.185*cos(a),.185*sin(a)),.042,'metal',18))
        R.append(bisel(d,.004,1,35))
    else:                     # cinco radios anchos
        for k in range(5):
            q=prisma('rad',[(.075,.050),(-.075,.050),(-.050,.16),(-.072,.275),(.072,.275),(.050,.16)],-.024,.024,llanta)
            for v in q.data.vertices: v.co.x+=.105-.055*(1-(v.co.z-.05)/.225)*.4
            cortar(q,caja('r',(.17,0,.20),(.10,.030,.13),'claro',0)); bisel(q,.007,2); q.data.transform(Matrix.Rotation(2*pi*k/5,4,'X')); R.append(q)
    R.append(torno('buje',[(.06,.085),(.118,.080),(.126,.066),(.126,.044),(.142,.040),(.146,.030),(.146,0)],'metal',24)); R.append(torno('tapa',[(.146,.026),(.150,.022),(.150,0)],tapa,16))
    for k in range(6): a=2*pi*(k+.5)/6; R.append(cil('tu',(.12,.058*cos(a),.058*sin(a)),(.138,.058*cos(a),.058*sin(a)),.0095,'claro',6))
    R.append(torno('disco',[(.0,.07),(.0,.205),(.018,.205),(.018,.07)],'claro',36)); R.append(torno('fondo',[(-.09,.0),(-.09,.27)],'plastico',24))
    o=unir(R,'rueda'); o.data.transform(Matrix.Scale(radio/.54,4)); return o
def cerrar(P,ru,rep_loc,rep_rot,rep_esc,nombre):
    rep=copia(ru); rep.data.transform(Matrix.Translation(rep_loc)@rep_rot@Matrix.Scale(rep_esc,4))
    cu=unir(P+[rep],'cuerpo'); print('TRIS',nombre,tris(cu),tris(ru))
    bpy.ops.wm.save_as_mainfile(filepath=f'/home/claude/blender/{nombre}.blend')
def pegar(o,destino,dir,paso=.03,sep=.003):
    "adhesivo: proyecta la pieza plana o sobre la chapa siguiendo dir"
    from mathutils.bvhtree import BVHTree
    b=bmesh.new(); b.from_mesh(destino.data); arb=BVHTree.FromBMesh(b)
    d=Vector(dir).normalized(); bm=bmesh.new(); bm.from_mesh(o.data)
    for eje in range(3):
        if abs(d[eje])>.9: continue
        a=[v.co[eje] for v in bm.verts]; no=Vector([1 if i==eje else 0 for i in range(3)]); c=min(a)+paso
        while c<max(a): bmesh.ops.bisect_plane(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:],plane_co=no*c,plane_no=no); c+=paso
    for v in bm.verts:
        h=arb.ray_cast(v.co-d*3,d)
        if h[0]: v.co=h[0]-d*sep
    bm.to_mesh(o.data); bm.free(); b.free(); return o
