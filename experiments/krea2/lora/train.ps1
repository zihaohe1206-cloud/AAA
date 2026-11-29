# Krea 2 LoRA with musubi-tuner (docs/krea2.md at the pinned commit). Run from experiments/krea2/lora.
#   pwsh -File train.ps1 -Stage cache            # VAE latents + Qwen3-VL text outputs (GPU, a few minutes)
#   pwsh -File train.ps1 -Stage train -Name kiri-k2-v1 [-Epochs 64] [-SaveEvery 8] [-Swap 10] [-Lr 1e-4]
# Free ComfyUI VRAM first (POST http://127.0.0.1:8189/free). Settings and their sources: RESULT.md / research/.
param([ValidateSet('cache', 'train')] [string] $Stage, [string] $Name = 'kiri-k2-v1', [int] $Epochs = 64,
      [int] $SaveEvery = 8, [int] $Swap = 10, [string] $Lr = '1e-4', [int] $Dim = 32)
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
$m = Join-Path $here '..\..\..\tools\image\base\models'
$py = Join-Path $here 'musubi-tuner\.venv\Scripts\python.exe'
$env:TEMP = Join-Path $here '.tmp'; $env:TMP = $env:TEMP
$env:PYTHONUTF8 = '1'
New-Item -ItemType Directory -Force $env:TEMP | Out-Null
Push-Location $here
try {
    if ($Stage -eq 'cache') {
        & $py musubi-tuner\krea2_cache_latents.py --dataset_config dataset.toml --vae "$m\vae\qwen_image_vae.safetensors"
        if ($LASTEXITCODE) { throw "latent cache failed $LASTEXITCODE" }
        & $py musubi-tuner\krea2_cache_text_encoder_outputs.py --dataset_config dataset.toml `
            --text_encoder "$m\text_encoders\qwen3vl_4b_bf16.safetensors" --batch_size 1
        if ($LASTEXITCODE) { throw "text cache failed $LASTEXITCODE" }
    } else {
        $acc = Join-Path $here 'musubi-tuner\.venv\Scripts\accelerate.exe'
        & $acc launch --num_cpu_threads_per_process 1 --mixed_precision bf16 musubi-tuner\krea2_train_network.py `
            --dit "$m\diffusion_models\krea2_raw_bf16.safetensors" --vae "$m\vae\qwen_image_vae.safetensors" `
            --dataset_config dataset.toml --sdpa --mixed_precision bf16 `
            --fp8_base --fp8_scaled --blocks_to_swap $Swap --gradient_checkpointing `
            --timestep_sampling shift --weighting_scheme none --discrete_flow_shift 2.5 `
            --optimizer_type adamw8bit --learning_rate $Lr `
            --network_module networks.lora_krea2 --network_dim $Dim --network_alpha $Dim `
            --max_data_loader_n_workers 2 --persistent_data_loader_workers `
            --max_train_epochs $Epochs --save_every_n_epochs $SaveEvery --seed 42 `
            --output_dir "output\$Name" --output_name $Name
        if ($LASTEXITCODE) { throw "train failed $LASTEXITCODE" }
    }
} finally { Pop-Location }
