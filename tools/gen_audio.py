"""Synthesises every sound and music loop in the game. No samples are used."""
import numpy as np, subprocess, wave, os
SR=44100; OUT=os.path.join(os.path.dirname(__file__),'..','assets','audio'); rng=np.random.default_rng(7)
def t(d): return np.arange(int(SR*d))/SR
def env(n,a=.005,r=.1,curve=3):
    x=np.ones(n); A=max(1,int(a*SR)); x[:A]=np.linspace(0,1,A); R=min(n,int(r*SR)); x[-R:]*=np.linspace(1,0,R)**curve; return x
def lp(x,f):
    X=np.fft.rfft(x); fr=np.fft.rfftfreq(len(x),1/SR); return np.fft.irfft(X/(1+(fr/f)**4),len(x))
def hp(x,f):
    X=np.fft.rfft(x); fr=np.fft.rfftfreq(len(x),1/SR); return np.fft.irfft(X*(fr/f)**4/(1+(fr/f)**4),len(x))
def noise(d): return rng.uniform(-1,1,int(SR*d))
def sweep(f0,f1,d,k=1): 
    T=t(d); f=f0+(f1-f0)*(T/d)**k; return np.sin(2*np.pi*np.cumsum(f)/SR)
def bell(f,d,dec=5): 
    T=t(d); return sum(a*np.sin(2*np.pi*f*m*T)*np.exp(-T*dec*(1+.6*i)) for i,(m,a) in enumerate([(1,1),(2.01,.45),(3.02,.25),(5.1,.12)]))
def pluck(f,d,dec=7): 
    T=t(d); return (np.sin(2*np.pi*f*T)+.5*np.sin(4*np.pi*f*T)*np.exp(-T*9)+.22*np.sin(8*np.pi*f*T)*np.exp(-T*22))*np.exp(-T*dec)*env(len(T),.003,.03)
def add(b,x,at,g=1):
    i=int(at*SR); n=min(len(x),len(b)-i)
    if n>0: b[i:i+n]+=x[:n]*g
def save(name,x,q=4,norm=.85):
    x=np.atleast_2d(x); x=x/max(1e-9,np.abs(x).max())*norm; d=(x.T*32767).astype('<i2')
    w=wave.open('/tmp/_a.wav','wb'); w.setnchannels(x.shape[0]); w.setsampwidth(2); w.setframerate(SR); w.writeframes(d.tobytes()); w.close()
    subprocess.run(['ffmpeg','-y','-loglevel','error','-i','/tmp/_a.wav','-c:a','libvorbis','-q:a',str(q),f'{OUT}/{name}.ogg'],check=True)
def seq(d,*parts):
    b=np.zeros(int(SR*d)); [add(b,x,a,g) for a,x,g in parts]; return b
