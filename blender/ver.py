import sys; from util import *
n,ejes,via,R=sys.argv[1],eval(sys.argv[2]),float(sys.argv[3]),float(sys.argv[4])
bpy.ops.wm.open_mainfile(filepath=n+'.blend'); ru=bpy.data.objects['rueda']
for y in ejes:
    for e in (1,-1): c=ru.copy(); bpy.context.collection.objects.link(c); c.location=(e*via,y,0); c.rotation_euler=(0,0,0 if e>0 else pi)
ru.hide_render=True
mat('suelo',(.45,.36,.27),.9); caja('s',(0,0,-R-.02),(200,200,.04),'suelo',0)
bpy.ops.object.light_add(type='SUN',rotation=(.7,.3,.6)); bpy.context.object.data.energy=3.5; bpy.context.object.data.angle=.02
import glob
h=glob.glob('/home/claude/fuentes3d/**/*.hdr',recursive=True); h=h[0] if h else None
for i,(cam,mira,l) in enumerate([((3.2,4.3,1.5),(0,.1,.45),50),((-3.0,-4.4,1.9),(0,-.1,.45),50),((5.6,0,.8),(0,0,.5),50)]):
    escena(h,cam,mira,l,(960,640),20,.6); foto(f'/tmp/v_{n}{i}.png')
from PIL import Image
o=Image.new('RGB',(960,1920)); [o.paste(Image.open(f'/tmp/v_{n}{i}.png').convert('RGB'),(0,640*i)) for i in range(3)]; o.save(f'/tmp/v_{n}.png')
