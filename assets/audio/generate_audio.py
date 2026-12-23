# Musik dan efek orisinal; generator deterministik untuk dokumentasi PKL.
from pathlib import Path
import numpy as np, wave, math
ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/"assets"/"audio"; OUT.mkdir(parents=True,exist_ok=True)
SR=24000
rng=np.random.default_rng(139)
def arr(d): return np.arange(round(SR*d))/SR
def hz(n): return 440*2**((n-69)/12)
def save(name,x,peak=.85):
    x=np.asarray(x); m=np.max(np.abs(x))
    if m>1e-9:x=x*peak/m
    x=np.clip(x,-1,1)
    with wave.open(str(OUT/(name+".wav")),"wb") as f:
        f.setnchannels(1 if x.ndim==1 else x.shape[1]);f.setsampwidth(2);f.setframerate(SR);f.writeframes((x*32767).astype("<i2").tobytes())
def fade(t,attack=.008,release=.025):
    return np.minimum(1,t/attack)*np.minimum(1,(t[-1]-t)/release)
def noise(t,smooth=7):
    x=rng.normal(0,1,len(t)); return np.convolve(x,np.ones(smooth)/smooth,mode="same")
def pluck(note,d=.65,kind="keys"):
    t=arr(d); f=hz(note); ph=2*np.pi*f*t
    if kind=="keys": y=(np.sin(ph)+.28*np.sin(2*ph)*np.exp(-t*8)+.12*np.sin(3*ph)*np.exp(-t*12)) * np.exp(-t*3.2)
    elif kind=="mallet": y=(np.sin(ph)+.20*np.sin(2.01*ph)*np.exp(-t*12)+.08*np.sin(4.07*ph)*np.exp(-t*17))*np.exp(-t*5.1)
    else:y=(np.sin(ph)+.22*np.sin(2*ph))*np.exp(-t*2.8)
    return y*fade(t,.009,.06)
def pad(note,d):
    t=arr(d);f=hz(note); ph=2*np.pi*f*t
    return (.64*np.sin(ph)+.22*np.sin(ph*1.003)+.14*np.sin(ph*.997)+.11*np.sin(2*ph))*fade(t,.28,.35)
def add(buf,start,signal,gain=1,pan=0):
    i=max(0,round(start*SR));n=min(len(signal),len(buf)-i)
    if n<=0:return
    left=math.sqrt((1-pan)/2);right=math.sqrt((1+pan)/2)
    buf[i:i+n,0]+=signal[:n]*gain*left;buf[i:i+n,1]+=signal[:n]*gain*right
def song(name,bpm,chords,melody,shift=0):
    beat=60/bpm; bars=len(chords);total=bars*4*beat
    b=np.zeros((round(total*SR),2),dtype=np.float32)
    for i,ch in enumerate(chords):
        root,notes=ch; at=i*4*beat
        for k,n in enumerate(notes):
            add(b,at+.035*k,pad(n+shift,4.1*beat),.032,[-.35,.12,.35,-.12][k%4])
        for k,n in enumerate([notes[0],notes[2],notes[1],notes[3],notes[0]+12,notes[2],notes[1],notes[3]]):
            add(b,at+k*.5*beat,pluck(n+shift,beat*.93),.068 if k%2==0 else .044,-.26)
        for k in (0,2.5):
            add(b,at+k*beat,pluck(root+shift,beat*1.6,"bass"),.095,.05)
        for k in (0,2):
            t=arr(.12); kick=np.sin(2*np.pi*(48*t+18*(1-np.exp(-t*25))/25))*np.exp(-t*30)*fade(t,.003,.015)
            add(b,at+k*beat,kick,.037)
        for k in (1,3):
            t=arr(.10); brush=(noise(t,3)-noise(t,16)) * np.exp(-t*36)*fade(t,.003,.02)
            add(b,at+k*beat,brush,.013,.22)
        for k,n,d in melody[i%len(melody)]:
            if n is None:continue
            s=pluck(n+shift,d*beat,"mallet")
            add(b,at+k*beat,s,.14,.19); add(b,at+(k+.25)*beat,s,.024,-.19)
    t=np.arange(len(b))/SR
    b*=np.minimum(1,t/.55)[:,None]*np.minimum(1,(t[-1]-t)/1.05)[:,None]
    save(name,b,.80)
