import json, wave, re, sys, warnings
warnings.filterwarnings("ignore")
import numpy as np
from piper_tts import PiperVoice, SynthesisConfig
MODEL=sys.argv[1] if len(sys.argv)>1 else 'de_DE-thorsten-high'
SPK=sys.argv[2] if len(sys.argv)>2 and sys.argv[2]!='-' else None
LS=float(sys.argv[3]) if len(sys.argv)>3 else 0.95
MAP=json.loads(sys.argv[4]) if len(sys.argv)>4 else {}
D=f'../voices/vits-piper-{MODEL}/{MODEL}.onnx'
v = PiperVoice.load(D); cj=json.load(open(D+'.json')); SR = cj['audio']['sample_rate']
sid=cj.get('speaker_id_map',{}).get(SPK) if SPK else None
orig = v.phonemize
def fixed(text):
    out = []
    for sent in orig(text):
        s = []
        for p in sent:
            if p in MAP: s.append(MAP[p])
            else: s.append(p)
        out.append(s)
    return out
v.phonemize = fixed
NS=float(sys.argv[5]) if len(sys.argv)>5 else None
cfg = SynthesisConfig(length_scale=LS, speaker_id=sid, **({'noise_scale':NS} if NS else {}))
GAP=0.22
RESP={'Rückspiegel':'Rück-Spiegel','Lichthupe':'Licht-Hupe','Käsebrot':'Käse-Brot','Überholvorgang':'Überhohl-Vorgang','überholen':'überhohlen'}
def resp(s):
    for k,r in RESP.items(): s=s.replace(k,r)
    return s
def trim(a):
    # gentle trim: keep quiet consonants at both ends
    e=np.abs(a.astype(float)); k=int(.01*SR); env=np.convolve(e,np.ones(k)/k,'same'); nz=np.where(env>60)[0]
    return a[max(0,nz[0]-int(.04*SR)): min(len(a),nz[-1]+int(.12*SR))]
res = []
for i, line in enumerate(open('lines.txt').read().strip().split('\n'), 1):
    sents = re.findall(r'[^.!?]+[.!?]', line)
    audio = []; t = 0.0; segs = []
    for s in sents:
        a = trim(np.concatenate([c.audio_int16_array for c in v.synthesize(resp(s.strip()), cfg)]))
        segs.append({'text': s.strip(), 'start': round(t, 3), 'end': round(t + len(a)/SR, 3)})
        audio.append(a); t += len(a)/SR
        audio.append(np.zeros(int(GAP*SR), dtype=np.int16)); t += GAP
    a = np.concatenate(audio[:-1])
    with wave.open(f'l{i}.wav', 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(a.tobytes())
    res.append({'dur': round(len(a)/SR, 3), 'segs': segs})
json.dump(res, open('timings.json', 'w'), ensure_ascii=False, indent=1)
print('n',len(res),'total', sum(r['dur'] for r in res), 'sr', SR)
