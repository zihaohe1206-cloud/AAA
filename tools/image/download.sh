#!/usr/bin/env bash
# Download the models for skill local-image-gen into tools/image/base/models (resumable, ~31 GB with optional ones).
# Sources: Comfy-Org repackages on Hugging Face, no login needed. Remove a model: delete its file.
set -e
mkdir -p "$(dirname "$0")/base/models" && cd "$(dirname "$0")/base/models"
mkdir -p diffusion_models text_encoders vae upscale_models
get() { echo "== $2"; curl -sSL --fail -C - --retry 4 -o "$2" "https://huggingface.co/$1/resolve/main/split_files/$2"; }
Z=Comfy-Org/z_image_turbo
get $Z vae/ae.safetensors                                    # 0.3 GB
get $Z text_encoders/qwen_3_4b.safetensors                   # 7.5 GB, also the offline upsampler
get $Z diffusion_models/z_image_turbo_nvfp4.safetensors      # 4.2 GB, default (Blackwell FP4)
curl -sSL --fail -C - --retry 4 -o upscale_models/RealESRGAN_x4plus.safetensors \
  https://huggingface.co/Comfy-Org/Real-ESRGAN_repackaged/resolve/main/RealESRGAN_x4plus.safetensors   # 64 MB
[ "$1" = "--all" ] || { echo "done (pass --all for bf16 and FLUX.2 klein 4B)"; exit 0; }
get $Z diffusion_models/z_image_turbo_bf16.safetensors       # 11.5 GB
K=Comfy-Org/flux2-klein-4B
get $K vae/flux2-vae.safetensors
get $K diffusion_models/flux-2-klein-4b.safetensors          # 7.2 GB
echo done
