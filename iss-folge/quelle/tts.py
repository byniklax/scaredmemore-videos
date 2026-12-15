import json, wave, re, warnings
warnings.filterwarnings("ignore")
import numpy as np
from piper_tts import PiperVoice, SynthesisConfig
D='../voices/vits-piper-de_DE-thorsten-high/de_DE-thorsten-high.onnx'
v = PiperVoice.load(D); SR = json.load(open(D+'.json'))['audio']['sample_rate']
orig = v.phonemize
def fixed(text):
    out = []
    for sent in orig(text):
        s = []
        for p in sent:
            if p == '̧' and s and s[-1] == 'c': s[-1] = 'ç'
            else: s.append(p)
        out.append(s)
    return out
v.phonemize = fixed
cfg = SynthesisConfig(length_scale=0.97)
GAP=0.32
res = []
for i, line in enumerate(open('lines.txt').read().strip().split('\n'), 1):
    sents = re.findall(r'[^.!?]+[.!?]', line)
    audio = []; t = 0.0; segs = []
    for s in sents:
        a = np.concatenate([c.audio_int16_array for c in v.synthesize(s.strip(), cfg)])
        nz = np.where(np.abs(a) > 300)[0]
        a = a[max(0, nz[0]-int(.025*SR)): nz[-1]+int(.07*SR)]
        segs.append({'text': s.strip(), 'start': round(t, 3), 'end': round(t + len(a)/SR, 3)})
        audio.append(a); t += len(a)/SR
        audio.append(np.zeros(int(GAP*SR), dtype=np.int16)); t += GAP
    a = np.concatenate(audio[:-1])
    with wave.open(f'l{i}.wav', 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(a.tobytes())
    res.append({'dur': round(len(a)/SR, 3), 'segs': segs})
json.dump(res, open('timings.json', 'w'), ensure_ascii=False, indent=1)
print('n',len(res),'total', sum(r['dur'] for r in res), 'sr', SR)
