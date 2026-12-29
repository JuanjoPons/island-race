import re,hashlib,sys
d=sys.argv[1];h=hashlib.md5(open(d+'/index.pck','rb').read()).hexdigest()[:8]
p=d+'/index.html';s=open(p).read()
s=re.sub(r'"mainPack":"[^"]*",','',s)
n=f'index.pck?v={h}'
m=re.search(r'"index\.pck":(\d+)',s)
s=re.sub(r'"index\.pck(\?v=\w+)?":(\d+)',f'"{n}":{m.group(1)}',s)
s=s.replace('const GODOT_CONFIG = {',f'const GODOT_CONFIG = {{"mainPack":"{n}",',1)
open(p,'w').write(s);print(n)
