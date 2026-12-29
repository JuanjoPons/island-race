from util import *
import numpy as np, sys
from mathutils.bvhtree import BVHTree
IDS=['cavall','vaca','sargantana','tortuga','milana','caixer','pagesa','foner']
res=[]
for id in IDS:
    limpiar(); bpy.ops.import_scene.gltf(filepath=f'av_{id}.glb')
    ms=[o for o in bpy.data.objects if o.type=='MESH']; salida=[]
    for o in ms:
        activar(o); bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM'); bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
        cabeza = o.location.z>.5 or (sum(v.co.z for v in o.data.vertices)/len(o.data.vertices)>.5 and False)
        # islas sueltas: cada pieza se suaviza por separado y conserva su color
        bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.remove_doubles(threshold=.0004); bpy.ops.mesh.separate(type='LOOSE'); bpy.ops.object.mode_set(mode='OBJECT')
        partes=[p for p in bpy.context.selected_objects]; hechas=[]
        for p in partes:
            ca=p.data.color_attributes[0] if p.data.color_attributes else None
            cols=np.array([c.color for c in ca.data]) if ca else np.ones((1,4)); 
            bm=bmesh.new(); bm.from_mesh(p.data); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); dim=max(p.dimensions); bm.to_mesh(p.data); bm.free()
            n=len(p.data.polygons); 
            b=p.modifiers.new('b','BEVEL'); b.width=min(.02,dim*.08); b.segments=1; b.limit_method='ANGLE'; b.angle_limit=radians(38)
            u=p.modifiers.new('s','SUBSURF'); u.levels=1 if n>40 or dim<.09 else 2; u.render_levels=u.levels
            aplicar(p)
            for q in p.data.polygons: q.use_smooth=True
            hechas.append(p)
        activar(hechas[0]); 
        for p in hechas: p.select_set(True)
        if len(hechas)>1: bpy.ops.object.join()
        f=bpy.context.object; f.name='cabeza' if f.location.z>.5 else 'cuerpo'; salida.append(f)
        d=f.modifiers.new('d','DECIMATE'); d.ratio=.30; aplicar(f)
        m=mat('p'); f.data.materials.clear(); f.data.materials.append(m)
        res.append((id,f.name,tris(f),[round(x,2) for x in f.location],[a.name+a.domain for a in f.data.color_attributes]))
    bpy.ops.object.select_all(action='DESELECT')
    for f in salida: f.select_set(True)
    bpy.ops.export_scene.gltf(filepath=f'piloto_{id}.glb',use_selection=True,export_vertex_color='ACTIVE',export_all_vertex_colors=False)
for r in res: print('P',r)
