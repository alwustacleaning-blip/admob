"""Builds a page for a browser preview from build/web: python3 tools/make_web.py <outdir>
The engine file is split because some hosts limit file size."""
import pathlib, re, shutil, sys
R = pathlib.Path(__file__).resolve().parent.parent; W = R/'build/web'; O = pathlib.Path(sys.argv[1]); O.mkdir(parents=True, exist_ok=True)
b = (W/'index.wasm').read_bytes(); n = 16*1024*1024; parts = [b[i:i+n] for i in range(0, len(b), n)]
for i, p in enumerate(parts): (O/f'engine{i}.bin').write_bytes(p)
(O/'game.bin').write_bytes((W/'index.pck').read_bytes())
for f in ('index.js', 'index.audio.worklet.js', 'index.audio.position.worklet.js'): shutil.copy(W/f, O/f)
shutil.copy(R/'store/graphics/icon_512.png', O/'icon.png')
cfg = re.search(r'const GODOT_CONFIG = (\{.*?\});', (W/'index.html').read_text()).group(1)
(O/'index.html').write_text('''<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1,user-scalable=no">
<title>60 Second City</title>
<meta name="claude:search" content="Playable browser preview of 60 Second City, a mobile game. A tiny 3D city stands on a clock face and the player has 60 seconds to save it from fires, floods, meteors, blackouts or a giant cat. Drag buildings, build walls and tap hazards. Casual arcade strategy, portrait, six languages.">
<style>
html,body{margin:0;height:100%;background:#2b2850;overflow:hidden;touch-action:none}
#stage{position:fixed;inset:0;margin:auto;max-width:62vh}
canvas{display:block;width:100%;height:100%;outline:none}
#load{position:fixed;inset:0;display:grid;place-content:center;justify-items:center;gap:18px;background:#5b43c9;color:#fff;font:600 18px/1.4 system-ui,sans-serif;text-align:center}
#load img{width:min(46vw,200px);border-radius:22%}
#bar{width:220px;height:14px;border-radius:9px;background:#2b2850;overflow:hidden}#bar i{display:block;height:100%;width:0;background:#ffc93c}
</style></head><body>
<div id="stage"><canvas id="canvas" tabindex="0"></canvas></div>
<div id="load"><img src="icon.png" alt=""><div id="bar"><i></i></div><span id="msg">Loading… جارٍ التحميل</span></div>
<script src="index.js"></script>
<script>
{
const cfg = ''' + cfg + ''';
const PARTS = ''' + str([f'engine{i}.bin' for i in range(len(parts))]) + ''', TOTAL = ''' + str(len(b)) + ''';
const msg = document.getElementById('msg'), bar = document.querySelector('#bar i'), load = document.getElementById('load');
const fail = e => { msg.textContent = 'This browser could not start the game. ' + (e && e.message || e); };
const real = window.fetch.bind(window);
// The engine asks for index.wasm and index.pck; serve them from the split files.
window.fetch = async (u, o) => {
  const s = String(u && u.url || u);
  if (s.endsWith('index.pck')) return real('game.bin', o);
  if (!s.endsWith('index.wasm')) return real(u, o);
  let got = 0;
  const bufs = await Promise.all(PARTS.map(async p => {
    const r = await real(p); if (!r.ok) throw new Error('file missing: ' + p);
    const rd = r.body.getReader(), out = [];
    for (;;) { const {done, value} = await rd.read(); if (done) break; out.push(value); got += value.length; bar.style.width = Math.round(got / TOTAL * 100) + '%'; }
    return new Blob(out);
  }));
  return new Response(new Blob(bufs), {headers: {'Content-Type': 'application/wasm'}});
};
cfg.canvas = document.getElementById('canvas');
cfg.canvasResizePolicy = 0; cfg.ensureCrossOriginIsolationHeaders = false; cfg.serviceWorker = '';
const fit = () => { const r = document.getElementById('stage').getBoundingClientRect(), k = Math.min(window.devicePixelRatio || 1, 2); cfg.canvas.width = r.width * k; cfg.canvas.height = r.height * k; };
fit(); addEventListener('resize', fit);
try { new Engine(cfg).startGame().then(() => load.remove(), fail); } catch (e) { fail(e); }
}
</script></body></html>''')
print(sorted((f.name, f.stat().st_size) for f in O.iterdir()))
