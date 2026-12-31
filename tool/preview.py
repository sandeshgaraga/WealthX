"""Packs the web build into one HTML file that opens with a double-click.

flutter build web --no-web-resources-cdn && python3 tool/preview.py
"""
import base64,gzip,json,pathlib,re
root=pathlib.Path(__file__).resolve().parent.parent
w=root/'build/web'
names=['main.dart.js','canvaskit/chromium/canvaskit.js','canvaskit/chromium/canvaskit.wasm']+[str(p.relative_to(w)) for p in (w/'assets').rglob('*') if p.is_file() and p.name!='NOTICES']
files={n:base64.b64encode(gzip.compress((w/n).read_bytes(),9)).decode() for n in names}
boot=(w/'flutter_bootstrap.js').read_text()
boot=boot[:boot.rindex('_flutter.loader.load(')].replace('//# sourceMappingURL=flutter.js.map','')
boot,n=re.subn(r'import\((d|l|u)\)',r'import(__url(\1))',boot);print('imports',n)
boot,n=re.subn(r'(\w)\.src=([^,;]+)([,;])',r'\1.src=__url(\2)\3',boot);print('src',n)
icon=base64.b64encode((w/'favicon.png').read_bytes()).decode()
html=r'''<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>MoneyQuest preview</title><link rel="icon" href="data:image/png;base64,ICON">
<style>
*{box-sizing:border-box}html,body{height:100%}
body{margin:0;display:flex;flex-direction:column;align-items:center;background:#00337c;font:15px/1.4 "Segoe UI",system-ui,sans-serif;color:#fff}
header{display:flex;gap:8px;padding:12px;flex:none}
button{font:600 14px/1 inherit;font-family:inherit;padding:10px 16px;border-radius:99px;border:1px solid #8fd3fb;background:none;color:#fff;cursor:pointer}
button[aria-pressed=true]{background:#fff;color:#00337c}
main{flex:1;min-height:0;width:100%;display:flex;justify-content:center;align-items:center;padding:0 12px 14px}
#app{position:relative;overflow:hidden;background:#e6f6ff;border:8px solid #061a3a;border-radius:44px;width:100%;height:100%;max-width:409px;max-height:868px;display:flex;align-items:center;justify-content:center;color:#00337c}
.pad #app{max-width:1196px;max-height:836px;border-radius:30px}
</style></head><body>
<header><button id="phone" aria-pressed="true">iPhone size</button><button id="pad" aria-pressed="false">iPad size</button></header>
<main><div id="app">Loading MoneyQuest...</div></main>
<script>
const FILES=__FILES__;
const TYPES={js:'text/javascript',wasm:'application/wasm',png:'image/png',json:'application/json'};
const blobs={},urls={};
const nameOf=u=>{u=String(u&&u.url||u);return Object.keys(FILES).find(n=>u===n||u.endsWith('/'+n))};
window.__url=u=>urls[nameOf(u)]||u;
async function unpack(n){const raw=Uint8Array.from(atob(FILES[n]),c=>c.charCodeAt(0));
 const buf=await new Response(new Blob([raw]).stream().pipeThrough(new DecompressionStream('gzip'))).arrayBuffer();
 blobs[n]=new Blob([buf],{type:TYPES[n.split('.').pop()]||'application/octet-stream'});if(n.endsWith('.js'))urls[n]=URL.createObjectURL(blobs[n])}
const realFetch=window.fetch.bind(window);
window.fetch=(u,o)=>{const n=nameOf(u);return n?Promise.resolve(new Response(blobs[n],{status:200,headers:{'Content-Type':blobs[n].type}})):realFetch(u,o)};
for(const id of['phone','pad'])document.getElementById(id).onclick=()=>{document.body.className=id;for(const b of['phone','pad'])document.getElementById(b).setAttribute('aria-pressed',b===id)};
</script>
<script>__BOOT__</script>
<script>
(async()=>{const app=document.getElementById('app');try{await Promise.all(Object.keys(FILES).map(unpack));
_flutter.loader.load({config:{canvasKitBaseUrl:'canvaskit/',canvasKitVariant:'chromium'},onEntrypointLoaded:async e=>{const r=await e.initializeEngine({hostElement:app});app.textContent='';await r.runApp()}})}
catch(e){app.textContent='This browser could not open the preview. Try Chrome or Edge.';console.error(e)}})();
</script></body></html>'''
out=html.replace('ICON',icon).replace('__FILES__',json.dumps(files)).replace('__BOOT__',boot.replace('</script','<\\/script'))
o=root/'build/MoneyQuest-preview.html';o.write_text(out);print(len(out)/1e6)
