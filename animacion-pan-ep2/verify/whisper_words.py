import wave, numpy as np, json, sys
from faster_whisper import WhisperModel
model = WhisperModel('small', device='cpu', compute_type='int8')
for path in sys.argv[1:]:
    w = wave.open(path)
    n = w.getnframes()
    audio = np.frombuffer(w.readframes(n), dtype=np.int16).astype(np.float32) / 32768.0
    segments, info = model.transcribe(audio, language='es', beam_size=5, word_timestamps=True)
    words = []
    for s in segments:
        for wd in s.words:
            words.append((round(wd.start,2), round(wd.end,2), wd.word))
    print(path, json.dumps(words, ensure_ascii=False))
