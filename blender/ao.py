from util import *
bpy.ops.wm.open_mainfile(filepath='coche.blend'); s=bpy.context.scene
bpy.ops.preferences.addon_enable(module='cycles'); s.render.engine='CYCLES'; s.cycles.samples=48
w=bpy.data.worlds.new('w'); s.world=w
cu=bpy.data.objects['cuerpo']; ru=bpy.data.objects['rueda']; ru.location=(50,0,0)
for o in (cu,ru):
    for i in reversed(range(len(o.data.materials))):
        if o.data.materials[i] is None: print('hueco',o.name,i,sum(p.material_index==i for p in o.data.polygons)); o.data.materials.pop(index=i)
tap=[]
for y in (1.34,-1.24):
    for e in (1,-1): c=ru.copy(); bpy.context.collection.objects.link(c); c.location=(e*.94,y,0); c.rotation_euler=(0,0,0 if e>0 else pi); tap.append(c)
sue=caja('s',(0,0,-.56),(12,12,.04),None,0)
for o,t in ((cu,1024),(ru,512)):
    activar(o); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=radians(60),island_margin=.0015); bpy.ops.object.mode_set(mode='OBJECT')
    im=bpy.data.images.new(o.name+'_ao',t,t); im.generated_color=(1,1,1,1)
    for m in o.data.materials:
        n=m.node_tree.nodes.new('ShaderNodeTexImage'); n.image=im; m.node_tree.nodes.active=n
    activar(o); bpy.ops.object.bake(type='AO',margin=4,margin_type='EXTEND'); im.filepath_raw=f'/home/claude/blender/{o.name}_ao.png'; im.file_format='PNG'; im.save()
    for m in o.data.materials:
        for n in [n for n in m.node_tree.nodes if n.type=='TEX_IMAGE']: m.node_tree.nodes.remove(n)
ru.location=(0,0,0); bpy.ops.object.select_all(action='DESELECT'); cu.select_set(True); ru.select_set(True)
bpy.ops.export_scene.gltf(filepath='4x4.glb',use_selection=True,export_materials='EXPORT'); print('LISTO',tris(cu),tris(ru),[m.name for m in cu.data.materials],[m.name for m in ru.data.materials])
