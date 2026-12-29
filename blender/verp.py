from util import *
limpiar(); HD='/home/claude/fuentes3d/godot_hterrain_demo/addons/zylann.hterrain_demo/textures/table_mountain_2_4k.hdr'
for i,id in enumerate(['cavall','vaca','sargantana','tortuga','milana','caixer','pagesa','foner']):
    n=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'piloto_{id}.glb')
    for o in set(bpy.data.objects)-n:
        if o.type!='MESH': continue
        o.location.x+=(i%4)*.95-1.42; o.location.z-=(i//4)*1.55
        m=bpy.data.materials.new('v'); m.use_nodes=True; nt=m.node_tree; a=nt.nodes.new('ShaderNodeVertexColor'); a.layer_name=o.data.color_attributes[0].name; b=next(q for q in nt.nodes if q.type=='BSDF_PRINCIPLED'); nt.links.new(a.outputs[0],b.inputs[0]); b.inputs['Roughness'].default_value=.6; o.data.materials.clear(); o.data.materials.append(m)
escena(HD,(1.6,5.2,.1),(0,0,-.2),lente=48,res=(1100,820),muestras=16,fuerza=1.4); foto('/tmp/pil.png')
