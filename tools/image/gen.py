"""Headless ComfyUI driver for skill local-image-gen (start the server with serve.ps1 first).

Builds API-format graphs (settings copied from ComfyUI's bundled templates, comfyui_workflow_templates_json
0.1.131: image_z_image_turbo, image_flux2_klein_text_to_image, utility_z_image_turbo_2k_upscaler) and runs a job
list against a running server. Stdlib only, so the portable python_embeded can run it with -I.

  python -I gen.py jobs.json [--server http://127.0.0.1:8189] [--out out/] [--fetch]
--fetch: download every output image over HTTP into <out>/comfy/ (for a remote server, e.g. the Windows GPU
box reached from the Mac over Tailscale; see tools/gpu.ps1). A job "image" that names an existing local file
is uploaded to the server's input folder first and replaced by the uploaded name.
jobs.json: [{"name": "...", "kind": "zimage|klein|refine|upscale|textgen|t2i", ...params}]
Appends one row per job to <out>/results.jsonl (name, kind, params, seconds, files, text).
"""
import argparse, json, os, sys, time, urllib.request, urllib.parse, uuid

ZI = dict(unet="z_image_turbo_bf16.safetensors", te="qwen_3_4b.safetensors", vae="ae.safetensors")
KL = dict(unet="flux-2-klein-4b.safetensors", te="qwen_3_4b.safetensors", vae="flux2-vae.safetensors")


class G:
    """Tiny graph builder: add(type, **inputs) -> node id; refs are [id, slot]."""
    def __init__(self):
        self.nodes = {}
    def add(self, cls, **inputs):
        nid = str(len(self.nodes) + 1)
        self.nodes[nid] = {"class_type": cls, "inputs": inputs}
        return nid


def zimage(j, g=None):
    g = G()
    unet = g.add("UNETLoader", unet_name=j.get("unet", ZI["unet"]), weight_dtype="default")
    clip = g.add("CLIPLoader", clip_name=ZI["te"], type="lumina2", device="default")
    vae = g.add("VAELoader", vae_name=ZI["vae"])
    model = g.add("ModelSamplingAuraFlow", model=[unet, 0], shift=j.get("shift", 3))
    pos = g.add("CLIPTextEncode", clip=[clip, 0], text=j["prompt"])
    neg = g.add("ConditioningZeroOut", conditioning=[pos, 0])
    lat = g.add("EmptySD3LatentImage", width=j.get("w", 1024), height=j.get("h", 1024), batch_size=1)
    ks = g.add("KSampler", model=[model, 0], positive=[pos, 0], negative=[neg, 0], latent_image=[lat, 0],
               seed=j.get("seed", 0), steps=j.get("steps", 8), cfg=j.get("cfg", 1),
               sampler_name=j.get("sampler", "res_multistep"), scheduler=j.get("scheduler", "simple"), denoise=1)
    dec = g.add("VAEDecode", samples=[ks, 0], vae=[vae, 0])
    g.add("SaveImage", images=[dec, 0], filename_prefix=j["name"])
    return g


def klein(j):
    g = G()
    unet = g.add("UNETLoader", unet_name=j.get("unet", KL["unet"]), weight_dtype="default")
    clip = g.add("CLIPLoader", clip_name=KL["te"], type="flux2", device="default")
    vae = g.add("VAELoader", vae_name=KL["vae"])
    w, h = j.get("w", 1024), j.get("h", 1024)
    pos = g.add("CLIPTextEncode", clip=[clip, 0], text=j["prompt"])
    neg = g.add("ConditioningZeroOut", conditioning=[pos, 0])
    guider = g.add("CFGGuider", model=[unet, 0], positive=[pos, 0], negative=[neg, 0], cfg=j.get("cfg", 1))
    sampler = g.add("KSamplerSelect", sampler_name=j.get("sampler", "euler"))
    sched = g.add("Flux2Scheduler", steps=j.get("steps", 4), width=w, height=h)
    noise = g.add("RandomNoise", noise_seed=j.get("seed", 0))
    lat = g.add("EmptyFlux2LatentImage", width=w, height=h, batch_size=1)
    out = g.add("SamplerCustomAdvanced", noise=[noise, 0], guider=[guider, 0], sampler=[sampler, 0],
                sigmas=[sched, 0], latent_image=[lat, 0])
    dec = g.add("VAEDecode", samples=[out, 0], vae=[vae, 0])
    g.add("SaveImage", images=[dec, 0], filename_prefix=j["name"])
    return g


