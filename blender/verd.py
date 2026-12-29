from util import *
import glob
bpy.ops.wm.open_mainfile(filepath='decorado.blend')
for m in bpy.data.materials:
    if m.node_tree:
        b=next((q for q in m.node_tree.nodes if q.type=='BSDF_PRINCIPLED'),None)
        if b: a=m.node_tree.nodes.new('ShaderNodeVertexColor'); a.layer_name='Col'; g=m.node_tree.nodes.new('ShaderNodeGamma'); g.inputs[1].default_value=2.2; m.node_tree.links.new(a.outputs[0],g.inputs[0]); m.node_tree.links.new(g.outputs[0],b.inputs[0])
O=bpy.data.objects
pos={'casa':(-6,24,0),'barrera':(-9,4,-0),'talayot':(16,30,0),'arco':(4,16,0),'linea':(4,16,0),'panel_d':(-4.6,2,0),'panel_i':(-2.4,2,0),'bala':(-.4,2.2,0),'bandera':(1.2,2,0),'vaca_a':(3.4,1.5,0),'vaca_b':(6.2,1.5,0)}
for n,p in pos.items(): O[n].location=p
O['vaca_a'].rotation_euler=(0,0,2.2); O['vaca_b'].rotation_euler=(0,0,-2.0); O['casa'].rotation_euler=(0,0,.3)
for n in ('vaca_a_lejos','vaca_b_lejos'): O[n].hide_render=True
for n in pos:
    if n not in('panel_d','panel_i','casa','talayot','barrera'): pass
mat('suelo',(.30,.33,.14),.9); caja('s',(0,0,-.02),(400,400,.04),'suelo',0)
bpy.ops.object.light_add(type='SUN',rotation=(.75,.25,.5)); bpy.context.object.data.energy=3.2
h=glob.glob('/home/claude/fuentes3d/**/*.hdr',recursive=True)[0]
for i,(c,m,l) in enumerate([((0,-9,2.2),(.2,6,1.9),30),((3,-3.6,1.6),(4.9,1.5,.95),45),((-14,4,5),(-6,22,3),35)]): escena(h,c,m,l,(1200,640),24,.6); foto(f'/tmp/d{i}.png')
from PIL import Image
o=Image.new('RGB',(1200,1920)); [o.paste(Image.open(f'/tmp/d{i}.png').convert('RGB'),(0,640*i)) for i in range(3)]; o.save('/tmp/d.png')
