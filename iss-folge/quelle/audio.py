import json, wave, numpy as np
SR=44100
tm=json.load(open('timings.json')); info=json.load(open('info.json'))
ST=info['starts']; TOTAL=info['total']; LEAD=.3
N=int(TOTAL*SR)+SR
out=np.zeros(N)
def add(sig,t,g=1.0):
    i=int(t*SR); j=min(N,i+len(sig)); out[i:j]+=sig[:j-i]*g
seg=lambda i,j: ST[i]+LEAD+tm[i]['segs'][j]['start']
# narration
voice=np.zeros(N)
for i in range(len(tm)):
    w=wave.open(f'l{i+1}.wav'); a=np.frombuffer(w.readframes(w.getnframes()),dtype=np.int16).astype(float)/32768
    x=np.arange(int(len(a)*SR/w.getframerate()))*w.getframerate()/SR; a=np.interp(x,np.arange(len(a)),a)
    s=int((ST[i]+LEAD)*SR); voice[s:s+len(a)]+=a[:N-s]
rng=np.random.default_rng(3)
def env(n,a=.01,r=.1):
    e=np.ones(n); na=int(a*SR); nr=int(r*SR); e[:na]=np.linspace(0,1,na); e[-nr:]=np.linspace(1,0,nr); return e
def tone(f,d,dec=6,h=(1,.3,.1)):
    t=np.arange(int(d*SR))/SR; s=sum(a*np.sin(2*np.pi*f*(k+1)*t) for k,a in enumerate(h)); return s*np.exp(-dec*t)
def lp(x,k):
    y=np.empty_like(x); acc=0.0
    c=np.cumsum(np.insert(x,0,0)); y=(c[k:]-c[:-k])/k; return np.pad(y,(0,len(x)-len(y)))
# road / engine hum, fades out in space
t=np.arange(N)/SR
hum=lp(rng.standard_normal(N),220)*5+.18*np.sin(2*np.pi*92*t)*(1+.2*np.sin(2*np.pi*7*t))+.1*np.sin(2*np.pi*184*t)
fade=np.clip((ST[12]+.5-t)/3,0,1); out+=hum*.09*fade
# light quiz-show music: plucked bass + marimba
bpm=96; beat=60/bpm
prog=[(130.81,[261.63,329.63,392.0]),(110.0,[220.0,261.63,329.63]),(87.31,[174.61,220.0,261.63]),(98.0,[196.0,246.94,293.66])]
mel=[0,2,1,2,0,1,2,1]
b=0; tt=0.0
while tt<TOTAL-1.0:
    root,ch=prog[(b//4)%4]
    if b%2==0: add(tone(root/2,.5,5,(1,.5,.2)),tt,.16)
    else: 
        for f in ch: add(tone(f,.25,14),tt,.035)
    for k in range(2):
        f=ch[mel[(b*2+k)%8]]*2; add(tone(f,.3,11,(1,.15)),tt+k*beat/2,.05)
    b+=1; tt+=beat
# UI pops for cards
def pop(tm_,f=880):
    add(tone(f,.12,30,(1,.2)),tm_,.22); add(tone(f*1.5,.14,26,(1,.2)),tm_+.06,.18)
for tt in [seg(0,3)+.1,seg(1,0)+.4,seg(1,2)+.2,seg(2,0)+.9,seg(2,2)+.1,seg(3,0)+.5,seg(3,2)+.2,seg(4,1)+.1,seg(5,1)+.2,seg(6,0)+.2,seg(6,1)+.6,seg(7,0)+.3,seg(10,1)+1.3,seg(11,0)+1.2,seg(11,2)+.3,seg(12,0)+.2,seg(12,2)]: pop(tt)
for i in [0,1,3]: pop(seg(9,i)-.05,660)
pop(seg(11,1)+.5,1046)
d=1.1; tt_=np.arange(int(d*SR))/SR
horn=(np.sign(np.sin(2*np.pi*155*tt_))*.5+np.sign(np.sin(2*np.pi*196*tt_))*.5); horn=lp(horn,25)*env(len(horn),.03,.15)
add(horn,seg(2,2)-1.2,.14)
th=np.sin(2*np.pi*70*np.arange(int(.3*SR))/SR)*np.exp(-14*np.arange(int(.3*SR))/SR)+lp(rng.standard_normal(int(.3*SR)),8)*np.exp(-40*np.arange(int(.3*SR))/SR)
add(th,seg(4,2)+.7,.6)
for k,f in enumerate([659.25,783.99,1046.5]): add(tone(f,.6,5,(1,.3)),seg(10,0)+.5+k*.09,.16)
add(th,seg(11,1)-.35,.7)
a0=seg(11,1); d=ST[12]+1.4-a0; n=int(d*SR); w=lp(rng.standard_normal(n),60)*8; w*=np.sin(np.linspace(0,np.pi,n))**.7; add(w,a0,.22)
out=out*0.42+voice*1.0
# ending fade
out*=np.clip((TOTAL-t)/0.6,0,1)
out=out/np.max(np.abs(out))*.93
st=(out*32767).astype(np.int16)
w=wave.open('mix.wav','wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(st[:int(TOTAL*SR)].tobytes()); w.close()
print('ok',TOTAL, float(np.sqrt(np.mean(voice**2))), float(np.sqrt(np.mean((out-voice)**2))))