def refine(j):
    """Official Z-Image 2K upscaler: 1MP -> RealESRGAN x4 -> x0.5 -> img2img at low denoise."""
    g = G()
    img = g.add("LoadImage", image=j["image"])
    unet = g.add("UNETLoader", unet_name=j.get("unet", ZI["unet"]), weight_dtype="default")
    clip = g.add("CLIPLoader", clip_name=ZI["te"], type="lumina2", device="default")
    vae = g.add("VAELoader", vae_name=ZI["vae"])
    up = g.add("UpscaleModelLoader", model_name=j.get("upscaler", "RealESRGAN_x4plus.safetensors"))
    s1 = g.add("ImageScaleToTotalPixels", image=[img, 0], upscale_method="lanczos", megapixels=1, resolution_steps=1)
    s2 = g.add("ImageUpscaleWithModel", upscale_model=[up, 0], image=[s1, 0])
    s3 = g.add("ImageScaleBy", image=[s2, 0], upscale_method="lanczos", scale_by=j.get("scale_by", 0.5))
    enc = g.add("VAEEncode", pixels=[s3, 0], vae=[vae, 0])
    model = g.add("ModelSamplingAuraFlow", model=[unet, 0], shift=3)
    pos = g.add("CLIPTextEncode", clip=[clip, 0], text=j.get("prompt", ""))
    neg = g.add("CLIPTextEncode", clip=[clip, 0], text="")
    ks = g.add("KSampler", model=[model, 0], positive=[pos, 0], negative=[neg, 0], latent_image=[enc, 0],
               seed=j.get("seed", 0), steps=j.get("steps", 5), cfg=1, sampler_name=j.get("sampler", "dpmpp_2m_sde"),
               scheduler=j.get("scheduler", "beta"), denoise=j.get("denoise", 0.33))
    dec = g.add("VAEDecode", samples=[ks, 0], vae=[vae, 0])
    g.add("SaveImage", images=[dec, 0], filename_prefix=j["name"])
    return g


def t2i(j):
    """Generic text-to-image for any model ComfyUI loads.
    Loader: "ckpt" (all-in-one checkpoint) or "unet" + "clip" (name or [names]) + "clip_type" + "vae".
    Options: "shift" (ModelSamplingAuraFlow), "loras" [[name, strength]], "negative", "latent" ("sd" | "sd3"),
    "hires" {"scale": 1.5, "denoise": 0.45, "steps": 15, "sampler": ..., "scheduler": ...} (pixel-space upscale
    then a second KSampler pass; sampler/scheduler default to the first pass)."""
    g = G()
    if j.get("ckpt"):
        ck = g.add("CheckpointLoaderSimple", ckpt_name=j["ckpt"])
        model, clip, vae = [ck, 0], [ck, 1], [ck, 2]
    else:
        u = g.add("UNETLoader", unet_name=j["unet"], weight_dtype=j.get("weight_dtype", "default"))
        names = j["clip"] if isinstance(j["clip"], list) else [j["clip"]]
        if len(names) == 1:
            c = g.add("CLIPLoader", clip_name=names[0], type=j["clip_type"], device="default")
        else:
            c = g.add("DualCLIPLoader", clip_name1=names[0], clip_name2=names[1], type=j["clip_type"], device="default")
        v = g.add("VAELoader", vae_name=j["vae"])
        model, clip, vae = [u, 0], [c, 0], [v, 0]
    for name, strength in j.get("loras", []):
        model = [g.add("LoraLoaderModelOnly", model=model, lora_name=name, strength_model=strength), 0]
    if j.get("shift"):
        model = [g.add("ModelSamplingAuraFlow", model=model, shift=j["shift"]), 0]
    pos = g.add("CLIPTextEncode", clip=clip, text=j["prompt"])
    if j.get("negative") is None and j.get("cfg", 1) == 1:
        neg = g.add("ConditioningZeroOut", conditioning=[pos, 0])
    else:
        neg = g.add("CLIPTextEncode", clip=clip, text=j.get("negative", ""))
    w, h = j.get("w", 1024), j.get("h", 1024)
    lat = g.add("EmptySD3LatentImage" if j.get("latent") == "sd3" else "EmptyLatentImage", width=w, height=h,
                batch_size=1)
    common = dict(model=model, positive=[pos, 0], negative=[neg, 0], seed=j.get("seed", 0), cfg=j.get("cfg", 4),
                  sampler_name=j.get("sampler", "euler"), scheduler=j.get("scheduler", "simple"))
    ks = g.add("KSampler", latent_image=[lat, 0], steps=j.get("steps", 30), denoise=1, **common)
    dec = g.add("VAEDecode", samples=[ks, 0], vae=vae)
    hr = j.get("hires")
    if hr:
        up = g.add("ImageScaleBy", image=[dec, 0], upscale_method="lanczos", scale_by=hr.get("scale", 1.5))
        enc = g.add("VAEEncode", pixels=[up, 0], vae=vae)
        c2 = dict(common, sampler_name=hr.get("sampler", common["sampler_name"]),
                  scheduler=hr.get("scheduler", common["scheduler"]))
        ks2 = g.add("KSampler", latent_image=[enc, 0], steps=hr.get("steps", 15), denoise=hr.get("denoise", 0.45),
                    **c2)
        dec = g.add("VAEDecode", samples=[ks2, 0], vae=vae)
    g.add("SaveImage", images=[dec, 0], filename_prefix=j["name"])
    return g


