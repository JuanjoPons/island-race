# Tras exportar «Web» (docs) y «Movil» (movil): copia el paquete móvil, marca las versiones y adapta la página.
# Uso: python3 marca.py docs movil
import re,hashlib,sys,os,shutil,json
d,mv=sys.argv[1],sys.argv[2]
h=lambda f:hashlib.md5(open(f,'rb').read()).hexdigest()[:8]
assert h(d+'/index.wasm')==h(mv+'/index.wasm')
shutil.copy(mv+'/index.pck',d+'/movil.pck')
p=d+'/index.html';s=open(p).read()
if 'Gira el móvil' in s: sys.exit('la página ya está adaptada: exporta de nuevo')
n,m=f"index.pck?v={h(d+'/index.pck')}",f"movil.pck?v={h(d+'/movil.pck')}"
s=re.sub(r'"mainPack":"[^"]*",','',s)
s=re.sub(r'"index\.pck":(\d+)',lambda g:f'"{n}":{g.group(1)},"{m}":{os.path.getsize(d+"/movil.pck")}',s)
s=s.replace('const GODOT_CONFIG = {',f'const GODOT_CONFIG = {{"mainPack":"{n}",',1)
s=s.replace('<html lang="en">','<html lang="es">')
s=s.replace('const engine = new Engine(GODOT_CONFIG);','''// Teléfonos y tabletas usan un paquete más ligero con mandos táctiles. ?movil y ?pc lo fuerzan.
const MOVIL = /[?&]movil/.test(location.search) || (matchMedia('(pointer: coarse)').matches && !/[?&]pc/.test(location.search));
if (MOVIL) {
	GODOT_CONFIG.mainPack = '%s';
	document.body.classList.add('movil');
	const llenar = () => {
		const r = document.documentElement;
		if (document.fullscreenElement || !r.requestFullscreen || matchMedia('(display-mode: fullscreen), (display-mode: standalone)').matches) return;
		r.requestFullscreen({ navigationUI: 'hide' }).then(() => screen.orientation && screen.orientation.lock && screen.orientation.lock('landscape')).catch(() => {});
	};
	document.addEventListener('touchend', llenar, { passive: true });
	document.addEventListener('contextmenu', (e) => e.preventDefault());
}
const engine = new Engine(GODOT_CONFIG);''' % m)
s=s.replace('		<title>','''		<meta name="apple-mobile-web-app-capable" content="yes">
		<meta name="mobile-web-app-capable" content="yes">
		<meta name="apple-mobile-web-app-status-bar-style" content="black">
		<meta name="apple-mobile-web-app-title" content="Island Race">
		<meta name="theme-color" content="#0b3247">
		<link rel="manifest" href="manifest.json">
		<title>''',1)
s=s.replace('#canvas:focus {','''body.movil {
	position: fixed;
	inset: 0;
	-webkit-user-select: none;
	user-select: none;
	-webkit-touch-callout: none;
	-webkit-tap-highlight-color: transparent;
}

#gira {
	display: none;
	position: fixed;
	inset: 0;
	z-index: 10;
	background: #0b3247;
	color: #f3e6c8;
	font: 600 22px/1.5 system-ui, sans-serif;
	flex-direction: column;
	align-items: center;
	justify-content: center;
	text-align: center;
	padding: 24px;
}

#gira svg {
	width: 96px;
	margin-bottom: 20px;
}

@media (orientation: portrait) {
	body.movil #gira {
		display: flex;
	}
}

#canvas:focus {''',1)
s=s.replace('		<div id="status">','''		<div id="gira">
			<svg viewBox="0 0 96 96" fill="none" stroke="#ff7a1a" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"><rect x="8" y="42" width="72" height="40" rx="6"/><path d="M40 14c22-4 40 6 44 22M84 36l6-12M84 36l-13-5"/></svg>
			<div>Gira el móvil para jugar<br><span lang="ca">Gira el mòbil per jugar</span></div>
		</div>

		<div id="status">''',1)
open(p,'w').write(s)
json.dump({"name":"Island Race","short_name":"Island Race","start_url":"./","display":"fullscreen","orientation":"landscape","background_color":"#0b3247","theme_color":"#0b3247","icons":[{"src":"index.apple-touch-icon.png","sizes":"180x180","type":"image/png"}]},open(d+'/manifest.json','w'))
print(n,m)
