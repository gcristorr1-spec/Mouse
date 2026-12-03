import wave, json, sys
import numpy as np
from faster_whisper import WhisperModel
w = wave.open("build/narracion-16k.wav")
n = w.getnframes()
data = np.frombuffer(w.readframes(n), dtype=np.int16).astype(np.float32) / 32768.0
m = WhisperModel("small", device="cpu", compute_type="int8")
segs, info = m.transcribe(data, language="es", word_timestamps=True, vad_filter=False)
out = []
for s in segs:
    out.append({"start": s.start, "end": s.end, "text": s.text.strip(),
                "words": [{"w": wd.word, "s": round(wd.start,2), "e": round(wd.end,2)} for wd in (s.words or [])]})
json.dump(out, open("build/transcripcion.json","w"), ensure_ascii=False, indent=1)
print("segmentos:", len(out))
for s in out:
    print(f'{s["start"]:7.2f} -> {s["end"]:7.2f}  {s["text"]}')