def seedvr2(j):
    """SeedVR2 one-step diffusion restoration/upscale (ComfyUI core, template utility_seedvr2_3b_int8_upscale_image)."""
    g = G()
    img = g.add("LoadImage", image=j["image"])
    rs = g.add("ResizeImageMaskNode", input=[img, 0], scale_method="lanczos",
               **{"resize_type": "scale by multiplier", "resize_type.multiplier": j.get("scale", 2.0)})
    pre = g.add("SeedVR2Preprocess", resized_images=[rs, 0])
    vae = g.add("VAELoader", vae_name=j.get("vae", "seedvr2_ema_vae_fp16.safetensors"))
    unet = g.add("UNETLoader", unet_name=j.get("unet", "seedvr2_3b_int8_convrot.safetensors"), weight_dtype="default")
    tiles = dict(tile_size=512, overlap=128, temporal_size=4096, temporal_overlap=8)
    enc = g.add("VAEEncodeTiled", pixels=[pre, 0], vae=[vae, 0], **tiles)
    cond = g.add("SeedVR2Conditioning", model=[unet, 0], vae_conditioning=[enc, 0])
    ks = g.add("KSampler", model=[unet, 0], positive=[cond, 0], negative=[cond, 1], latent_image=[enc, 0],
               seed=j.get("seed", 0), steps=1, cfg=1, sampler_name="euler", scheduler="simple", denoise=1)
    dec = g.add("VAEDecodeTiled", samples=[ks, 0], vae=[vae, 0], **tiles)
    post = g.add("SeedVR2PostProcessing", images=[dec, 0], original_resized_images=[rs, 0],
                 color_correction_method=j.get("color", "none"))
    g.add("SaveImage", images=[post, 0], filename_prefix=j["name"])
    return g


def upscale(j):
    """Control for refine: the same ESRGAN x4 -> x0.5 path without the diffusion pass."""
    g = G()
    img = g.add("LoadImage", image=j["image"])
    up = g.add("UpscaleModelLoader", model_name=j.get("upscaler", "RealESRGAN_x4plus.safetensors"))
    s1 = g.add("ImageScaleToTotalPixels", image=[img, 0], upscale_method="lanczos", megapixels=1, resolution_steps=1)
    s2 = g.add("ImageUpscaleWithModel", upscale_model=[up, 0], image=[s1, 0])
    s3 = g.add("ImageScaleBy", image=[s2, 0], upscale_method="lanczos", scale_by=j.get("scale_by", 0.5))
    g.add("SaveImage", images=[s3, 0], filename_prefix=j["name"])
    return g


def textgen(j):
    """Use the Z-Image text encoder (Qwen3-4B) as a local LLM, e.g. a prompt upsampler."""
    g = G()
    clip = g.add("CLIPLoader", clip_name=j.get("te", ZI["te"]), type=j.get("te_type", "lumina2"), device="default")
    sysp = g.add("PrimitiveStringMultiline", value=j.get("system", ""))
    # DynamicCombo inputs are flattened as "<combo>.<child>" in API format
    samp = {"sampling_mode": "on", "temperature": j.get("temperature", 0.7), "top_k": 64, "top_p": 0.95,
            "min_p": 0.05, "repetition_penalty": 1.05, "presence_penalty": 0.0, "seed": j.get("seed", 0)}
    flat = {("sampling_mode" if k == "sampling_mode" else "sampling_mode." + k): v for k, v in samp.items()}
    tg = g.add("TextGenerate", clip=[clip, 0], prompt=j["prompt"], max_length=j.get("max_length", 512),
               thinking=False, use_default_template=True, system_prompt=[sysp, 0], **flat)
    g.add("PreviewAny", source=[tg, 0])
    return g


