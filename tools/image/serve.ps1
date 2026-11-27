# Start the user's portable ComfyUI headless on 127.0.0.1:8189 (skill local-image-gen).
# Models, inputs, user data live in tools/image/base; images go to tools/image/out/comfy. The ComfyUI install
# itself is not modified. Override the install with $env:AAA_COMFY, the output folder with $env:AAA_IMAGE_OUT.
param([int] $Port = 8189)
$comfy = if ($env:AAA_COMFY) { $env:AAA_COMFY } else { Join-Path $env:USERPROFILE 'AI\ComfyUI\ComfyUI_windows_portable' }
$out = if ($env:AAA_IMAGE_OUT) { $env:AAA_IMAGE_OUT } else { Join-Path $PSScriptRoot 'out\comfy' }
$base = Join-Path $PSScriptRoot 'base'
New-Item -ItemType Directory -Force (Join-Path $base 'input'), (Join-Path $base 'custom_nodes') | Out-Null
& (Join-Path $comfy 'python_embeded\python.exe') -s (Join-Path $comfy 'ComfyUI\main.py') `
    --base-directory $base --output-directory $out `
    --listen 127.0.0.1 --port $Port --disable-auto-launch
