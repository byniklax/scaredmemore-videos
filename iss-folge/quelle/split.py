import wave,numpy as np,re,sys,json
sys.path.insert(0,'../asr'); from tr import load,rec
a,sr=load('charon/full.wav'); gaps=np.load('charon/gaps.npy')
lines=open('lines.txt').read().strip().split('\n')
S=[];L=[]
for li,l in enumerate(lines):
    for s in re.findall(r'[^.!?]+[.!?]',l): S.append(s.strip()); L.append(li)
n=len(S); G=len(gaps); print(n,G)
# voiced start/end
k=int(.02*sr); env=np.sqrt(np.convolve(a*a,np.ones(k)/k,'same')); nz=np.where(env>0.012)[0]; t0=nz[0]/sr; t1=nz[-1]/sr
ch=[len(s) for s in S]; rate=(t1-t0-sum(e-s for s,e in gaps))/sum(ch)
# DP: boundaries b_0=start, choose n-1 gaps increasing
INF=1e18; cost=np.full((n,G+1),INF); prev=np.zeros((n,G+1),int)
def segdur(gi,gj): # from after gap gi (or start if -1) to before gap gj (or end if G)
    s=t0 if gi<0 else gaps[gi][1]; e=t1 if gj>=G else gaps[gj][0]
    inner=sum(gaps[x][1]-gaps[x][0] for x in range(gi+1,gj)); return e-s-inner
for g in range(G+1): cost[0,g]=(segdur(-1,g)-ch[0]*rate)**2
for i in range(1,n):
    for g in range(i,G+1):
        for p in range(i-1,g):
            c=cost[i-1,p]+(segdur(p,g)-ch[i]*rate)**2 - .3*(gaps[p][1]-gaps[p][0])
            if c<cost[i,g]: cost[i,g]=c; prev[i,g]=p
b=[G]; 
for i in range(n-1,0,-1): b.append(prev[i,b[-1]])
b=b[::-1]  # b[i]= gap index ending sentence i
segs=[]
for i in range(n):
    s=t0 if i==0 else gaps[b[i-1]][1]; e=t1 if b[i]>=G else gaps[b[i]][0]; segs.append((s,e))
res=[]
for li in range(len(lines)):
    idx=[i for i in range(n) if L[i]==li]; s0=max(0,segs[idx[0]][0]-.05); e1=min(len(a)/sr,segs[idx[-1]][1]+.12)
    x=(a[int(s0*sr):int(e1*sr)]*32767).astype(np.int16)
    w=wave.open(f'l{li+1}.wav','wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(sr); w.writeframes(x.tobytes()); w.close()
    sg=[]
    for i in idx:
        st=rec.create_stream(); st.accept_waveform(sr,np.concatenate([np.zeros(sr//4,np.float32),a[int(segs[i][0]*sr):int(segs[i][1]*sr)+int(.1*sr)],np.zeros(sr//4,np.float32)])); rec.decode_stream(st)
        print(f"{segs[i][0]:6.2f}-{segs[i][1]:6.2f} | {S[i]} => {st.result.text.strip()}",flush=True)
        sg.append({'text':S[i],'start':round(segs[i][0]-s0,3),'end':round(segs[i][1]-s0,3)})
    res.append({'dur':round(e1-s0,3),'segs':sg})
json.dump(res,open('timings.json','w'),ensure_ascii=False,indent=1); print('total',sum(r['dur'] for r in res))