BUILD = dict(zimage=zimage, klein=klein, refine=refine, upscale=upscale, textgen=textgen, t2i=t2i, seedvr2=seedvr2)


def call(server, path, data=None):
    req = urllib.request.Request(server + path, data=json.dumps(data).encode() if data is not None else None,
                                 headers={"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.loads(r.read())


def upload(server, path):
    """POST a local image to /upload/image (multipart, stdlib only); returns the server-side name."""
    b = uuid.uuid4().hex
    name = os.path.basename(path)
    with open(path, "rb") as fh:
        data = fh.read()
    body = (f"--{b}\r\nContent-Disposition: form-data; name=\"image\"; filename=\"{name}\"\r\n"
            f"Content-Type: application/octet-stream\r\n\r\n").encode() + data + \
           f"\r\n--{b}\r\nContent-Disposition: form-data; name=\"overwrite\"\r\n\r\ntrue\r\n--{b}--\r\n".encode()
    req = urllib.request.Request(server + "/upload/image", data=body,
                                 headers={"Content-Type": f"multipart/form-data; boundary={b}"})
    with urllib.request.urlopen(req, timeout=120) as r:
        res = json.loads(r.read())
    return os.path.join(res.get("subfolder", ""), res["name"]) if res.get("subfolder") else res["name"]


def fetch(server, im, dest):
    """Download one output image via /view into dest/<subfolder>/<filename>; returns the local path."""
    q = urllib.parse.urlencode({"filename": im["filename"], "subfolder": im.get("subfolder", ""),
                                "type": im.get("type", "output")})
    local = os.path.join(dest, im.get("subfolder", ""), im["filename"])
    os.makedirs(os.path.dirname(local), exist_ok=True)
    with urllib.request.urlopen(f"{server}/view?{q}", timeout=120) as r, open(local, "wb") as fh:
        fh.write(r.read())
    return local


def run(server, job, dest=None):
    if isinstance(job.get("image"), str) and os.path.isfile(job["image"]):
        job = dict(job, image=upload(server, job["image"]))
    g = BUILD[job["kind"]](job)
    cid = uuid.uuid4().hex
    t0 = time.time()
    try:
        pid = call(server, "/prompt", {"prompt": g.nodes, "client_id": cid})["prompt_id"]
    except urllib.error.HTTPError as e:
        raise SystemExit(f"{job['name']}: {e.code} {e.read().decode()[:2000]}")
    while True:
        h = call(server, f"/history/{pid}")
        if pid in h:
            break
        time.sleep(0.25)
    dt = time.time() - t0
    rec = h[pid]
    st = rec.get("status", {})
    if st.get("status_str") != "success":
        msgs = [m for m in st.get("messages", []) if m[0] == "execution_error"]
        raise SystemExit(f"{job['name']}: failed {json.dumps(msgs)[:2000]}")
    files, text = [], None
    for out in rec["outputs"].values():
        for im in out.get("images", []):
            files.append(fetch(server, im, dest) if dest else os.path.join(im.get("subfolder", ""), im["filename"]))
        if "text" in out:
            text = out["text"][0] if isinstance(out["text"], list) else out["text"]
    return dt, files, text


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("jobs")
    ap.add_argument("--server", default="http://127.0.0.1:8189")
    ap.add_argument("--out", default=os.path.join(os.path.dirname(os.path.abspath(__file__)), "out"))
    ap.add_argument("--fetch", action="store_true", help="download output images into <out>/comfy/")
    a = ap.parse_args()
    jobs = json.load(open(a.jobs, encoding="utf-8"))
    os.makedirs(a.out, exist_ok=True)
    with open(os.path.join(a.out, "results.jsonl"), "a", encoding="utf-8") as f:
        for job in jobs:
            dt, files, text = run(a.server, job, os.path.join(a.out, "comfy") if a.fetch else None)
            row = dict(name=job["name"], kind=job["kind"], params=job, seconds=round(dt, 2), files=files, text=text,
                       at=time.strftime("%Y-%m-%dT%H:%M:%S"))
            f.write(json.dumps(row, ensure_ascii=False) + "\n"); f.flush()
            print(f"{job['name']:<28} {dt:7.2f}s {files or (text or '')[:120]!r}", flush=True)


if __name__ == "__main__":
    main()
