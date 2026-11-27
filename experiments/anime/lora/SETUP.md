# Anima LoRA 本机训练

2026-11-27（悉尼）。Windows 11，RTX 5080 Laptop 16 GB，NVIDIA 驱动 621.24。训练入口是 [train.ps1](train.ps1)，训练参数在 [anima-lora.toml](anima-lora.toml)。

## 上游与训练参数

- Hugging Face 讨论 #35 记录了早期 `sd3` 分支和 PR #2260 的实现。上游随后通过 #2268 把 `sd3` 合入 `main`。本机用官方 `kohya-ss/sd-scripts` 的 `main` 提交 `88ff6b5391e89822d0463df8769591273d0d28b1`，以 detached HEAD 固定。LoRA 入口是 `anima_train_network.py` 和 `networks.lora_anima`，三个模型路径参数是 `--pretrained_model_name_or_path`、`--qwen3` 和 `--vae`。早期讨论的路径参数名已变更。 [讨论 #35](https://huggingface.co/circlestone-labs/Anima/discussions/35) · [合并 #2268](https://github.com/kohya-ss/sd-scripts/pull/2268) · [固定提交的训练指南](https://github.com/kohya-ss/sd-scripts/blob/88ff6b5391e89822d0463df8769591273d0d28b1/docs/anima_train_network.md)
- Anima 作者建议用 `anima-base-v1.0`，rank 32、学习率从 `2e-5` 起，冻结 LLM adapter。其 diffusion-pipe 模型示例是 BF16、`llm_adapter_lr = 0`。通用示例的 LoRA rank 32、AdamW Optimi `2e-5`、单卡 microbatch 1、缓存 batch 1、activation checkpointing；代码将 alpha 设为 rank。示例的 1000 epoch 和注释中的 5000 step 是通用模板里的停止设置。数据集样例用 512 面积档、长宽比分桶及同名 `.txt`。 [模型卡](https://huggingface.co/circlestone-labs/Anima#finetuning-tips) · [Anima 模型段](https://github.com/tdrussell/diffusion-pipe/blob/main/docs/supported_models.md#anima) · [训练示例](https://github.com/tdrussell/diffusion-pipe/blob/main/examples/main_example.toml) · [alpha 实现](https://github.com/tdrussell/diffusion-pipe/blob/main/train.py) · [数据集示例](https://github.com/tdrussell/diffusion-pipe/blob/main/examples/dataset.toml)
- sd-scripts 的示例用 rank 8、默认 alpha 1、`1e-4`、10 epoch、AdamW8bit 和 BF16。本机草稿用 rank/alpha 32/32、`2e-5`、常规 AdamW、恒定学习率、sigmoid 时间步采样、1024 基准分辨率和长宽比分桶、batch 1、梯度累积 1。默认 1000 个优化步是便于起跑的本地设定，真实数据的停训步数需看生成样图。只启用 DiT LoRA，Qwen3 和 LLM adapter 冻结。 [sd-scripts 参数与模块](https://github.com/kohya-ss/sd-scripts/blob/88ff6b5391e89822d0463df8769591273d0d28b1/docs/anima_train_network.md)
- 本机使用 PyTorch SDPA、BF16、全块梯度检查点、内存 latent 和文本编码缓存。VAE 和文本缓存 batch 都是 1，VAE 用空间分块 64 并关闭 VAE 内部缓存。训练只跑一个进程，DataLoader worker 为 0。文本缓存要求固定 caption，本配置关闭标签顺序随机化、标签级 dropout 和 token warmup。两种缓存当前在内存，每次开跑重建。放大数据集后可考虑对应的 `*_to_disk` 选项，重新编辑 caption 时要重建磁盘缓存。 [缓存及显存选项](https://github.com/kohya-ss/sd-scripts/blob/88ff6b5391e89822d0463df8769591273d0d28b1/docs/anima_train_network.md#7-advanced-settings--高度な設定)

## 安装与恢复

下面的恢复命令从 `experiments/anime/lora` 运行。Python、缓存和临时文件都指向本目录。克隆下来的仓库与虚拟环境在 `.gitignore` 中登记。

```powershell
$commit = '88ff6b5391e89822d0463df8769591273d0d28b1'
git -c http.sslBackend=openssl -c core.hooksPath=NUL clone --branch main --single-branch --depth 1 https://github.com/kohya-ss/sd-scripts.git sd-scripts
git -C sd-scripts -c http.sslBackend=openssl fetch --depth 1 origin $commit
git -C sd-scripts -c core.hooksPath=NUL checkout --detach $commit

$env:UV_CACHE_DIR = Join-Path $PWD '.uv-cache'
$env:UV_PYTHON_INSTALL_DIR = Join-Path $PWD '.python'
$env:UV_PYTHON_BIN_DIR = Join-Path $PWD '.python-bin'
$env:TEMP = Join-Path $PWD '.tmp'
$env:TMP = $env:TEMP
New-Item -ItemType Directory -Force $env:TEMP | Out-Null
uv python install 3.12.16 --no-bin --no-registry
uv venv --managed-python --no-python-downloads --python 3.12.16 sd-scripts/.venv
uv pip install --python sd-scripts/.venv/Scripts/python.exe --index https://download.pytorch.org/whl/cu128 'torch==2.9.1+cu128' 'torchvision==0.24.1+cu128'
Push-Location sd-scripts
uv pip install --python .venv/Scripts/python.exe -r requirements.txt
uv pip check --python .venv/Scripts/python.exe
Pop-Location
```

Git 的 Schannel 报 `SEC_E_NO_CREDENTIALS`，对单次命令使用 OpenSSL 后成功。首次 uv 安装 Python 时，Windows 拒绝创建注册表项，Python 仍安装成功。上面的恢复命令加了 uv 的 `--no-registry`。依赖安装须从 `sd-scripts` 运行，因为清单的 `-e .` 按当前目录解析。已安装 Python 3.12.16、torch 2.9.1+cu128、torchvision 0.24.1+cu128、Accelerate 1.15.0、Transformers 5.17.0、Diffusers 0.40.0、SafeTensors 0.8.0。 [固定提交的依赖清单](https://github.com/kohya-ss/sd-scripts/blob/88ff6b5391e89822d0463df8769591273d0d28b1/requirements.txt) · [PyTorch 官方 CUDA 12.8 轮子](https://download.pytorch.org/whl/cu128/torch/)

## 开跑

把 PNG 和 UTF-8 同名 caption 放在 `dataset/<名称>/`，例如 `dataset/my-style/001.png` 和 `001.txt`。caption 用一行逗号分隔的标签、自然语言，或二者结合。标签可写小写、词间空格，例如 `safe, my style, ink drawing, blue sky`。 [Anima 模型卡的 caption 格式](https://huggingface.co/circlestone-labs/Anima#prompting)

```powershell
.\train.ps1 -DatasetDir my-style -OutputName my-style-v1 -Steps 1000
```

还可以给 `-DatasetDir` 传实际目录路径。脚本按目录生成数据集 TOML，最终文件为 `output/my-style-v1/my-style-v1.safetensors`。

训练读取 `tools/image/base/models/` 中的 `diffusion_models/anima-base-v1.0.safetensors`、`text_encoders/qwen_3_06b_base.safetensors`、`vae/qwen_image_vae.safetensors`。共享 Base 在准备期间下载完成，SHA-256 与官方文件一致（`bd43b7cffe1ed1153d9c41e7beb2f18cb1273eafbaa3af3edd6a173dc90a006e`）。实验目录中单独下载的副本已清理。 [官方 Base 权重和散列](https://huggingface.co/circlestone-labs/Anima/blob/457fbf8/split_files/diffusion_models/anima-base-v1.0.safetensors)

## 本机验证

从 `experiments/anime/lora` 运行以下检查。

```powershell
.\sd-scripts\.venv\Scripts\python.exe -c "import torch; print(torch.__version__, torch.cuda.is_available(), torch.cuda.get_device_name(0))"
Push-Location sd-scripts
.\.venv\Scripts\python.exe anima_train_network.py --help
Pop-Location
```

```text
2.9.1+cu128 True NVIDIA GeForce RTX 5080 Laptop GPU
12.8 (12, 0) ['sm_70', 'sm_75', 'sm_80', 'sm_86', 'sm_90', 'sm_100', 'sm_120']
CUDA BF16 矩阵乘法结果：256.0
Checked 72 packages in 5ms
All installed packages are compatible
usage: anima_train_network.py [-h]
```

用虚拟环境的 Python 执行 `anima_train_network.py --help`，退出码 0。训练加载共享目录的三个模型，DiT 为 28 blocks，加载报告 0 个意外缺失键、0 个意外键。Qwen3 与 VAE 报告权重键均匹配。

两次冒烟均通过 `train.ps1` 使用两张 1024×1024 纯色 PNG、对应的 caption、rank/alpha 32/32 和 10 个优化步。总耗时含加载、缓存、训练和保存。整卡显存由 `nvidia-smi --query-gpu=memory.used` 约每 0.16 秒采一次，包含并行 GPU 工作和桌面。

| 轮次 | 总耗时 | 优化和保存 | 整卡起跑 | 整卡峰值 | 采样次数 |
| --- | ---: | ---: | ---: | ---: | ---: |
| 首轮 | 101.71 秒 | 约 44 秒 | 12,771 MiB | 14,464 MiB（15.17 GB） | 641 |
| 复测 | 102.67 秒 | 约 45 秒 | 7,030 MiB | 14,352 MiB（15.05 GB） | 644 |

复测在训练进程退出时读取 CUDA allocator 的峰值。`torch.cuda.max_memory_allocated()` 为 6,231,460,352 字节，`torch.cuda.max_memory_reserved()` 为 6,614,417,408 字节，约 6.61 GB（6.16 GiB）。训练进程的 PyTorch 显存低于 14 GB，带并行负载的整卡峰值两次均超过 14 GB。空闲整卡条件未单独测量。

两次产出的 `.safetensors` 都可读，文件均为 91,855,216 字节、840 个张量。元数据为 10 步、rank 32、alpha 32。张量数值均有限，LoRA 更新非零，键名中没有 LLM adapter 或 Qwen3 LoRA 权重。两轮的临时图片、caption 及权重均已删除。依赖和上游脚本发出的 Python 转义 `SyntaxWarning` 未中断训练。

## 未验证的范围

- [Civitai 文章 31972](https://civitai.com/articles/31972) 跳到地区限制页，API 返回 HTTP 451。该文章的参数无法核对。训练参数依据模型卡和两份上游代码与文档。
- 两张纯色图只能验证训练和保存流程。真实数据的效果、停止步数和更大数据集的缓存开销需用实际数据验证。

## 可疑指令

已读内容中未发现要求植入标记、隐藏操作或改写报告的文字。以下是第三方资料中与执行命令或更改配置有关的原句，仅作引用。

> Execute `anima_train_network.py` from the terminal to start training.

[sd-scripts 训练指南](https://github.com/kohya-ss/sd-scripts/blob/88ff6b5391e89822d0463df8769591273d0d28b1/docs/anima_train_network.md)

> Comment out to train the llm_adapter, or adjust the learning rate to be >0.

[diffusion-pipe Anima 模型段](https://github.com/tdrussell/diffusion-pipe/blob/main/docs/supported_models.md#anima)
