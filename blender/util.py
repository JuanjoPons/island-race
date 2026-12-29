import bpy,bmesh,math
from mathutils import Vector,Matrix
from math import pi,sin,cos,radians
MATS={}
def limpiar():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    MATS.clear()
def mat(n,col=(.8,.8,.8),r=.5,m=0,**k):
    if n in MATS: return MATS[n]
    x=bpy.data.materials.new(n); x.use_nodes=True
    b=next(q for q in x.node_tree.nodes if q.type=='BSDF_PRINCIPLED')
    b.inputs['Base Color'].default_value=(*col,1); b.inputs['Roughness'].default_value=r; b.inputs['Metallic'].default_value=m
    for a,v in k.items(): b.inputs[a.replace('_',' ')].default_value=v
    MATS[n]=x; return x
def objeto(n,bm,m,suave=True):
    me=bpy.data.meshes.new(n); bm.normal_update(); bm.to_mesh(me); bm.free()
    o=bpy.data.objects.new(n,me); bpy.context.collection.objects.link(o)
    if m: me.materials.append(MATS[m])
    if suave:
        for p in me.polygons: p.use_smooth=True
    return o
def activar(o):
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o
def aplicar(o):
    activar(o)
    for m in list(o.modifiers): bpy.ops.object.modifier_apply(modifier=m.name)
    return o
def bisel(o,w=.012,s=2,ang=35):
    m=o.modifiers.new('b','BEVEL'); m.width=w; m.segments=s; m.limit_method='ANGLE'; m.angle_limit=radians(ang); m.harden_normals=False; m.use_clamp_overlap=True
    n=o.modifiers.new('n','WEIGHTED_NORMAL'); n.keep_sharp=True
    return aplicar(o)
def cortar(o,c,op='DIFFERENCE',borrar=True):
    m=o.modifiers.new('c','BOOLEAN'); m.object=c; m.operation=op; m.solver='EXACT'; aplicar(o)
    if borrar: bpy.data.objects.remove(c)
    return o
def prisma(n,perfil,x0,x1,m):
    bm=bmesh.new(); a=[bm.verts.new((x0,y,z)) for y,z in perfil]; b=[bm.verts.new((x1,y,z)) for y,z in perfil]; k=len(perfil)
    bm.faces.new(a); bm.faces.new(b[::-1])
    for i in range(k): bm.faces.new((a[i],b[i],b[(i+1)%k],a[(i+1)%k]))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces); return objeto(n,bm,m)
def caja(n,c,t,m,w=.012,s=2,rot=None):
    bm=bmesh.new(); bmesh.ops.create_cube(bm,size=1); bmesh.ops.scale(bm,vec=t,verts=bm.verts)
    if rot: bmesh.ops.rotate(bm,matrix=Matrix.Rotation(rot[0],3,'X')@Matrix.Rotation(rot[1],3,'Y')@Matrix.Rotation(rot[2],3,'Z'),verts=bm.verts)
    bmesh.ops.translate(bm,vec=c,verts=bm.verts); o=objeto(n,bm,m); return bisel(o,w,s) if w else o
def cil(n,a,b,r,m,seg=16,r2=None,w=0):
    a,b=Vector(a),Vector(b); d=b-a; bm=bmesh.new()
    bmesh.ops.create_cone(bm,cap_ends=True,segments=seg,radius1=r,radius2=r if r2 is None else r2,depth=d.length)
    bmesh.ops.transform(bm,matrix=Matrix.Translation((a+b)/2)@d.to_track_quat('Z','Y').to_matrix().to_4x4(),verts=bm.verts)
    o=objeto(n,bm,m)
    if w: return bisel(o,w,2)
    o.data.set_sharp_from_angle(angle=radians(40)); return o
def filete(p,r=.08,k=4):
    p=[Vector(q) for q in p]; out=[p[0]]
    for i in range(1,len(p)-1):
        a=(p[i-1]-p[i]); b=(p[i+1]-p[i]); q=min(r,a.length*.45,b.length*.45); s=p[i]+a.normalized()*q; e=p[i]+b.normalized()*q
        for j in range(k+1):
            t=j/k; out.append(s*(1-t)**2+p[i]*2*t*(1-t)+e*t*t)
    return out+[p[-1]]
