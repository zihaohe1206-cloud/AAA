"""Transcribe an audio file with faster-whisper; write SRT and print timing.

usage: python transcribe.py AUDIO OUT.srt [--model small] [--device cuda|cpu] [--lang en]
"""
import argparse, os, sys, time, glob


def add_cuda_dlls():
    # pip-installed nvidia-* wheels put DLLs under site-packages/nvidia/*/bin
    base = os.path.join(sys.prefix, "Lib", "site-packages", "nvidia")
    for d in glob.glob(os.path.join(base, "*", "bin")):
        os.add_dll_directory(d)
        os.environ["PATH"] = d + os.pathsep + os.environ["PATH"]


def ts(t):
    h, r = divmod(t, 3600); m, s = divmod(r, 60)
    return f"{int(h):02}:{int(m):02}:{s:06.3f}".replace(".", ",")


p = argparse.ArgumentParser()
p.add_argument("audio"); p.add_argument("out")
p.add_argument("--model", default="small")
p.add_argument("--device", default="cuda")
p.add_argument("--lang", default=None)
p.add_argument("--prompt", default=None, help="glossary / context passed as initial_prompt")
a = p.parse_args()
add_cuda_dlls()
from faster_whisper import WhisperModel

t0 = time.time()
m = WhisperModel(a.model, device=a.device, compute_type="float16" if a.device == "cuda" else "int8")
t1 = time.time()
segs, info = m.transcribe(a.audio, language=a.lang, vad_filter=True, initial_prompt=a.prompt)
n = 0
with open(a.out, "w", encoding="utf-8") as f:
    for i, s in enumerate(segs, 1):
        f.write(f"{i}\n{ts(s.start)} --> {ts(s.end)}\n{s.text.strip()}\n\n"); n = i
t2 = time.time()
print(f"model={a.model} device={a.device} lang={info.language} audio_sec={info.duration:.0f} "
      f"load_sec={t1-t0:.1f} transcribe_sec={t2-t1:.1f} segments={n}")