C=(48,[60,64,67,71]);G=(43,[59,62,67,69]);Am=(45,[57,60,64,67]);F=(41,[57,60,65,69]);Dm=(50,[62,65,69,72]);Em=(40,[59,64,67,71])
m1=[[(.5,76,.75),(1.5,79,.65),(2.5,81,.75),(3.5,79,.5)],[(0,74,1.2),(2,76,.8),(3,72,.9)],[(.5,72,.8),(1.5,76,.8),(2.5,79,1.3)],[(0,77,1.5),(2,76,.7),(3,74,.8)],[(0,76,.7),(1,79,1.3),(2.5,84,.7),(3.5,83,.5)],[(0,81,1.2),(1.5,79,.7),(2.5,76,1.3)],[(0,77,.8),(1,81,.8),(2,79,.8),(3,76,.8)],[(0,74,.75),(1,71,.8),(2,72,1.8)]]
m2=[[(0,79,1.2),(1.5,76,.7),(2.5,74,.75),(3.5,76,.5)],[(.5,77,.75),(1.5,81,1.2),(3,79,.8)],[(0,76,.9),(1.5,72,.9),(3,74,.85)],[(0,71,.8),(1,74,.8),(2,76,1.65)],[(.5,84,.7),(1.5,81,.6),(2.5,79,1.25)],[(0,77,.9),(1,76,.7),(2,72,1.7)],[(.5,74,.8),(1.5,77,.8),(2.5,81,1)],[(0,79,1),(1.5,74,.65),(2.5,72,1.4)]]
song("music_kota_ceria",96,[C,G,Am,F,C,Em,F,G,C,G,Am,F,Dm,Am,F,G],m1)
song("music_jelajah_sore",88,[Am,F,C,G,Am,F,Dm,G,Am,F,C,G,Dm,F,G,C],m2,2)
for i in range(1,5):
    t=arr(.18+.014*i);scuff=noise(t,3)*np.exp(-t*26);grain=noise(t,17)*np.exp(-t*13)
    thump=np.sin(2*np.pi*((75+i*5)*t-30*t*t))*np.exp(-t*37)
    y=(.55*thump+.28*scuff+.45*grain)*fade(t,.004,.025)
    save(f"step_{i}",y,.75)
t=arr(.20);sweep=np.sin(2*np.pi*(110*t+150*t*t))*np.exp(-t*15)
save("jump",(.30*sweep+.60*noise(t,5)*np.exp(-t*17)+.18*noise(t,25))*fade(t,.012,.06),.67)
t=arr(.27);land=(.65*np.sin(2*np.pi*(85*t-25*t*t))*np.exp(-t*23)+.38*noise(t,5)*np.exp(-t*18)+.38*noise(t,25)*np.exp(-t*12))*fade(t,.003,.04)
save("land",land,.82)
# Suku kata sintetis pendek, bukan sulih suara teks (dialog tetap dibaca).
for j,notes in enumerate([[69,72,71],[64,67,65],[72,74,70]],1):
    b=np.zeros(round(SR*.52))
    for k,n in enumerate(notes):
        t=arr(.145);f=hz(n)*.50;phase=2*np.pi*(f*t+5*np.sin(t*30)*t)
        sig=(np.sin(phase)+.32*np.sin(2*phase)+.18*np.sin(3*phase)+.18*np.sin(5*phase))*fade(t,.018,.045)
        i=round(k*.136*SR);b[i:i+len(sig)]+=sig
    save(f"talk_{j}",b,.57)
def cue(name,notes,d=.11):
    b=np.zeros(round((len(notes)*d+.45)*SR))
    for i,n in enumerate(notes):
        s=pluck(n,.40,"mallet");k=round(i*d*SR);b[k:k+len(s)]+=s
    save(name,b,.75)
cue("ui_click",[76],.1);cue("correct",[72,76,79,84],.09);cue("try_again",[72,69,72],.12);cue("quest_ready",[67,72,76],.10);cue("quest_done",[72,76,79,84],.12)
# Ambience angin + burung dengan ketukan tidak teratur, tepi fade untuk loop.
t=arr(16);wind=noise(t,80);wind*=.42+.16*np.sin(2*np.pi*t/8)+.14*np.sin(2*np.pi*t/4)
amb=np.stack([wind,wind*.86],1)*.06
for i,at in enumerate([1.7,4.9,5.25,9.8,12.9,13.3]):
    q=arr(.16 if i%2 else .23)
    chirp=np.sin(2*np.pi*(1400*q+3100*q*q+45*np.sin(q*20)*q))*fade(q,.022,.06)*np.exp(-q*2)
    add(amb,at,chirp,.019,(-.45 if i%2 else .43))
amb*=np.minimum(1,t/.6)[:,None]*np.minimum(1,(t[-1]-t)/.6)[:,None]
save("ambience_park",amb,.65)
for f in OUT.glob("*.wav"):
    with wave.open(str(f)) as w: print(f.name,w.getnchannels(),round(w.getnframes()/w.getframerate(),2),f.stat().st_size)
