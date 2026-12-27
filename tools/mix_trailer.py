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
from PIL import Image, ImageDraw, ImageFont
def font(s):
    x = ImageFont.truetype(f'{ROOT}/assets/fonts/BalooBhaijaan2.ttf', s); x.set_variation_by_axes([800]); return x
card = Image.new('RGB', (720, 1280), '#5b43c9'); d = ImageDraw.Draw(card)
icon = Image.open(f'{ROOT}/store/graphics/icon_512.png').convert('RGB').resize((430, 430)); m = Image.new('L', (430, 430), 0)
ImageDraw.Draw(m).rounded_rectangle([0, 0, 429, 429], 95, fill=255); card.paste(icon, (145, 250), m)
d.text((360, 790), 'Panicopolis', font=font(120), fill='#ffc93c', anchor='mm', stroke_width=10, stroke_fill='#2b2850')
for y, line in ((900, 'Every building has a face.'), (955, 'Save them all.')): d.text((360, y), line, font=font(42), fill='white', anchor='mm')
card.save(f'{D}/end.png')
inp = []; [inp.extend(['-framerate','30','-i',f'{D}/{i}_%04d.jpg']) for i in range(4)]
subprocess.run(['ffmpeg','-y','-loglevel','error',*inp,'-loop','1','-framerate','30','-t',str(END),'-i',f'{D}/end.png','-i',f'{D}/a.wav','-filter_complex','[0][1][2][3][4]concat=n=5:v=1,format=yuv420p[v]','-map','[v]','-map','5:a','-c:v','libx264','-crf','19','-preset','medium','-c:a','aac','-b:a','160k','-movflags','+faststart','-shortest',OUT], check=True)
print(OUT, round(total,1), 's')
