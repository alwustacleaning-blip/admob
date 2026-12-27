"""Joins the filmed segments, adds the game's own music and effects: mix_trailer.py <framedir> <out.mp4>"""
import json, subprocess, sys, wave, numpy as np, os
D, OUT = sys.argv[1:3]; SR = 44100
ROOT = os.path.join(os.path.dirname(__file__), '..')
CUE = {'boom':'boom','move':'drop','wall':'wall','fix':'fix','collapse':'collapse','quake':'quake','cat':'meow','cat_step':'step','orb':'orb','warn':'warn','hit':'hit','bolt':'thunder'}
def load(n):
    r = subprocess.run(['ffmpeg','-loglevel','error','-i',f'{ROOT}/assets/audio/{n}.ogg','-f','s16le','-ac','2','-ar',str(SR),'-'], capture_output=True).stdout
    return np.frombuffer(r, '<i2').reshape(-1, 2) / 32768
seg = [json.load(open(f'{D}/{i}.json')) for i in range(4)]; END = 3.0
total = sum(s['len'] for s in seg) + END; mix = np.zeros((int(total*SR)+SR, 2))
def add(x, t, g): 
    i = int(t*SR); n = min(len(x), len(mix)-i); mix[i:i+n] += x[:n]*g
r, te = load('music_round'), load('music_tense'); body = total-END
add(r[:int(body*SR)], 0, .42); add(te[:int(body*SR)], 0, .30)
t = 0; last = {}
for s in seg:
    add(load('tick'), t, .5)
    for at, name, arg in s['ev']:
        c = CUE.get(name) or ({'flood':'splash','meteor':'laser','quake':'wall','cat':'pick'}.get(arg) if name == 'special' else None)
        if c and t+at-last.get(c,-1) > .12: add(load(c), t+at, .75); last[c] = t+at
    t += s['len']
add(load('meow'), sum(s['len'] for s in seg[:2])+.15, .9); add(load('win'), t, .8)
mix = np.tanh(mix*1.1); mix = mix[:int(total*SR)]; mix[-int(.4*SR):] *= np.linspace(1,0,int(.4*SR))[:,None]
w = wave.open(f'{D}/a.wav','wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((mix*32000).astype('<i2').tobytes()); w.close()
inp = []; [inp.extend(['-framerate','30','-i',f'{D}/{i}_%04d.jpg']) for i in range(4)]
subprocess.run(['ffmpeg','-y','-loglevel','error',*inp,'-loop','1','-framerate','30','-t',str(END),'-i',f'{D}/end.png','-i',f'{D}/a.wav','-filter_complex','[0][1][2][3][4]concat=n=5:v=1,format=yuv420p[v]','-map','[v]','-map','5:a','-c:v','libx264','-crf','19','-preset','medium','-c:a','aac','-b:a','160k','-movflags','+faststart','-shortest',OUT], check=True)
print(OUT, round(total,1), 's')
