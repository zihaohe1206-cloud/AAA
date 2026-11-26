"""Transcribe an audio file with faster-whisper; write SRT atomically and print timing.

usage: python transcribe.py AUDIO OUT.srt [--model large-v3-turbo] [--device auto|cuda|cpu] [--lang zh] [--prompt TEXT]
Exit code 0 only when every segment was written; OUT.srt is replaced at the end, never left half-written.
"""
import argparse, glob, os, sys, time


def add_cuda_dlls():
    # pip-installed nvidia-* wheels put DLLs under site-packages/nvidia/*/bin
    base = os.path.join(sys.prefix, "Lib", "site-packages", "nvidia")
    for d in glob.glob(os.path.join(base, "*", "bin")):
        os.add_dll_directory(d)
        os.environ["PATH"] = d + os.pathsep + os.environ["PATH"]


def ts(t):
    h, r = divmod(t, 3600); m, s = divmod(r, 60)
    return f"{int(h):02}:{int(m):02}:{s:06.3f}".replace(".", ",")


def whisper_lang(tag):
    # platform tags like zh-Hans, zh-Hant, pt-BR, en-orig -> whisper's base codes
    if not tag:
        return None
    base = tag.split("-")[0].lower()
    from faster_whisper.tokenizer import _LANGUAGE_CODES
    if base not in _LANGUAGE_CODES:
        sys.exit(f"unsupported language for whisper: {tag}")
    return base


def run(device, a, lang):
    from faster_whisper import WhisperModel
    t0 = time.time()
    m = WhisperModel(a.model, device=device, compute_type="float16" if device == "cuda" else "int8")
    t1 = time.time()
    segs, info = m.transcribe(a.audio, language=lang, vad_filter=True, initial_prompt=a.prompt)
    tmp = a.out + ".partial"
    n = 0
    with open(tmp, "w", encoding="utf-8") as f:
        for i, s in enumerate(segs, 1):  # lazy: decoding happens here
            f.write(f"{i}\n{ts(s.start)} --> {ts(s.end)}\n{s.text.strip()}\n\n"); n = i
    os.replace(tmp, a.out)
    return (f"model={a.model} device={device} lang={info.language} audio_sec={info.duration:.0f} "
            f"load_sec={t1-t0:.1f} transcribe_sec={time.time()-t1:.1f} segments={n}")


p = argparse.ArgumentParser()
p.add_argument("audio"); p.add_argument("out")
p.add_argument("--model", default="large-v3-turbo")
p.add_argument("--device", default="auto", choices=["auto", "cuda", "cpu"])
p.add_argument("--lang", default=None)
p.add_argument("--prompt", default=None, help="glossary / context passed as initial_prompt")
a = p.parse_args()
add_cuda_dlls()
lang = whisper_lang(a.lang)

device = a.device
if device == "auto":
    import ctranslate2
    device = "cuda" if ctranslate2.get_cuda_device_count() > 0 else "cpu"
try:
    print(run(device, a, lang))
except Exception as e:  # CUDA init, driver or out-of-memory errors: retry once on CPU
    if device != "cuda" or a.device == "cuda":
        raise
    print(f"cuda failed ({type(e).__name__}: {e}); retrying on cpu", file=sys.stderr)
    print(run("cpu", a, lang))
