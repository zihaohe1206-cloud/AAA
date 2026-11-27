# 本地生图：跑通与“怎样更精美”（2026-11-27）

## 结论

- **跑通**：用户自装的便携 ComfyUI v0.45（torch 2.14+cu130），无界面启动，通过 HTTP API 驱动。所有模型、输入和输出都放在本项目内（`--base-directory`），没有改 ComfyUI 目录。RTX 5080 Laptop 16 GB 上，1024² 图的单张耗时：Z-Image Turbo nvfp4 约 3.6 秒，bf16 约 7.8 秒，FLUX.2 klein 4B 约 2.8 秒；2K 精修约 20 秒。
- **最大的杠杆是提示词由谁写**：同一模型、同一种子，由 agent 按规则把短句扩写成 100–350 词的画面描述，双盲总评胜短句 14:2（Codex）和 15:1（Claude）。
- **2K 精修有用**：流程是 ESRGAN ×4 → ×0.5 → Z-Image 去噪 0.33、5 步（官方模板）。在原分辨率局部裁切上，它胜过“只用 ESRGAN 放大”：Codex 12:4，Claude 10:5:1，两评委一致 12/16。
- **不值得纠结的**：nvfp4 和 bf16 打平（6:10 和 6:9，bf16 略占上风但没有决定性）；采样器 res_multistep 和 dpmpp_sde+beta 打平（sde 慢 2 倍）。
- **本地 4B 扩写器**：Z-Image 的文本编码器 Qwen3-4B 可以直接用 ComfyUI 的 TextGenerate 生成文字，作为离线扩写器，不用额外下载，约 7 秒。但它只比短句略好（7:9、5:11），输给 agent 扩写（3:13、5:11），还会写出自相矛盾的描述（“黑猫……棕色毛”）。
- **模型取舍**：Z-Image 和 FLUX.2 klein 4B 用同样的扩写提示词时，总评打平（8:8、7:9）。但 klein 写中文招牌全错（4/4 张），Z-Image 各组 16/16 张都把“山海茶馆”写对了。因此默认用 Z-Image。
- **种子几乎不带来变化**：Z-Image Turbo 同一提示词换种子，构图基本相同。要得到不同方案，得改提示词。
- **受阻**：FLUX.3 Image Klein（2026-10-14 上架，Comfy 模板自带 9B 提示词扩写器）需要登录 Hugging Face 并接受 FLUX Kommunity 许可（下载返回 401）。按规则 agent 不代为接受条款，需要用户自己在网页上同意并配置令牌后才能试。

已采用为项目技能 [local-image-gen](../../.agents/skills/local-image-gen/SKILL.md)，工具在 `tools/image/`。

## 调研（先网搜，后对照账本）

账本和本地笔记里此前没有生图相关条目。2026 年的综述类博客多推荐 Z-Image Turbo 和 FLUX.2 klein 4B 作为 16 GB 卡的首选，但各家数字互相矛盾，所以设置一律以原作为准：
- Hugging Face 上 Tongyi-MAI/Z-Image-Turbo 的模型卡：6B 参数，Apache 2.0，推荐 8–9 步、CFG 0，1024²。
- FLUX.2-klein-4B 的模型卡：Apache 2.0，4 步，标称约 13 GB 显存；9B 版是非商用许可。
- ComfyUI 自带的官方模板包 `comfyui_workflow_templates_json` 0.1.131，含 `image_z_image_turbo`、`image_flux2_klein_text_to_image`、`utility_z_image_turbo_2k_upscaler`、`image_flux3_klein_*`。
- Z-Image 的 GitHub 仓库 README 提到 Prompt Enhancer，但仓库里没有对应实现。扩写规则因此借用 FLUX.3 模板里的 upsampler 系统提示词。

Z-Image 官方模板设置：res_multistep / simple，8 步，CFG 1，ModelSamplingAuraFlow shift 3，CLIPLoader 类型 lumina2。精修模板设置：dpmpp_2m_sde / beta，5 步，去噪 0.33。