# --- effects
save('tap',seq(.12,(0,sweep(900,1300,.07)*env(int(SR*.07),.002,.06),1)))
save('pick',seq(.2,(0,sweep(300,760,.16)*env(int(SR*.16),.004,.1),1),(.02,sweep(600,1500,.1)*env(int(SR*.1),.004,.08),.3)))
save('drop',seq(.3,(0,sweep(260,90,.18)*env(int(SR*.18),.002,.15),1),(0,lp(noise(.12),900)*env(int(SR*.12),.001,.1),1.2),(.06,pluck(520,.2),.4)))
save('wall',seq(.4,*[(i*.055,lp(noise(.08),1600+i*300)*env(int(SR*.08),.001,.07)+.6*sweep(240+i*70,120,.08),.9) for i in range(4)]))
save('fix',seq(.6,*[(i*.07,pluck(f,.35),.8) for i,f in enumerate([523,659,784,1047])]))
save('splash',lp(noise(.5),2600)*env(int(SR*.5),.01,.45)*(1+.5*np.sin(t(.5)*70)))
save('blow',lp(noise(.55),1500)*np.sin(np.pi*t(.55)/.55)**1.3)
save('laser',sweep(1900,260,.3,.6)*env(int(SR*.3),.002,.2)+.3*hp(noise(.3),3000)*env(int(SR*.3),.001,.28))
save('click',seq(.12,(0,hp(noise(.02),2500)*env(int(SR*.02),.001,.018),1),(.015,pluck(880,.1,30),.6)))
save('boom',lp(noise(1.1),500)*np.exp(-t(1.1)*4)*1.6+sweep(110,32,1.1,.4)*np.exp(-t(1.1)*3.2))
save('quake',lp(noise(1.6),170)*np.sin(np.pi*t(1.6)/1.6)*2.4*(1+.6*np.sin(t(1.6)*48)))
save('thunder',hp(noise(1.3),500)*np.exp(-t(1.3)*22)*1.2+lp(noise(1.3),350)*np.exp(-t(1.3)*3)*2)
save('collapse',seq(1.0,(0,lp(noise(.9),800)*np.exp(-t(.9)*4),1.3),*[(rng.uniform(.05,.6),lp(noise(.07),2200)*env(int(SR*.07),.001,.06),.7) for _ in range(9)],(0,sweep(420,120,.5)*env(int(SR*.5),.01,.3),.35)))
save('hit',seq(.25,(0,sweep(320,140,.13)*env(int(SR*.13),.001,.1),1),(0,lp(noise(.08),1800)*env(int(SR*.08),.001,.07),.7)))
save('warn',seq(.5,(0,pluck(988,.2,10),1),(.14,pluck(740,.3,9),1)))
save('orb',seq(.6,(0,bell(1318,.5),.8),(.07,bell(1976,.5),.6)))
save('no',seq(.25,(0,sweep(210,170,.1)*env(int(SR*.1),.003,.05),1),(.11,sweep(180,140,.12)*env(int(SR*.12),.003,.06),1)))
save('tick',seq(.08,(0,hp(noise(.012),3500)*env(int(SR*.012),.0005,.01),.6),(0,pluck(1568,.07,55),1)))
save('coin',seq(.4,(0,bell(1568,.12,12),.8),(.06,bell(2093,.33,9),.9)))
def meow():
    d=.75; T=t(d); f=430+240*np.sin(np.pi*(T/d)**.7)-70*T; ph=2*np.pi*np.cumsum(f)/SR
    s=sum(np.sin(ph*k)/k**1.1*np.exp(-((f*k-(900+1100*np.sin(np.pi*T/d)))/900)**2) for k in range(1,14)); return s*np.sin(np.pi*T/d)**.6
save('meow',meow()); save('step',seq(.35,(0,sweep(95,45,.25)*env(int(SR*.25),.002,.2),1.4),(0,lp(noise(.2),350)*env(int(SR*.2),.002,.18),1)))
save('float',sweep(330,880,.8)*np.sin(np.pi*t(.8)/.8)*(1+.3*np.sin(t(.8)*40)))
save('power',seq(.4,(0,np.sign(sweep(110,220,.3))*env(int(SR*.3),.01,.2)*.25,1),(.05,pluck(660,.3),.8)))
ch=[523.25,659.25,783.99,1046.5]
save('win',seq(2.2,*[(i*.12,bell(f,1.2,3.5),.7) for i,f in enumerate(ch)],*[(.55,bell(f,1.6,2.6),.55) for f in ch],*[(.9+i*.05,bell(2093*(1+.12*i),.6,7),.18) for i in range(6)]))
save('lose',seq(1.8,*[(i*.26,pluck(f,.9,3),.8) for i,f in enumerate([392,349,311,233])]))
save('star',seq(.7,(0,bell(1046,.6,5),1),(.05,bell(1568,.6,5),.7)))
save('level',seq(1.2,*[(i*.08,bell(f,.7,5),.6) for i,f in enumerate([523,587,659,784,1047,1319])]))
# --- music. Everything is written to an exact bar grid with wrap-around tails.
N=lambda m:440*2**((m-69)/12)
def loop(bpm,bars,fn):
    beat=60/bpm; L=int(round(bars*4*beat*SR)); buf=np.zeros((2,L+SR*3))
    def put(x,b,g=1,pan=0.):
        i=int(b*beat*SR); n=min(len(x),buf.shape[1]-i); buf[0,i:i+n]+=x[:n]*g*(1-pan)**.5; buf[1,i:i+n]+=x[:n]*g*(1+pan)**.5
    fn(put,beat); out=buf[:,:L]; out[:,:SR*3]+=buf[:,L:L+SR*3]; return out
