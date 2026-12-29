from util import *
import random
def base(cx=.10,cy=.06,e=1.42):
    limpiar(); s=bpy.context.scene
    escena(None,(0,0,5),(0,0,0),res=(512,512),muestras=32,fuerza=1.0,transp=True); c=s.camera; c.data.type='ORTHO'; c.data.ortho_scale=e; c.location=(cx,cy,5); c.rotation_euler=(0,0,0)
    bg=next(q for q in s.world.node_tree.nodes if q.type=='BACKGROUND'); bg.inputs[0].default_value=(1,1,1,1); s.cycles.use_denoising=False; s.cycles.samples=48
def hoja(bm,p,d,l,w,mi,arco=.0,n=3,giro=0):
    d=Vector(d).normalized(); lado=d.cross(Vector((0,0,1))).normalized(); lado=(Matrix.Rotation(giro,3,d)@lado); up=lado.cross(d); prev=None; L=bm.loops
    for i in range(n+1):
        t=i/n; q=Vector(p)+d*l*t+up*0+Vector((0,-1,0))*arco*l*t*t; a=w*(math.sin(pi*min(1,.18+t*.82))**.8)
        v=(bm.verts.new(q-lado*a),bm.verts.new(q+lado*a))
        if prev: f=bm.faces.new((prev[0],prev[1],v[1],v[0])); f.material_index=mi
        prev=v
def fin(bm,cols,f):
    o=objeto('h',bm,None,False)
    for i,c in enumerate(cols): mat(f'c{i}',c,.9); o.data.materials.append(MATS[f'c{i}'])
    foto(f)
random.seed(4)
# Ramillete de pino carrasco: agujas en penachos
base(); bm=bmesh.new()
def rama(p,a,l,gen):
    p=Vector(p); n=max(3,int(l*34)); pts=[]
    for i in range(n):
        a+=random.uniform(-.10,.10); p=p+Vector((cos(a),sin(a),0))*(l/n); pts.append((p.copy(),a))
    for q,b in pts[::1]:
        for k in range(7): e=b+random.uniform(-1.15,1.15); hoja(bm,q+Vector((0,0,random.uniform(-.08,.08))),(cos(e),sin(e),random.uniform(-.3,.3)),random.uniform(.06,.105),.0021,random.choice((0,0,1,2,3)),random.uniform(-.1,.2))
    hoja(bm,pts[0][0],(cos(a),sin(a),0),l*.9,.004,4,n=4)
    if gen: 
        for q,b in pts[2::4]: rama(q,b+random.choice((-1,1))*random.uniform(.5,.9),l*random.uniform(.40,.60),gen-1)
rama((-.36,-.30,0),.72,.80,2)
fin(bm,[(.085,.135,.035),(.115,.175,.045),(.15,.205,.06),(.06,.10,.03),(.12,.075,.045)],'out/pino.png')
# Acebuche: hoja estrecha, haz verde gris y envés plateado
base(); bm=bmesh.new()
def rama2(p,a,l,gen):
    p=Vector(p); n=max(3,int(l*26)); pts=[]
    for i in range(n): a+=random.uniform(-.13,.13); p=p+Vector((cos(a),sin(a),0))*(l/n); pts.append((p.copy(),a))
    for q,b in pts:
        for s in (-1,1):
            for _ in range(2): e=b+s*random.uniform(.35,1.1); hoja(bm,q+Vector((0,0,random.uniform(-.1,.1))),(cos(e),sin(e),random.uniform(-.5,.5)),random.uniform(.055,.085),random.uniform(.008,.012),random.choice((0,0,1,1,2,3)),random.uniform(-.1,.25),4,random.uniform(-.8,.8))
    hoja(bm,pts[0][0],(cos(a),sin(a),0),l,.004,4,n=4)
    if gen:
        for q,b in pts[1::3]: rama2(q,b+random.choice((-1,1))*random.uniform(.4,1.0),l*random.uniform(.4,.65),gen-1)
rama2((-.36,-.32,0),.75,.74,2)
fin(bm,[(.12,.155,.065),(.165,.20,.095),(.30,.33,.22),(.085,.115,.045),(.16,.13,.10)],'out/acebuche.png')
# Hierba seca y verde
base(0,.07,1.14); bm=bmesh.new()
for i in range(260):
    x=random.gauss(0,.13); a=pi/2-x*2.0+random.uniform(-.30,.30); l=random.uniform(.35,.95)*(1-abs(x)*1.1); hoja(bm,(x,-.5,random.uniform(-.3,.3)),(cos(a),sin(a),0),l,random.uniform(.0028,.0062),random.choices((0,1,2,3),(5,4,3,2))[0],random.uniform(0,.35),7)
for i in range(16):
    x=random.gauss(0,.12); a=pi/2-x*1.6+random.uniform(-.2,.2); l=random.uniform(.7,.95); p=Vector((x,-.5,.35)); d=Vector((cos(a),sin(a),0)); hoja(bm,p,d,l,.0022,0,0,4)
    for k in range(9): hoja(bm,p+d*l*(.80+.022*k),(d.x+random.uniform(-.5,.5),d.y,0),.045,.004,4,0,3)
fin(bm,[(.46,.36,.16),(.36,.31,.12),(.20,.24,.06),(.13,.19,.045),(.55,.44,.24)],'out/hierba.png')
