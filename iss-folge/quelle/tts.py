import json, wave, re, sys, warnings
warnings.filterwarnings("ignore")
import numpy as np
from piper_tts import PiperVoice, SynthesisConfig
v = PiperVoice.load('../voice/de-thorsten-low.onnx')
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
cfg = SynthesisConfig(length_scale=1.1)
SR = 16000
res = []
for i, line in enumerate(open('lines.txt').read().strip().split('\n'), 1):
    sents = re.findall(r'[^.!?]+[.!?]', line)
    audio = []; t = 0.0; segs = []
    for s in sents:
        a = np.concatenate([c.audio_int16_array for c in v.synthesize(s.strip(), cfg)])
        # trim silence
        nz = np.where(np.abs(a) > 300)[0]
        a = a[max(0, nz[0]-400): nz[-1]+1200]
        segs.append({'text': s.strip(), 'start': round(t, 3), 'end': round(t + len(a)/SR, 3)})
        audio.append(a); t += len(a)/SR
        gap = np.zeros(int(0.5*SR), dtype=np.int16); audio.append(gap); t += 0.5
    a = np.concatenate(audio[:-1])
    with wave.open(f'l{i}.wav', 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(a.tobytes())
    res.append({'dur': round(len(a)/SR, 3), 'segs': segs})
    print(i, res[-1]['dur'])
json.dump(res, open('timings.json', 'w'), ensure_ascii=False, indent=1)
print('total', sum(r['dur'] for r in res))
