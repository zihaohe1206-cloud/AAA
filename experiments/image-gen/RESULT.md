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

## 外部评价：FLUX.3 Image Klein 与 Krea 2（2026-11-29 晚，只读资料，未在本机跑）

用户问两者区别后要求调研评价。下面全是第三方或厂商资料，没有本机对照；“本站 16 GB 卡能不能跑”以外的结论都待本机复测。

**一句话**：两者在盲投榜上都比现用的 Z-Image Turbo 高约 80–100 分，Klein 胜在快、改图和英文字，Krea 2 胜在画风和人像；**两者的中文字都没有证据说好**，而本站默认用 Z-Image 的主要理由正是中文招牌 16/16。

| | FLUX.3 Image Klein | Krea 2（开放权重为 Medium 系） |
|---|---|---|
| Artificial Analysis 盲投 Elo（AA-Image-T2I v2.1，当晚读取） | 1040 ±11，开放权重榜第 4，总榜第 32 | 开放权重榜未收录；总榜 Krea 2 Medium Turbo 1020 ±11（第 48）、Medium 1014、闭源 Large 1036。开放的 Raw 来自 Medium 训练中途，Turbo 对应 Medium Turbo（据 buildfastwithai 转述技术报告） |
| 同榜参照 | Z-Image Turbo 937 ±11（总榜第 83）；FLUX.2 klein 4B 838、9B 931 | 同左 |
| 速度（Sogni 托管，同一硬件，1024²） | 1.8 s / 16 步；2048² 8.9 s | Turbo 3.9 s / 8 步；2048² 18.9 s（Z-Image 2.5 s / 11.8 s） |
| 本地显存 | 5.6B + Qwen3-VL-4B 编码器；BFL 称 INT8 版 8 GB 可跑 | 12B；Comfy-Org fp8 Turbo 13.1 GB（HF 文件实测大小），16 GB 卡需先卸载编码器；RTX 4070 12 GB 有人跑通 |
| 下载 | `black-forest-labs/flux-3-image-klein` 需登录接受许可（gated=auto） | `Comfy-Org/Krea-2` **不需登录**（gated=false）；官方 `krea/Krea-2-Turbo` 需登录。许可仍是 Krea 2 Community License |

逐篇要点：

- **Sogni 测速**（[原文](https://blog.sogni.ai/blogs/flux-3-image-klein-vs-turbo-models/)，托管商，四个模型都在卖，但给了逐图提示词和结果）：Klein 是唯一把海报两行英文字和麦片盒改字都做对的；Krea 2 Turbo、Z-Image 都多写了一个 “LIVE”。Klein 会在没要求时自己加乱码标签（香水瓶），建议提示词写 “no text”。Klein 最多 10 张参考图拼一个场景，每加一张多 2–5 秒；但改图时会重新取景，保人脸换姿势不如 Krea 2 Identity Edit。Sogni 默认文生图模型仍是 Krea 2 Turbo。
- **Robert Gourley 20 提示词**（[原文](https://www.robertcreative.com/blog/z-image-turbo-vs-flux-3-klein-20-prompts)，RTX 5080 16 GB、ComfyUI、全精度、每题首个种子不重抽）：Z-Image Turbo 胜 8、Klein 胜 6、平 6；无可见瑕疵 11/20 对 9/20；乱码字 6 对 9；Klein 擅长动态（狗甩水、溅水），坏起来更怪（酒杯融进脸）。**注意他用的是 Klein Base 30 步 CFG 3.5**，中位 36 s，不是 16 步蒸馏版，速度和画质都不能直接套到蒸馏版。
- **かみもと Krea 2 Raw 对 Turbo**（[原文](https://note.com/sepiablue/n/n2f80407e24fa)，RTX 4070 12 GB、ComfyUI 无界面、5 场景×5 种子、自训角色 LoRA）：Turbo fp8 平均 11.0 s，Raw bf16 28 步 92.5 s；Turbo 背景密度、光影略逊，手偶尔简化，LoRA 角色还原够用；作者上一篇称二次元画质与 Anima 相当；两者都写不好日文。他的用法是 Turbo 探索、固定种子换 Raw 出终稿。
- **Krea 2 文字**：gradually.ai 转述 LMArena 文字类投票 Krea 2 Large 1116 对 FLUX.2 klein 9B 1058（Large 是闭源版）。中文没有找到任何一方的专门测评；Seedream 系站点称 BFL 自己承认 Klein 小字会错。
- **buildfastwithai 综述**（[原文](https://www.buildfastwithai.com/blogs/krea-2-open-source-review-raw-turbo)）：多为发布稿转述（训练不含 AI 生成图、Qwen3-VL-4B 编码器、Qwen Image VAE、Raw 52 步 CFG 3.5），“2K 2 秒”无测量条件，不采信。

**对本站的含义**：Krea 2 Turbo 不用用户授权就能下（约 13 GB fp8 + 编码器 + VAE），可以先测；Klein 仍等用户在 HF 同意许可。复测沿用本页同一套盲评，重点加中文招牌题和二次元题（对照 [anime](../anime/RESULT.md) 的 Anima）。Krea 2 下载前读 `LICENSE.pdf`，记下非商用/商用条件；跑 GPU 前确认用户不在用电脑。