def tubo(n,p,r,m,seg=10,f=.08,cerrado=False):
    p=filete(p,f) if f else [Vector(q) for q in p]
    c=bpy.data.curves.new(n,'CURVE'); c.dimensions='3D'; s=c.splines.new('POLY'); s.points.add(len(p)-1)
    for i,q in enumerate(p): s.points[i].co=(*q,1)
    s.use_cyclic_u=cerrado; c.bevel_depth=r; c.bevel_resolution=max(0,(seg-4)//4); c.use_fill_caps=not cerrado
    o=bpy.data.objects.new(n,c); bpy.context.collection.objects.link(o); activar(o); bpy.ops.object.convert(target='MESH'); o=bpy.context.object
    o.data.materials.clear(); o.data.materials.append(MATS[m])
    for q in o.data.polygons: q.use_smooth=True
    o.data.set_sharp_from_angle(angle=radians(50)); return o
def torno(n,perfil,m,seg=32,cerrado=False,ang=40):
    "perfil [(x,r)] girado sobre el eje X"
    bm=bmesh.new(); an=[[bm.verts.new((x,r*cos(2*pi*i/seg),r*sin(2*pi*i/seg))) for i in range(seg)] for x,r in perfil]
    k=len(an)
    for j in range(k if cerrado else k-1):
        for i in range(seg): bm.faces.new((an[j][i],an[j][(i+1)%seg],an[(j+1)%k][(i+1)%seg],an[(j+1)%k][i]))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces); o=objeto(n,bm,m); o.data.set_sharp_from_angle(angle=radians(ang)); return o
def mover(o,v=(0,0,0),rz=0,ry=0,rx=0,esc=1):
    o.data.transform(Matrix.Translation(v)@Matrix.Rotation(rz,4,'Z')@Matrix.Rotation(ry,4,'Y')@Matrix.Rotation(rx,4,'X')@Matrix.Scale(esc,4)); return o
def copia(o):
    c=o.copy(); c.data=o.data.copy(); bpy.context.collection.objects.link(c); return c
def espejo(o):
    c=copia(o); c.data.transform(Matrix.Scale(-1,4,(1,0,0))); c.data.flip_normals(); return c
def unir(obs,n):
    obs=[o for o in obs if o]; bpy.ops.object.select_all(action='DESELECT')
    for o in obs: o.select_set(True)
    bpy.context.view_layer.objects.active=obs[0]; bpy.ops.object.join(); o=bpy.context.object; o.name=n; o.data.name=n; return o
def tris(o): return sum(len(p.vertices)-2 for p in o.data.polygons)
def escena(hdr,cam,mira,lente=50,res=(1100,700),muestras=24,fuerza=1.0,transp=False,sol=None):
    s=bpy.context.scene; bpy.ops.preferences.addon_enable(module='cycles'); s.render.engine='CYCLES'; s.cycles.samples=muestras; s.cycles.use_denoising=True
    try: s.cycles.denoiser='OPENIMAGEDENOISE'
    except Exception: pass
    s.render.resolution_x,s.render.resolution_y=res; s.view_settings.view_transform='AgX' if not transp else 'Standard'
    s.render.film_transparent=transp
    w=bpy.data.worlds.new('w'); s.world=w; w.use_nodes=True; nt=w.node_tree; bg=next(q for q in nt.nodes if q.type=='BACKGROUND'); bg.inputs[1].default_value=fuerza
    if hdr: e=nt.nodes.new('ShaderNodeTexEnvironment'); e.image=bpy.data.images.load(hdr); nt.links.new(e.outputs[0],bg.inputs[0])
    c=bpy.data.cameras.new('c'); c.lens=lente; o=bpy.data.objects.new('c',c); bpy.context.collection.objects.link(o); s.camera=o
    o.location=cam; o.rotation_euler=(Vector(mira)-Vector(cam)).to_track_quat('-Z','Y').to_euler(); return o
def foto(r): bpy.context.scene.render.filepath=r; bpy.ops.render.render(write_still=True)