kick=lambda:sweep(150,42,.22,.35)*env(int(SR*.22),.001,.18)
hat=lambda d=.05:hp(noise(d),6500)*env(int(SR*d),.001,d*.9)
def clap(): x=hp(noise(.16),1500)*env(int(SR*.16),.001,.15); x[:int(SR*.1)]+=.5*sweep(240,170,.1)*env(int(SR*.1),.001,.08); return x
def pad(m,d): 
    T=t(d); return sum(np.sin(2*np.pi*N(m)*k*(1+dt)*T+p)/k**1.6 for k in (1,2,3) for dt,p in((-.003,0),(.003,1)))*np.sin(np.pi*np.minimum(T/d,1))**.5
def bass(m,d): 
    T=t(d); return np.tanh(1.8*(np.sin(2*np.pi*N(m)*T)+.4*np.sin(4*np.pi*N(m)*T)))*np.exp(-T*3)*env(len(T),.004,.04)
prog=[(57,[0,3,7,10]),(53,[0,4,7,11]),(60,[0,4,7,11]),(55,[0,4,7,9])]
def menu(put,beat):
    mel=[76,None,79,81,None,79,76,None,72,None,74,76,None,74,72,69]
    for bar in range(16):
        r,c=prog[bar%4]
        for n in c: put(pad(r+n,4*beat*1.05),bar*4,.07,(n-5)/12)
        for b in (0,1.5,2.5): put(bass(r-24,beat*1.2),bar*4+b,.28)
        for i in range(8): put(pluck(N(r+12+c[[0,2,1,3,2,1,3,2][i]]),.6,6),bar*4+i*.5,.16,.5 if i%2 else -.5)
        if bar>=4:
            for i in range(4):
                m=mel[(bar%4)*4+i]
                if m: put(bell(N(m),1.1,3.4),bar*4+i,.13,.1)
        if bar>=8:
            for b in range(4): put(hat(),bar*4+b+.5,.10,.3)
            put(kick(),bar*4,.4); put(kick(),bar*4+2.5,.3)
            put(pluck(1568,.07,55),bar*4+1,.1,-.4); put(pluck(1318,.07,55),bar*4+3,.1,.4)
save('music_menu',loop(92,16,menu),3,.8)
def base(put,beat):
    for bar in range(16):
        r,c=prog[bar%4]; r-=0
        for i in range(8): put(bass(r-24+(12 if i in(3,6) else 0),beat*.55),bar*4+i*.5,.26)
        for b in range(4): put(kick(),bar*4+b,.5); put(hat(),bar*4+b+.5,.13,.25)
        for b in (1,3): put(clap(),bar*4+b,.22)
        for i in range(16):
            if (i*5)%8<5: put(pluck(N(r+12+c[(i*3+bar)%4]),.3,11),bar*4+i*.25,.13,np.sin(i*1.7)*.6)
        for b in range(4): put(pluck(1568 if b%2==0 else 1318,.07,55),bar*4+b,.09,-.5 if b%2 else .5)
        if bar%8>=4:
            for n in c[:3]: put(pad(r+n+12,4*beat),bar*4,.045)
save('music_round',loop(120,16,base),3,.8)
def tense(put,beat):
    for bar in range(16):
        r,c=prog[bar%4]
        for i in range(16):
            put(hat(.03),bar*4+i*.25,.11 if i%4 else .18,.4 if i%2 else -.4)
            T=t(beat*.24); f=N(r+12+c[i%4]); s=sum(np.sin(2*np.pi*f*k*T)/k for k in range(1,9))*env(len(T),.004,.04); put(lp(s,2600),bar*4+i*.25,.085,np.cos(i)*.5)
        for b in (0,.75,1.5,2,2.75,3.5): put(kick(),bar*4+b,.3)
        for b in (0,2): put(pad(r+19,2*beat),bar*4+b,.05)
save('music_tense',loop(120,16,tense),3,.75)
