---
name: local-image-gen
description: "Generate images locally on this machine's RTX GPU with Z-Image Turbo through the user's portable ComfyUI, headless: expand the user's short request into a detailed caption first (the single biggest quality lever measured here), render 1 MP drafts in about 4 seconds (about 22 s for the first after a cold start), then optionally refine the chosen one to twice the side length. Use when the user asks to draw, generate, render or make an image, picture, illustration, poster or photo locally, or says 生图/画一张/出图."
---

# Local image generation (Z-Image Turbo via ComfyUI)

Measured in `experiments/image-gen/RESULT.md` (2026-11-27, RTX 5080 Laptop 16 GB, ComfyUI 0.45, 96 blind pairs judged by Codex and Claude). What matters, in order:

1. **Who writes the prompt.** A detailed caption written by you (the agent) beat the user's short request 14:2 (Codex) and 15:1 (Claude). The local Qwen3-4B upsampler helped only a little (7:9 and 5:11 against the short request) and lost to your caption 3:13 and 5:11.
2. **2K refine pass.** ESRGAN x4, then x0.5, then a Z-Image pass at denoise 0.33 beat ESRGAN alone at 100% crop, 12:4 (Codex) and 10:5 (Claude). It takes about 20 s.
3. **Not worth fussing:** nvfp4 vs bf16 weights (blind ~even, nvfp4 2.2x faster), res_multistep vs dpmpp_sde sampler (even, sde 2x slower).

## Steps

1. **Server.** Check `http://127.0.0.1:8189/system_stats`. If nothing answers, start `pwsh -NoProfile -File tools/image/serve.ps1` in the background (where pwsh cannot start, e.g. the Codex sandbox, use `powershell -NoProfile -ExecutionPolicy Bypass -File`; the script runs on 5.1) and wait until that URL answers (about 20 s). If models are missing, run `bash tools/image/download.sh` (about 24 GB, resumable).
2. **Write the caption** following `tools/image/prompts/caption-rules.md`. Keep every explicit subject, count, style and quoted text from the request. Chinese or English text to render goes inside double quotes, verbatim; Z-Image renders both scripts correctly, FLUX.2 klein does not render Chinese.
3. **Draft.** Write a jobs file and run it with the ComfyUI Python:
   ```
   [{"name": "cat_a", "kind": "zimage", "unet": "z_image_turbo_nvfp4.safetensors", "prompt": "<caption>", "seed": 1, "w": 1024, "h": 1024}]
   ```
   `& "$env:USERPROFILE\AI\ComfyUI\ComfyUI_windows_portable\python_embeded\python.exe" -I tools/image/gen.py jobs.json`
   Output lands in `tools/image/out/comfy/`; timings in `tools/image/out/results.jsonl`. Other sizes: keep about 1 MP (e.g. 1344x768, 768x1344).
4. **Variety comes from the caption, not the seed.** Z-Image Turbo gives near-identical compositions across seeds for the same prompt. For alternatives, change the caption (viewpoint, lighting, layout), not just the seed.
5. **Look at the result** (Read the PNG; crop text at 100% if small) and check the request's counts, text and style before showing it. Fix by editing the caption. Describe the letter style rather than single glyphs: in the Claude smoke test "handwritten chalk capitals" gave "PiCNiC DAY" twice, and "neat block capitals like a printed shop sign" fixed it.
6. **Refine (optional; skip when the user says so).** Do it when the user wants a large, print or final version, or by default for a single final image. Copy it into `tools/image/base/input/`, then run `{"name": "x_2k", "kind": "refine", "image": "<file>.png", "prompt": "<same caption>", "seed": 1, "unet": "z_image_turbo_nvfp4.safetensors"}`. Output is twice the 1 MP side (2048x2048 from a square, 2704x1544 from 1344x768). Delete the copy in `base/input/` afterwards.
7. Hand the user the file path (SendUserFile when available).

**From the Mac (2026-12-08):** the GPU is on the Windows PC. Run `pwsh -NoProfile -File tools/gpu.ps1 status`, then `start` if ComfyUI is down, then `gen jobs.json` (same job format; a refine `image` may be a local file path, it is uploaded). Images land in `tools/image/out/comfy/` on the Mac. `gen`/`start` refuse while the Windows user is at the keyboard (USER.md); do not pass `-Force` unless the user says so.

Offline / no agent: `"kind": "textgen"` with `system` = `tools/image/prompts/upsampler_flux3_template.txt` runs the Qwen3-4B text encoder as an upsampler (~7 s). Weaker, and it can contradict itself (e.g. "black cat with brown fur").
