#!/usr/bin/env bash
# Anime candidates for experiments/anime, into tools/image/base/models (resumable, ~45 GB). No login needed.
set -e
cd "$(dirname "$0")/../../tools/image/base/models"
mkdir -p diffusion_models text_encoders vae checkpoints loras
get() { echo "== $3"; curl -sSL --fail -C - --retry 4 -o "$3" "https://huggingface.co/$1/resolve/main/$2"; }
A=circlestone-labs/Anima
get $A split_files/text_encoders/qwen_3_06b_base.safetensors text_encoders/qwen_3_06b_base.safetensors
get $A split_files/vae/qwen_image_vae.safetensors vae/qwen_image_vae.safetensors
get $A split_files/diffusion_models/anima-turbo-v1.1.safetensors diffusion_models/anima-turbo-v1.1.safetensors
get $A split_files/diffusion_models/anima-aesthetic-v1.0.safetensors diffusion_models/anima-aesthetic-v1.0.safetensors
get $A split_files/diffusion_models/anima-base-v1.0.safetensors diffusion_models/anima-base-v1.0.safetensors
get circlestone-labs/Anima-Official-LoRAs anima-highres-aesthetic-boost.safetensors loras/anima-highres-aesthetic-boost.safetensors
get Laxhar/noobai-XL-1.1 NoobAI-XL-v1.1.safetensors checkpoints/NoobAI-XL-v1.1.safetensors
get duongve/NetaYume-Lumina-Image-2.0 NetaYume_v4_all_in_one.safetensors checkpoints/NetaYume_v4_all_in_one.safetensors
N=Comfy-Org/NewBie-image-Exp0.1_repackaged
get $N split_files/text_encoders/jina_clip_v2_bf16.safetensors text_encoders/jina_clip_v2_bf16.safetensors
get $N split_files/text_encoders/gemma_3_4b_it_bf16.safetensors text_encoders/gemma_3_4b_it_bf16.safetensors
get $N split_files/diffusion_models/NewBie-Image-Exp0.1-bf16.safetensors diffusion_models/NewBie-Image-Exp0.1-bf16.safetensors
echo done
