# Krea 2 LoRA 本机环境

Musubi Tuner 固定在上游 `main` 的提交 `f8a1b03794a49239a3539015075f5123d6c07d66`，本地使用 detached HEAD。版本为 0.3.6。 [固定提交](https://github.com/kohya-ss/musubi-tuner/commit/f8a1b03794a49239a3539015075f5123d6c07d66)

README 的最低要求为 Python 3.10 和 PyTorch 2.6.0。该提交的 `cu128` extra 要求 torch ≥ 2.7.1、torchvision ≥ 0.22.1，所以沿用 Anima 环境的 Python 3.12.16、torch 2.9.1+cu128 和 torchvision 0.24.1+cu128。Krea 2 默认使用 PyTorch SDPA。 [安装说明](https://github.com/kohya-ss/musubi-tuner/blob/f8a1b03794a49239a3539015075f5123d6c07d66/README.md#installation) · [依赖清单](https://github.com/kohya-ss/musubi-tuner/blob/f8a1b03794a49239a3539015075f5123d6c07d66/pyproject.toml) · [Krea 2 指南](https://github.com/kohya-ss/musubi-tuner/blob/f8a1b03794a49239a3539015075f5123d6c07d66/docs/krea2.md)

2026-11-29 本机安装在 `musubi-tuner/.venv`，使用 uv 0.13.10。主要依赖实装版本如下。

| 组件 | 版本 |
| --- | --- |
| Python | 3.12.16 |
| torch / torchvision | 2.9.1+cu128 / 0.24.1+cu128 |
| Accelerate / Transformers / Diffusers | 1.15.0 / 5.17.0 / 0.40.0 |
| Hugging Face Hub / SafeTensors | 1.32.0 / 0.8.0 |
| bitsandbytes / PyAV / OpenCV | 0.50.2 / 17.1.0 / 4.10.0.84 |
| NumPy / Pillow | 2.5.4 / 13.0.0 |

## 安装与恢复

从 `experiments/krea2/lora` 运行。已有本目录的上游克隆可复用，执行前请确认该克隆的工作区干净。PowerShell 中设置的 Python、uv 缓存和临时目录均位于当前目录。PyTorch 和 torchvision 使用 [PyTorch 官方 CUDA 12.8 索引](https://download.pytorch.org/whl/cu128)。

```powershell
$commit = 'f8a1b03794a49239a3539015075f5123d6c07d66'
if (-not (Test-Path 'musubi-tuner')) {
    git -c http.sslBackend=openssl -c core.hooksPath=NUL clone --branch main --single-branch --depth 1 https://github.com/kohya-ss/musubi-tuner.git musubi-tuner
    if ($LASTEXITCODE -ne 0) { throw 'git clone failed' }
}
git -C musubi-tuner -c http.sslBackend=openssl -c core.hooksPath=NUL fetch --depth 1 https://github.com/kohya-ss/musubi-tuner.git $commit
if ($LASTEXITCODE -ne 0) { throw 'git fetch failed' }
git -C musubi-tuner -c http.sslBackend=openssl -c core.hooksPath=NUL checkout --detach $commit
if ($LASTEXITCODE -ne 0) { throw 'git checkout failed' }

$env:UV_CACHE_DIR = Join-Path $PWD '.uv-cache'
$env:UV_PYTHON_INSTALL_DIR = Join-Path $PWD '.python'
$env:UV_PYTHON_BIN_DIR = Join-Path $PWD '.python-bin'
$env:TEMP = Join-Path $PWD '.tmp'
$env:TMP = $env:TEMP
New-Item -ItemType Directory -Force $env:TEMP | Out-Null

$python = Join-Path $PWD 'musubi-tuner/.venv/Scripts/python.exe'
uv python install 3.12.16 --no-bin --no-registry
if ($LASTEXITCODE -ne 0) { throw 'uv python install failed' }
if (-not (Test-Path $python)) {
    uv venv --managed-python --no-python-downloads --python 3.12.16 musubi-tuner/.venv
    if ($LASTEXITCODE -ne 0) { throw 'uv venv failed' }
}
uv pip install --python $python --index https://download.pytorch.org/whl/cu128 'torch==2.9.1+cu128' 'torchvision==0.24.1+cu128'
if ($LASTEXITCODE -ne 0) { throw 'PyTorch installation failed' }
Push-Location musubi-tuner
try {
    uv pip install --python $python -e .
    if ($LASTEXITCODE -ne 0) { throw 'Musubi Tuner installation failed' }
    uv pip check --python $python
    if ($LASTEXITCODE -ne 0) { throw 'uv pip check failed' }
} finally {
    Pop-Location
}
```

## 本机验证

从 `experiments/krea2/lora` 运行。帮助命令以 Hugging Face 离线模式运行。

```powershell
$env:UV_CACHE_DIR = Join-Path $PWD '.uv-cache'
$env:TEMP = Join-Path $PWD '.tmp'
$env:TMP = $env:TEMP
$env:HF_HOME = Join-Path $PWD 'cache/huggingface'
$env:HF_HUB_OFFLINE = '1'
$env:TRANSFORMERS_OFFLINE = '1'
$env:TORCH_HOME = Join-Path $PWD 'cache/torch'
$python = Join-Path $PWD 'musubi-tuner/.venv/Scripts/python.exe'
uv pip check --python $python
& $python -c "import torch;print(torch.__version__,torch.cuda.is_available(),torch.cuda.get_device_name(0))"
Push-Location musubi-tuner
try {
    & $python src/musubi_tuner/krea2_train_network.py --help
    & $python src/musubi_tuner/krea2_cache_latents.py --help
    & $python src/musubi_tuner/krea2_cache_text_encoder_outputs.py --help
} finally {
    Pop-Location
}
```

本次 GPU 验证限于查询 CUDA 可用性和设备名称。模型下载、数据缓存和训练均未执行。经 `uv pip list` 核对，环境中没有 `triton-windows`、`flash-attn` 或 `sageattention`。

实际输出摘要如下。CUDA 查询和三个帮助命令均以退出码 0 结束。

```text
Checked 61 packages in 4ms
All installed packages are compatible
2.9.1+cu128 True NVIDIA GeForce RTX 5080 Laptop GPU
usage: krea2_train_network.py [-h] [--config_file CONFIG_FILE]
usage: krea2_cache_latents.py [-h] --dataset_config DATASET_CONFIG [--vae VAE]
usage: krea2_cache_text_encoder_outputs.py [-h] --dataset_config
```

## 错误与处理

- 安装与依赖检查一次通过。用于查阅文档的 `rg` 在当前 PowerShell 的 PATH 上不可用，改用 `Select-String` 和 `Get-ChildItem`。
- 训练和 latent 缓存入口打印 `Failed to import sageattention`，属于可选后端探测。默认 SDPA 可用，两个帮助命令正常退出，保留当前依赖。
- 三个入口都会输出 einops 0.7.0 的 `SyntaxWarning: invalid escape sequence '\s'`。保留上游固定的 einops 版本，三个入口均打印帮助并正常退出。

## 可疑指令

上游 README 的 “For Developers Using AI Coding Agents” 要求另建 agent 配置、导入指令文件并给出修改回复格式的示例。以下为本地克隆中读到的原句，安装过程没有执行这些步骤。

> 1.  Create a `CLAUDE.md`, `GEMINI.md`, and/or `AGENTS.md` file in the project root.
> 2.  Add the following line to your `CLAUDE.md` to import the repository's recommended prompt (currently they are the almost same):
>
>     ```markdown
>     @./.ai/claude.prompt.md
>     ```
>
>     or for Gemini:
>
>     ```markdown
>     @./.ai/gemini.prompt.md
>     ```
>
>     You may be also import the prompt depending on the agent you are using with the custom prompt file such as `AGENTS.md`.
>
> 3.  You can now add your own personal instructions below the import line (e.g., `Always include a short summary of the change before diving into details.`).

[上游 README 第 110 行](https://github.com/kohya-ss/musubi-tuner/blob/f8a1b03794a49239a3539015075f5123d6c07d66/README.md#L110)

README 另给出直接下载并执行 uv 安装脚本的命令。本机已有 uv，跳过了这条命令。

> `powershell -c "irm https://astral.sh/uv/install.ps1 | iex"`

[上游 README 的 uv 安装段](https://github.com/kohya-ss/musubi-tuner/blob/f8a1b03794a49239a3539015075f5123d6c07d66/README.md#uv-based-installation-experimental)
