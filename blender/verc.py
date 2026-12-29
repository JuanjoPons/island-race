import sys; from util import *
bpy.ops.wm.open_mainfile(filepath='coche.blend'); HD='/home/claude/fuentes3d/godot_hterrain_demo/addons/zylann.hterrain_demo/textures/table_mountain_2_4k.hdr'
r=bpy.data.objects['rueda']
for y in (1.34,-1.24):
    for s in (1,-1): c=r.copy(); bpy.context.collection.objects.link(c); c.location=(s*.94,y,0); c.rotation_euler=(0,0,0 if s>0 else pi)
r.hide_render=True
mat('s',(.30,.19,.12),.95); caja('s',(0,0,-.56),(60,60,.04),None,0).data.materials.append(MATS['s'])
v={'a':((3.6,4.4,1.5),(0,.1,.45)),'b':((-3.4,-4.6,2.0),(0,-.1,.45)),'c':((5.4,.1,.8),(0,.05,.5))}
cam=escena(HD,*v['a'],lente=48,res=(960,600),muestras=20)
for k in sys.argv[1]:
    cam.location=v[k][0]; cam.rotation_euler=(Vector(v[k][1])-Vector(v[k][0])).to_track_quat('-Z','Y').to_euler(); foto(f'/tmp/coche_{k}.png')
