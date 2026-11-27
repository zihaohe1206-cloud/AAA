"""Model presets for the anime experiment, each in its own recommended prompt format and settings.
Sources: model cards (NoobAI-XL 1.1, Anima, NetaYume Lumina) and ComfyUI bundled templates 0.11.105
(image_anima_base_v1, image_netayume_lumina_t2i, image_newbieimage_exp0_1-t2i)."""
W, H = 832, 1216
NOOB_Q = "masterpiece, best quality, newest, absurdres, highres, safe, "
NOOB_NEG = ("worst quality, old, early, low quality, lowres, signature, username, logo, bad hands, mutated hands, "
            "mammal, anthro, furry, ambiguous form, feral, semi-anthro")
ANIMA_NEG = "worst quality, low quality, artist name, blurry, jpeg artifacts, chromatic aberration"
ANIMA = dict(kind="t2i", clip="qwen_3_06b_base.safetensors", clip_type="stable_diffusion",
             vae="qwen_image_vae.safetensors", latent="sd")
NETA_SYS = "You are an assistant designed to generate high quality anime images based on textual prompts. <Prompt Start> "
NETA_NSYS = "You are an assistant designed to generate low-quality images based on textual prompts <Prompt Start> "
NEWBIE_SYS = ("You are an assistant designed to generate high-quality anime images with the highest degree of "
              "image-text alignment based on xml format textual prompts. <Prompt Start>\n")
NEWBIE_NSYS = "You are an assistant designed to generate low-quality images based on textual prompts. <Prompt Start>"
GENERIC_NEG = "blurry, worst quality, low quality, jpeg artifacts, signature, watermark, bad anatomy, bad hands, extra limbs"


def job(model, b, seed, **over):
    """b: one brief from prompts/briefs.json."""
    t, nl = b["tags"], b["nl"]
    if model == "noob":
        j = dict(kind="t2i", ckpt="NoobAI-XL-v1.1.safetensors", prompt=NOOB_Q + t, negative=NOOB_NEG, cfg=5.5,
                 steps=28, sampler="euler_ancestral", scheduler="normal", latent="sd")
    elif model == "anima_aes":
        j = dict(ANIMA, unet="anima-aesthetic-v1.0.safetensors", prompt=f"masterpiece, best quality, safe, {t}\n{nl}",
                 negative=ANIMA_NEG, cfg=4, steps=30, sampler="er_sde", scheduler="simple")
    elif model == "anima_turbo":
        j = dict(ANIMA, unet="anima-turbo-v1.1.safetensors", prompt=f"masterpiece, best quality, safe, {t}\n{nl}",
                 cfg=1, steps=10, sampler="er_sde", scheduler="simple")
    elif model == "netayume":
        j = dict(kind="t2i", ckpt="NetaYume_v4_all_in_one.safetensors", prompt=NETA_SYS + nl,
                 negative=NETA_NSYS + GENERIC_NEG, shift=4, cfg=4.5, steps=40, sampler="res_multistep",
                 scheduler="linear_quadratic", latent="sd3")
    elif model == "newbie":
        j = dict(kind="t2i", unet="NewBie-Image-Exp0.1-bf16.safetensors",
                 clip=["gemma_3_4b_it_bf16.safetensors", "jina_clip_v2_bf16.safetensors"], clip_type="newbie",
                 vae="ae.safetensors", prompt=NEWBIE_SYS + nl, negative=NEWBIE_NSYS + " " + GENERIC_NEG, shift=6,
                 cfg=5.5, steps=20, sampler="res_multistep", scheduler="simple", latent="sd3")
    elif model == "zimage":
        j = dict(kind="zimage", unet="z_image_turbo_nvfp4.safetensors", prompt=nl)
    else:
        raise KeyError(model)
    j.update(w=W, h=H, seed=seed)
    j.update(over)
    return j