## 方法

8 个短题目（`prompts/set1.json`）分别考验人像、风景、产品、英文招牌、中文招牌、水彩插画、室内和“3 个孩子加 1 条狗”的多主体场景，每题用种子 11 和 22。共 7 组（arm），生成 112 张 1024² 图，再加 32 张 2K 图（精修和对照各 16 张）：

| arm | 内容 |
|---|---|
| short_fp4 / short_bf16 | 原短句，Z-Image nvfp4 / bf16 |
| short_fp4_sde | 原短句，dpmpp_sde + beta |
| local_fp4 | Qwen3-4B 按 FLUX.3 upsampler 系统提示词扩写 |
| claude_fp4 | Claude 主会话按同一份规则手写扩写 |
| klein_short / klein_claude | FLUX.2 klein 4B 蒸馏版，4 步 |

评审是双盲成对比较：每组对比 16 对，6 组共 96 对，左右随机，编号跨组打乱，答案表 `judge/key.json` 不给评委。评审标准写死在 [judge/JUDGE.md](judge/JUDGE.md)：保真度先核对数量和文字，然后看缺陷、美感，最后给总评。评委是 Codex（gpt-6.2-sol low，图片用 `-i` 附上，只读沙箱，4 批并行）和 4 个 Claude 子 agent。两家都没有报告可疑指令。

| 对比 | Codex 总评 | Claude 总评 |
|---|---|---|
| C1 short_fp4 vs short_bf16 | 6:10 | 6:9（1 平） |
| C2 short_fp4 vs short_fp4_sde | 8:8 | 7:9 |
| C3 short_fp4 vs local_fp4 | 7:9 | 5:11 |
| C4 short_fp4 vs claude_fp4 | 2:14 | 1:15 |
| C5 local_fp4 vs claude_fp4 | 3:13 | 5:11 |
| C6 claude_fp4 vs klein_claude | 8:8 | 7:9 |

保真度一项两家一致 79/96，意见相反 0；总评一致 79/96，相反 16（集中在差距小的 C1、C2、C6）。美感一项分歧最大，一致 73/96，相反 22。完整分项用 `python -I judge/tally.py` 复算。

精修评审（`judge2/`）：16 对，取 2048² 图中央 768² 的原分辨率裁切，比较精修与只用 ESRGAN 放大。标准见 [judge2/JUDGE.md](judge2/JUDGE.md)。

## 复现

1. `bash tools/image/download.sh --all`
2. `pwsh -NoProfile -File tools/image/serve.ps1`，本轮跑时设了 `$env:AAA_IMAGE_OUT=experiments/image-gen/out/comfy`
3. `python -I tools/image/gen.py experiments/image-gen/jobs_r1_*.json --out experiments/image-gen/out`。Python 用 ComfyUI 便携版自带的 `python_embeded\python.exe`。

`make_jobs.py` 生成任务清单，`sheet.py` 拼对照图，`make_pairs.py` 生成盲评配对；三者都只读写本目录的 `out/` 和 `judge/`。驱动本轮跑时位于 `experiments/image-gen/gen.py`，之后搬到 `tools/image/gen.py`，内容不变。种子固定，但驱动或 ComfyUI 版本不同可能导致像素级差异。PNG 和配对图未提交，见 `.gitignore`；各题对照图在 `out/sheets/`，耗时和扩写文本在 `out/results.jsonl`。

## 局限

- 每组 16 对，评委是两个大模型，没有人类评审。C1、C2、C6 的差距在噪声范围内。
- 我的扩写是我（Claude）写的，评委里也有 Claude。不过 Codex 给出的差距同样悬殊（14:2），所以结论不依赖同家评委。
- 只测了 1024² 方图和一个提示词风格。没测 LoRA、ControlNet、Z-Image 基础版（50 步，带 CFG）和 FLUX.3。
