import bpy,numpy as np
from PIL import Image
im=bpy.data.images.load('/home/claude/fuentes3d/godot_hterrain_demo/addons/zylann.hterrain_demo/textures/table_mountain_2_4k.hdr'); w,h=im.size; a=np.array(im.pixels[:],dtype=np.float32).reshape(h,w,4)[::-1,:,:3]
L=a.max(-1); y,x=np.unravel_index(L.argmax(),L.shape); print('sol az',x/w*360,'alt',90-y/h*180,L.max(),'media',a.mean((0,1)), 'cielo',a[:h//2].mean((0,1)))
e=(a/(1+a))**(1/2.2); Image.fromarray((np.clip(e,0,1)*255).astype('uint8')).save('out/cielo.png'); Image.fromarray((np.clip(a**(1/2.2),0,1)*255).astype('uint8')).resize((1600,800)).save('/tmp/cielo.png')
