from util import *
import random,numpy as np
from mathutils import noise
def tronco(bm,uv,cl,pts,rads,seg):
    prev=None; L=0
    for i,p in enumerate(pts):
        d=(pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)]).normalized(); a=d.orthogonal().normalized() if prev is None else (prev[1]-d*prev[1].dot(d)).normalized(); b=d.cross(a)
        an=[bm.verts.new(p+(a*cos(2*pi*k/seg)+b*sin(2*pi*k/seg))*rads[i]) for k in range(seg)]
        if i: L+=(p-pts[i-1]).length
        if prev:
            for k in range(seg):
                f=bm.faces.new((prev[0][k],prev[0][(k+1)%seg],an[(k+1)%seg],an[k])); f.material_index=0; f.smooth=True
                for l,(u,v) in zip(f.loops,((k,L0),(k+1,L0),(k+1,L),(k,L))): l[uv].uv=(u/seg*1.0,v*.45); l[cl]=(.8,.8,.8,0)
        prev=(an,a); L0=L
def arbol(n,semilla,tipo,cartas,tam,seg,ramas):
    random.seed(semilla); bm=bmesh.new(); uv=bm.loops.layers.uv.new('uv'); cl=bm.loops.layers.float_color.new('Col'); V=Vector; R=random.uniform
    copas=[]
    if tipo=='pino':
        p=V((0,0,-.4)); d=V((R(-.15,.15),R(-.15,.15),1)); pts=[p.copy()]; 
        for i in range(9): d=(d+V((R(-.16,.16),R(-.16,.16),.12))).normalized(); p=p+d*.68; pts.append(p.copy())
        tronco(bm,uv,cl,pts,[.27*(1-i/9.5*.72)*(1.25 if i==0 else 1) for i in range(10)],seg)
        for r in range(ramas):
            i=5+r%5; q=pts[i]; a=r*2.4+R(-.4,.4); d=V((cos(a),sin(a),R(.25,.7))).normalized(); l=R(1.3,2.5)*(1-.10*(i-5)); b=[q]; 
            for k in range(4): d=(d+V((R(-.2,.2),R(-.2,.2),.05))).normalized(); b.append(b[-1]+d*l/4)
            tronco(bm,uv,cl,b,[.085*(1-k/4.6) for k in range(5)],max(3,seg-3)); copas.append((b[-1]+V((0,0,.15)),V((R(.95,1.35),R(.95,1.35),R(.50,.72)))))
        copas.append((pts[-1]+V((0,0,.2)),V((1.5,1.5,.8))))
    else:
        p=V((0,0,-.3)); d=V((.35,R(-.1,.1),1)); pts=[p.copy()]
        for i in range(6): d=(d+V((R(.02,.24),R(-.2,.2),R(-.1,.12)))).normalized(); p=p+d*.36; pts.append(p.copy())
        tronco(bm,uv,cl,pts,[.21*(1-i/6.6*.6)*(1.3 if i==0 else 1) for i in range(7)],seg)
        for r in range(ramas):
            q=pts[3+r%4]; a=r*2.4+R(-.3,.3); d=V((cos(a)*.8+.55,sin(a)*.8,R(.25,.8))).normalized(); l=R(.8,1.5); b=[q]
            for k in range(3): d=(d+V((R(0,.2),R(-.2,.2),0))).normalized(); b.append(b[-1]+d*l/3)
            tronco(bm,uv,cl,b,[.07*(1-k/3.6) for k in range(4)],max(3,seg-3)); copas.append((b[-1],V((R(.75,1.1),R(.65,.95),R(.45,.62)))))
    cen=sum((c for c,_ in copas),V())/len(copas); pes=[r.x*r.y for _,r in copas]; nor=[]
    zmin=min(c.z-r.z for c,r in copas); zmax=max(c.z+r.z for c,r in copas)
    for k in range(cartas):
        c,r=random.choices(copas,pes)[0]; u=V((random.gauss(0,1),random.gauss(0,1),random.gauss(0,1)+.25)).normalized(); f=R(.55,1.0); q=c+V((u.x*r.x,u.y*r.y,u.z*r.z))*f
        fr=(u+V((R(-.7,.7),R(-.7,.7),R(-.3,.8)))).normalized(); t=fr.orthogonal().normalized(); t=Matrix.Rotation(R(0,2*pi),3,fr)@t; b=fr.cross(t); s=tam*R(.8,1.2)*.5
        ve=[bm.verts.new(q+t*x*s+b*y*s+fr*(-.12*s*(x*x+y*y))) for x,y in ((-1,-1),(1,-1),(1,1),(-1,1))]; fa=bm.faces.new(ve); fa.material_index=1; fa.smooth=True
        ab=.42+.58*min(1,max(0,((q.z-zmin)/(zmax-zmin))*.75+f*.45-.2)); to=R(.88,1.12)
        for l,(x,y) in zip(fa.loops,((0,0),(1,0),(1,1),(0,1))): l[uv].uv=(x,y); l[cl]=(ab*to,ab*to*R(.97,1.03),ab*to*.95,1)
        nor.append((fa,((q-c).normalized()*.75+(q-cen).normalized()*.5+V((0,0,.35))).normalized()))
    bm.faces.index_update(); idx={f.index:n for f,n in nor}
    me=bpy.data.meshes.new(n); 
    bm.to_mesh(me); bm.free(); o=bpy.data.objects.new(n,me); bpy.context.collection.objects.link(o)
    me.materials.append(mat('corteza')); me.materials.append(mat('hoja_'+tipo)); cn=[None]*len(me.loops)
    for p in me.polygons:
        for li in p.loop_indices: cn[li]=idx.get(p.index) or me.vertices[me.loops[li].vertex_index].normal.copy()
    me.normals_split_custom_set(cn); return o
def mata(n,semilla,cartas,tam):
    random.seed(semilla); R=random.uniform; bm=bmesh.new(); uv=bm.loops.layers.uv.new('uv'); cl=bm.loops.layers.float_color.new('Col'); nor=[]
    for k in range(cartas):
        u=Vector((random.gauss(0,1),random.gauss(0,1),abs(random.gauss(0,1))*.9+.1)).normalized(); q=Vector((u.x*.62,u.y*.62,u.z*.52+.06))*R(.6,1); fr=(u+Vector((R(-.6,.6),R(-.6,.6),R(0,.6)))).normalized(); t=Matrix.Rotation(R(0,6.28),3,fr)@fr.orthogonal().normalized(); b=fr.cross(t); s=tam*R(.8,1.2)*.5
        fa=bm.faces.new([bm.verts.new(q+t*x*s+b*y*s) for x,y in ((-1,-1),(1,-1),(1,1),(-1,1))]); fa.smooth=True; ab=.40+.60*min(1,q.z/.5)
        for l,(x,y) in zip(fa.loops,((0,0),(1,0),(1,1),(0,1))): l[uv].uv=(x,y); l[cl]=(ab,ab,ab,min(1,q.z*1.4))
        nor.append((u+Vector((0,0,.4))).normalized())
    me=bpy.data.meshes.new(n); bm.to_mesh(me); bm.free(); o=bpy.data.objects.new(n,me); bpy.context.collection.objects.link(o); me.materials.append(mat('hoja_acebuche')); me.normals_split_custom_set([nor[p.index] for p in me.polygons for _ in p.loop_indices]); return o
def piedra(n,semilla,sub):
    bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=sub,radius=1); uv=bm.loops.layers.uv.new('uv'); o3=Vector((semilla*7.3,semilla*3.1,0))
    for v in bm.verts:
        p=v.co.copy(); q=Vector([math.copysign(abs(c)**.55,c) for c in p]); q*=1+.16*noise.noise(p*1.1+o3)+.07*noise.noise(p*2.9+o3); v.co=Vector((q.x*.62,q.y*.42,q.z*.30))
    for f in bm.faces:
        f.smooth=True; nn=f.normal; ax=max(range(3),key=lambda i:abs(nn[i]))
        for l in f.loops: c=l.vert.co; l[uv].uv=((c.y,c.z) if ax==0 else (c.x,c.z) if ax==1 else (c.x,c.y)); l[uv].uv*=.9; l[uv].uv+=Vector((semilla*.37,semilla*.21))
    o=objeto(n,bm,None); o.data.materials.append(mat('piedra')); o.data.set_sharp_from_angle(angle=radians(48)); return o
limpiar(); O=[]
O+=[arbol('pino_a',3,'pino',250,1.45,9,11),arbol('pino_a_lejos',3,'pino',70,2.5,5,0+6),arbol('pino_b',8,'pino',270,1.45,9,12),arbol('pino_b_lejos',8,'pino',74,2.5,5,6)]
O+=[arbol('acebuche',5,'acebuche',170,1.05,8,8),arbol('acebuche_lejos',5,'acebuche',52,1.8,5,5),mata('mata',2,42,.80),mata('mata_lejos',2,14,1.25)]
O+=[piedra(f'piedra_{k}',k+1,2) for k in range(4)]
for o in O: print('T',o.name,tris(o))
bpy.ops.object.select_all(action='SELECT'); bpy.ops.export_scene.gltf(filepath='paisaje.glb',use_selection=True,export_vertex_color='ACTIVE',export_all_vertex_colors=False)
# comprobación visual
def tex(m,f,hoja):
    nt=MATS[m].node_tree; b=next(q for q in nt.nodes if q.type=='BSDF_PRINCIPLED'); i=nt.nodes.new('ShaderNodeTexImage'); i.image=bpy.data.images.load(f); nt.links.new(i.outputs[0],b.inputs[0]); b.inputs['Roughness'].default_value=.8
    if hoja: nt.links.new(i.outputs[1],b.inputs['Alpha'])
tex('hoja_pino','/home/claude/blender/out/pino.png',1); tex('hoja_acebuche','/home/claude/blender/out/acebuche.png',1); tex('piedra','/home/claude/blender/out/piedras_alb.png',0); next(q for q in MATS['corteza'].node_tree.nodes if q.type=='BSDF_PRINCIPLED').inputs[0].default_value=(.16,.11,.08,1)
x=-9
for o in O[:8]: o.location=(x,0,0); x+=5.6 if 'pino' in o.name else 2.6
for i,o in enumerate(O[8:]): o.location=(-6+i*1.7,-6,.2)
mat('s',(.33,.24,.15),.95); caja('s',(0,0,-.05),(80,80,.1),None,0).data.materials.append(MATS['s'])
escena('/home/claude/fuentes3d/godot_hterrain_demo/addons/zylann.hterrain_demo/textures/table_mountain_2_4k.hdr',(1,-23,2.6),(1.5,0,2.7),lente=33,res=(1300,560),muestras=24,fuerza=1.6); foto('/tmp/arb.png')
