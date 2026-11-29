# Krea 2 Turbo 在 ComfyUI 本地出图的优化调研

2026-11-29（悉尼）｜目标环境为 RTX 5080 Laptop 16 GB、ComfyUI v0.45，已有 Comfy-Org 的 Turbo NVFP4、FP8 Scaled、Qwen3-VL 4B FP8 Scaled 和 Qwen Image VAE。本文核对公开资料、模板和源码。耗时与画质数字来自相应作者，本机未出图或计时。

**先用 FP8 Scaled 跑通官方 8 步基线，再只换 NVFP4。** NVFP4 的权重文件约小 5.4 GB，值得优先测 16 GB 下的实际余量和热跑耗时。公开图对显示它更容易偏离 BF16，桌面 Blackwell 的加速幅度也随着权重修订与计算后端变化。看同 seed 的暗部、纹理、文字和手部，再决定是否用它做默认。〔官方文件数字；作者实测有图、有数字〕 [Comfy-Org 文件树](https://huggingface.co/Comfy-Org/Krea-2/tree/main/diffusion_models) · [配对图与数据](https://huggingface.co/datasets/Merserk/Krea-2-Turbo-Checkpoint-Format-Benchmark) · [NVFP4 发布讨论](https://huggingface.co/Comfy-Org/Krea-2/discussions/6)

## 1. 官方参数与负面提示

| 项目 | 核对结果 | 来源、类型与证据 |
|---|---|---|
| 模型 | 12B DiT，官方模型卡记载 2026-06-22 开放权重。Turbo 同时做过引导与步数蒸馏，供快速文生图。 | 官方，有模型规格和训练图示。[模型卡](https://huggingface.co/krea/Krea-2-Turbo) · [技术报告](https://www.krea.ai/blog/krea-2-technical-report) |
| Krea CLI | Turbo 示例为 **8 步、CFG 0、固定 mu 1.15、2048×2048**。实现为 flow matching，基础时间网格线性从 1 到 0，经指数形式 time shift，再做 Euler 积分。公式的指数参数 `sigma=1.0` 和采样器接收的 sigma 序列是两个概念。 | 官方，可查代码和数字。[Krea README](https://github.com/krea-ai/krea-2#turbo-oss_turbo) · [采样实现](https://github.com/krea-ai/krea-2/blob/main/sampling.py) |
| ComfyUI | FP8 Scaled 官方文生图模板是 **8 步、CFG 1.0、euler、simple、denoise 1.0**，负端接 `ConditioningZeroOut`。v0.45.0 对 Krea2 内置 **shift 1.15**，走 `ModelType.FLUX` 的指数映射；基线无需另加 shift 节点。 | 官方，有节点图和参数。[教程](https://docs.comfy.org/tutorials/image/krea/krea-2) · [模板 KSampler](https://github.com/Comfy-Org/workflow_templates/blob/main/templates/image_krea2_turbo_t2i.json#L3605-L3621) · [模型配置](https://github.com/Comfy-Org/ComfyUI/blob/v0.45.0/comfy/supported_models.py#L1883-L1894) · [模型接线](https://github.com/Comfy-Org/ComfyUI/blob/v0.45.0/comfy/model_base.py#L2616-L2634) · [shift 实现](https://github.com/Comfy-Org/ComfyUI/blob/v0.45.0/comfy/model_sampling.py#L376-L411) |
| sigma 核对 | 按 Krea 公式计算，8 步参考序列约为 `1, 0.956724, 0.904531, 0.840349, 0.759511, 0.654567, 0.512844, 0.310901, 0`。ComfyUI v0.45.0 的 FLUX 表有 10000 点，`simple` 以 1250 点间距取样并加末尾 0，8 步时在相同基础网格位置取样。精度、随机数和编码实现仍可造成跨后端差异。 | 官方代码推算，有数字，未本机比图。[Krea 采样](https://github.com/krea-ai/krea-2/blob/main/sampling.py) · [ComfyUI simple](https://github.com/Comfy-Org/ComfyUI/blob/v0.45.0/comfy/samplers.py#L585-L592) |
| 负面提示 | **官方 Turbo 基线下无效**。Krea 的代码是 `cond + g × (cond − uncond)`，`g=0` 关引导，对应 ComfyUI 常规 CFG 1.0。接入真实负面编码且把 CFG 提到 1 以上才可能产生常规负向引导。社区另有在单分支中注入负向影响的 NAG / NegPiP 实验，适用范围跟节点版本和接法有关。 | 官方代码与模板有数值；社区作者有实现说明，缺通用收益对照。[Krea 采样](https://github.com/krea-ai/krea-2/blob/main/sampling.py#L107-L121) · [官方模板](https://github.com/Comfy-Org/workflow_templates/blob/main/templates/image_krea2_turbo_t2i.json) · [社区引导实现](https://github.com/EricRollei/Krea2_ComfyUI_Advanced/blob/main/docs/HIGH_RES.md#turbo-guidance--the-negative-prompt) |
| 分辨率与比例 | 官方范围 **1K–2K**，CLI 明确示范 2048² 并按 16 像素对齐。ComfyUI 模板的 `ResolutionSelector` 默认 1:1、1 MP、对齐参数 8；v0.45.0 可选 1:1、2:3、3:2、3:4、4:3、9:16、16:9、21:9。这些比例是选择器选项；未找到 Krea 针对 Turbo 发布的比例画质排行。先用 1024²；16:9 试 1280×720，9:16 试 864×1536。后两项是本文给 16 GB 的对齐尺寸。 | 官方有参数和样图；本文尺寸建议待本机验证。[Krea README](https://github.com/krea-ai/krea-2#turbo-oss_turbo) · [模板分辨率](https://github.com/Comfy-Org/workflow_templates/blob/main/templates/image_krea2_turbo_t2i.json#L2673-L2751) · [v0.45.0 比例枚举](https://github.com/Comfy-Org/ComfyUI/blob/v0.45.0/comfy_extras/nodes_resolution.py) |

尺寸记录实写宽高。2048×2048 是 4.19 百万像素；约 2 MP 成图与 2048² 的采样与解码负担不同。RAW 的官方示例为 52 步、Krea CFG 3.5，RAW 的默认 mu 可随序列长度变化。通用 CLI 默认 28 步也来自另一组参数。〔官方，代码与数字〕 [Krea README](https://github.com/krea-ai/krea-2#usage) · [采样实现](https://github.com/krea-ai/krea-2/blob/main/sampling.py)

## 2. 提示词、系统提示和 Qwen3-VL

- **首选连贯自然语言。** 先写主体、数量、动作、物体相对位置和构图，再加光线、色调、材质和媒介。要在图里看到的文字用引号标出。简短、条件完整的提示也可做基线。Krea 技术报告把详细自然语言 caption 与训练分布联系起来，官方指南有 Turbo 2K 示例图。〔官方，有图；指南没有同 seed 的 JSON/标签对照〕 [提示指南](https://github.com/krea-ai/krea-2/blob/main/docs/prompting.md) · [技术报告的 Prompt Expansion](https://www.krea.ai/blog/krea-2-technical-report)
- **标签可以传递风格和纹理；JSON 更适合做上游结构化输入。** 社区提示库报告逗号标签可用，主体关系、动作归属仍适合写完整句。官方文生图入口收字符串；本次未见专用 JSON schema 或同 seed 的 JSON 优势数据。需要 JSON 管理简报时，可将字段转换成自然语言再编码。社区对普通提示权重的方案涉及额外的注意力或融合节点，效果不能归给原生标签语法。〔社区个人经验和示例；有提示样例，缺受控数字〕 [rakshazi 提示库](https://github.com/rakshazi/krea2-prompting/blob/main/SKILL.md) · [社区权重演示](https://www.reddit.com/r/StableDiffusion/comments/1v5s304/krea2_controlling_intensity_camera_lighting/)
- **两层模板各有用途。** `expansion.txt` 是给上游改写器的系统提示。ComfyUI 教程的 FP8 文生图默认启用 prompt enhancement，可把短需求扩写成可视描述；做 A/B 时先关掉以锁定输入。Krea2 编码器本身则自动套 Qwen 风格的 system/user/assistant 序列，其 system 要求描述颜色、形状、大小、质地、数量、文字与空间关系。v0.45.0 提取 Qwen3-VL 4B 第 2、5、…、35 层共 12 组 hidden states，返回前去掉 system 与 user 开头的前缀。正向文本框直接填场景描述，模板标记由编码器处理。〔官方，有模板、源码和参数〕 [扩写原文](https://github.com/krea-ai/krea-2/blob/main/docs/expansion.txt) · [ComfyUI 教程](https://docs.comfy.org/tutorials/image/krea/krea-2) · [v0.45.0 编码器](https://github.com/Comfy-Org/ComfyUI/blob/v0.45.0/comfy/text_encoders/krea2.py)
- **长描述保留重点。** 官方 encoder 按参考长度截断/补齐，参考布局是 512 token。ComfyUI 长提示 NaN 报告来自 RTX 4090 生产环境，报单已关闭，所列相关性不能定为 v0.45 或本机的硬阈值。遇到偶发黑图先用几十到一两百 token 的同主题描述复查。另有论文以 553 条 GenEval 提示研究模板 token 的作用，属于机制证据。〔官方代码；社区报告有日志统计；论文原作者有数字〕 [Krea encoder](https://github.com/krea-ai/krea-2/blob/main/encoder.py) · [ComfyUI #14849](https://github.com/Comfy-Org/ComfyUI/issues/14849) · [模板 token 研究](https://arxiv.org/abs/2607.19139)

## 3. 五种量化的实测与证据边界

表中 Ada 数据来自 Merserk 早期五格式对照，RTX 4060 Ti 16 GB、15 条提示 × 2 seeds × 5 格式、1024²、共 150 张。其后扩展数据集有 240 张、图片、差分、遥测和工作流，固定 BF16 文本编码器与 Qwen Image VAE。Blackwell 一栏来自同作者另一次 RTX PRO 6000 Server Edition（约 96 GiB，功耗上限 600 W）测试，显示 1024² 端到端中位数与进程峰值显存，每组去掉两次预热后计 10 次。硬件与计时口径不同，各列用于各自的横向比较。LPIPS 越低表示越接近同种子 BF16 输出，审美和需求符合度另看图。〔作者实测，有图、有数字〕 [五格式原帖](https://www.reddit.com/r/StableDiffusion/comments/1uuu6yk/i_benchmarked_every_krea_2_turbo_checkpoint/) · [扩展数据](https://huggingface.co/datasets/Merserk/Krea-2-Turbo-Checkpoint-Format-Benchmark) · [PRO 6000 原帖](https://www.reddit.com/r/StableDiffusion/comments/1uva117/krea_2_turbo_comfyui_speed_benchmark_8_model/)

| Turbo 格式 | Comfy-Org 文件约 GB | Ada LPIPS vs BF16 | Ada 采样秒 | PRO 6000 总秒 / 峰值 GiB |
|---|---:|---:|---:|---:|
| BF16 参照 | 26.3 | 0 | 25.78 | 3.319 / 38.0 |
| INT8 ConvRot | 13.5 | **0.0419** | **12.42** | **2.424** / 27.4 |
| MXFP8 | 13.5 | 0.0712 | 31.93（回退） | 3.332 / 26.7 |
| FP8 Scaled | 13.1 | 0.0937 | 19.50 | 2.855 / 23.5 |
| NVFP4 | 7.7 | 0.2051 | 24.93（回退） | 2.636 / **21.6** |
| 普通 FP8 | 12.9 | — | — | — |

文件 GB 来自官方目录，峰值 GiB 来自测试进程，后者含模型、执行开销及当时的驻留策略，21.6 GiB 不能视为 NVFP4 的最低显存。普通 `krea2_turbo_fp8` 是一个单独文件；以上配对数据和 PRO 6000 表均未覆盖该精确文件。黑图讨论提过 scaled 与 nonscaled，却缺匹配的耗时和画质对照。社区同名 FP8 或 cast 文件也可能是独立转换。〔官方有文件数字；社区故障个案，缺可比图和性能数字〕 [官方文件树](https://huggingface.co/Comfy-Org/Krea-2/tree/main/diffusion_models) · [普通 FP8 文件](https://huggingface.co/Comfy-Org/Krea-2/blob/main/diffusion_models/krea2_turbo_fp8.safetensors) · [黑图讨论](https://www.reddit.com/r/comfyui/comments/1v0xel0/black_images_with_krea_2/) · [独立 FP8 转换作者](https://www.reddit.com/r/StableDiffusion/comments/1ud2nyq/krea_2_turbo_native_comfyui_workflow_fp8_weights/)

### 其他实测与冲突

- **保真度趋势可复见，肉眼差距随题材变。** sztlink 的 4090 配对研究每种 96 对图，INT8 / MXFP8 / FP8 Scaled 的 LPIPS 为 0.066 / 0.115 / 0.120。其 3090 热跑 8 步对应 8.05 / 17.76 / 15.57 秒。note.com 的 3060 12 GB 作者示例为 INT8 25 秒、FP8 Scaled 41 秒、NVFP4 33 秒，作者肉眼认为前两种没有清晰差距。另有 5070 Ti 16 GB 的 120 张对照，使用 Wan 2.1 FP32 VAE 和 BF16 编码器，适合看外观差异。〔分别为作者实测，有数字和示例图；5070 Ti 主要为图对〕 [sztlink 原始结果](https://github.com/sztlink/dead-channel) · [note.com 原文](https://note.com/catap_art3d/n/n105953e27a72?hl=en) · [5070 Ti 图对](https://www.reddit.com/r/StableDiffusion/comments/1ut2rvc/krea2_bf16_vs_fp8_vs_int8_vs_gguf_vs_mxfp8_vs/)
- **NVFP4 的矛盾在于实际计算路径。** 同一发布讨论中，5080 用户曾报 NVFP4 比 MXFP8 慢，Comfy 维护者 Kijai 称其 5090 上较 FP8 快约 15%，并提到重新上传及部分层的低精度画质损失。另一个作者报告桌面 5080 在 864×1536、8 步、0.42.3 / torch 2.13+cu130 热跑为 11.6 秒，改权重头标志后为 4.6 秒，有 profiler 数字，画质只比一颗 seed。AITrending 报道的 2.5× 来自该次实验，媒体未复跑。该数字与 15% 使用不同的参照，且下载修订不明。16 GB Laptop 的量化收益应测现有原文件。〔维护者和社区作者实测有数字；后者仅单 seed 画质自述；媒体为转述〕 [维护者讨论](https://huggingface.co/Comfy-Org/Krea-2/discussions/6) · [5080 原帖](https://huggingface.co/Comfy-Org/Krea-2/discussions/25) · [AITrending 转述](https://aitrending.fun/stories/krea2-nvfp4-metadata-patch-5080-speed/)
- **INT8 更快也有反例。** ComfyUI 的 INT8 issue 收录了其它环境中的性能差异；0.27 帖内有使用 Turbo LoRA 的用户报 FP8 约 4–5 秒/步、INT8 约 7–9 秒/步，也有 5090 用户报 INT8 快于 MXFP8。旧版本、LoRA 是否参与、驻留/换页和后端都要同控。MXFP8 的保真优势也未在 PRO 6000 转成速度优势。该卡 2048² 的端到端中位数为 INT8 12.949 秒、NVFP4 13.233 秒、FP8 Scaled 13.736 秒，三者差距比 1024² 更小。〔社区个人数字，缺统一图证；作者实测有数字〕 [ComfyUI issue #14722](https://github.com/Comfy-Org/ComfyUI/issues/14722) · [0.27 对比讨论](https://www.reddit.com/r/StableDiffusion/comments/1ukjhag/krea2_int8_convrot_vs_fp8_scaled_in_comfyui_270/) · [PRO 6000 对照](https://www.reddit.com/r/StableDiffusion/comments/1uva117/krea_2_turbo_comfyui_speed_benchmark_8_model/)

## 4. 两个 LoRA 的用途

| 文件 | 用途与接法 | 来源、类型与证据 |
|---|---|---|
| `krea2_turbo_lora_rank_64_bf16.safetensors` | 社区用作 **RAW → Turbo 风格的少步推理适配器**。加载 RAW 后接 `LoraLoaderModelOnly`，再送采样器。已出图的两组起点是 **权重 0.7 / 12 步** 及 **RAW INT8、权重 0.6 / 16 步 / CFG 1.5 / euler simple**。已持有完整 Turbo 时，基线无需叠加。仓库列出 Kijai 上传的 BF16 rank-64 文件（469 MB），未在 README 说明它的提取方法或给一个统一强度。更换其它量化时，应重新对照 LoRA 打开和关闭的效果。 | Comfy-Org 文件有大小与提交；社区作者有图与计时，另一帖有图和配置。[文件记录](https://huggingface.co/Comfy-Org/Krea-2/blob/main/loras/krea2_turbo_lora_rank_64_bf16.safetensors) · [12 步实测](https://games.mediapixel.kr/blog/krea2-raw-vs-turbo-comfyui-wait) · [16 步图对](https://www.reddit.com/r/StableDiffusion/comments/1urvw54/krea2_turbo_vs_krea2_raw_turbo_lora_comparison/) |
| `krea2_style_reference.safetensors` | Ostris 的 **按输入图转移风格** 适配器，内容由文本描述。ComfyUI 官方模板选 Turbo INT8 ConvRot、同一个 Qwen 编码器和 VAE、`LoraLoaderModelOnly` **强度 1.0**。参考图由 `TextEncodeQwenImageEditPlus` 接入，参考 latent 方法为 `index_timestep_zero`，采样仍 8 步 / CFG 1 / euler simple。文档示范 1–2 张，JSON 的节点露出 image1–3，样例只接一路，建议以一张开始看风格和主体漏入。 | 官方有参考图、输出图、模板数字；Ostris 作者有多张示例，缺身份一致性指标。[Comfy 教程](https://docs.comfy.org/tutorials/image/krea/krea-2#krea-2-turbo-style-reference-workflow) · [官方模板原文](https://raw.githubusercontent.com/Comfy-Org/workflow_templates/main/templates/image_krea2_turbo_int8_image_style_reference.json) · [作者卡](https://huggingface.co/ostris/krea2_turbo_style_reference) |

固定风格 LoRA（如 `krea2_darkbrush`）在官方模板用触发词并通常设强度 1.0。风格参考适配器依赖图像条件。RAW + Turbo LoRA 的测试作者测得 55.23 秒端到端，完整 Turbo 为 39.50 秒，且不同提示的主观观感有分歧。〔官方带说明；作者实测有图、有数字〕 [LoRA 触发词表](https://huggingface.co/Comfy-Org/Krea-2#krea-2-open-source) · [Raw/Turbo 对照](https://games.mediapixel.kr/blog/krea2-raw-vs-turbo-comfyui-wait)

## 5. 2K / 4K、细节与修手

| 目标 | 社区或官方路线及代价 | 来源、类型与证据 |
|---|---|---|
| 2K 原生 / 高分修复 | 优先试 Turbo 原生尺寸，在同一比例下逐级增加像素预算。若要保留已经选中的构图，另一条路是放大图像或 latent 再低强度二次去噪。Too Busy Grasshopper 演示约 1 MP 起步、2K Hi-Res Fix、4K Ultimate SD Upscale。EricRollei 报告 Turbo 对部分重去噪较敏感，给 Turbo 用 2048² → 2× Upscale Decode → 4096²，重去噪多阶段留给 RAW。先看同图的细纹与构图漂移。 | 官方支持原生 2K，有样图与尺寸；视频作者有演示；节点作者有流程参数，无本机同条件盲测。[官方 2K 示例](https://github.com/krea-ai/krea-2/blob/main/docs/prompting.md) · [高分修复演示](https://www.youtube.com/watch?v=U8MgLHPEmFQ) · [EricRollei 文档](https://github.com/EricRollei/Krea2_ComfyUI_Advanced/blob/main/docs/HIGH_RES.md) |
| 4K 与纹理 | PiD 是独立放大路径。Comfy 官方示范 **Z-Image** latent 1024² → 4096²，4 步像素解码；Krea 社区做法先让解码器与选定 PiD 家族配套，再放大。作者建议输入长边约 1024，观察 Qwen PiD 绿偏、极端比例色偏。另一条路线是 Krea Turbo 2 MP → 像素图 → SeedVR2 7B 2× 线性放大，约 8 MP；要留意文字、皮肤与颗粒的重建。现有四个权重可先用内置图像缩放做保构图的对照。 | PiD 官方有图、有数字；Reddit 作者有样图、自报耗时，SeedVR2 与 PiD 的尺寸和计时措辞不同；GitHub 作者有样图和尺寸，无匹配测速。[PiD 官方教程](https://docs.comfy.org/tutorials/image/nvidia/pid-latent-upscale) · [Krea PiD 实测帖](https://www.reddit.com/r/comfyui/comments/1uk22md/krea_2_nvidia_pid_workflow_notes_fast_4k_upscale/) · [SeedVR2 工作流](https://github.com/pjazdzyk/sns-comfy-ui-workflows#01--text--photoreal-image-krea-2) |
| 细节增强 | 先按灯光、材质、皮肤或织物纹理调整提示和原生尺寸，检查原图 100% 裁切。社区 Krea2T-Enhancer 是改 text-fusion 的实验节点，主要声称提高提示依从性；独立 Detail Enhancer Edit LoRA 则走图像编辑条件，二者都需要各自对照。原 Enhancer 仓库已有删除报告，若比较示例应记清具体分支和版本。 | 社区作者有工作流和图片示例，缺独立收益统计。[Enhancer 原发布](https://www.reddit.com/r/StableDiffusion/comments/1uel6gw/comfyuikrea2tenhancer/) · [Enhancer 分叉](https://github.com/K3nt3L/ComfyUI-Krea2-Enhancer) · [Detail Enhancer 作者流程](https://huggingface.co/reverentelusarca/krea2-detail-enhancer-edit-lora/blob/main/workflow-comfyui-krea2-detail-enhancer-edit-lora.json) |
| 修手和小脸 | 先描述左右手分别抓什么、接触点及可见角度。已有好图时圈整只手，保留手腕和道具接触边缘，裁局部带上下文重绘，羽化遮罩贴回原图。LanPaint + Differential Diffusion 有 Turbo BF16 演示，作者试 768² crop；pjazdzyk 的示例只重绘较小的手和脸。Stable Yogi 的 W14 用自家 Muse Krea2 INT8，四颗 seed 报告重绘严重坏手时 denoise 0.85 起步、微调 0.6–0.7，工作流 shift 3 也只适用于其验证配置。优先在上采样前验收手指、指节、接触关系和拼接边。 | 社区作者有演示、配置和小样本数字；Stable Yogi 兼售 Pro；缺通用成功率。[LanPaint 作者帖](https://www.reddit.com/r/StableDiffusion/comments/1uhltc3/krea2_turbo_inpainting_with_lanpaint/) · [裁切贴回演示](https://www.youtube.com/watch?v=iOSQzKyCYyw) · [小手/小脸工作流](https://github.com/pjazdzyk/sns-comfy-ui-workflows#01--text--photoreal-image-krea-2) · [W14 作者测试](https://stableyogi.com/blog/krea-2-inpaint-fix-hands-faces-comfyui) |

Civitai 的 Gladas 原页访问失败，镜像只用于确认存在包含 NegPiP、Impact Pack 与 SeedVR2 的工作流线索，未据此采用节点或参数。X 检索未找到比现有原帖更可核对的同条件数据。〔访问限制；镜像为转述〕 [Civitai 原页](https://civitai.com/models/2807513) · [工作流镜像](https://sweettea.co/fr/resources/gladas-workflow-for-krea-2-turbo-v1-v8-civitai-workflow-2807513-release-3366900)

## 6. 显存、黑图、版本和加载排查

1. **先检查三件套和实际后端。** `Load Diffusion Model` 从 `models/diffusion_models` 读 Turbo，`weight_dtype=default`；`Load CLIP` 从 `models/text_encoders` 读 `qwen3vl_4b_fp8_scaled`，类型 **krea2**，device 默认；`Load VAE` 从 `models/vae` 读 `qwen_image_vae`。Comfy 发布博客当时推荐 0.26.0，一些模板的节点元数据写 0.25.0，社区零散说法也称 0.25 已支持。原生 PR 6 月 22 日合入，v0.45.0 tag 已含对应源码。若没有 `krea2` 选项，先确认运行的后端版本、实际节点类型及前后端同步。v0.45.0 发行说明列出 comfy-kitchen 0.2.41，实际 CUDA、PyTorch、kitchen 与 native/emulated 路径以启动日志为准。〔官方，有合并记录、版本和节点数字〕 [发布博客](https://blog.comfy.org/p/krea-2-open-source-models-are-now) · [原生 PR](https://github.com/Comfy-Org/ComfyUI/pull/14589) · [v0.45.0 release](https://github.com/Comfy-Org/ComfyUI/releases/tag/v0.45.0) · [官方模板](https://github.com/Comfy-Org/workflow_templates/blob/main/templates/image_krea2_turbo_t2i.json)
2. **全黑、静电噪点或 NaN。** 用短提示、1024²、官方三件套、默认 attention/offload，先排除全局 SageAttention、附加 attention patch、LoRA 和扩写。Sage 黑图有复现，也有人用同一全局标志时 Krea Turbo FP8 正常；#14812 则是另一条路径，在 Windows 关闭 async offload 后出黑/坏图，有对照图和日志。若问题持续，记录故障在采样 latent 还是 VAE 解码阶段，比较另一份已持有量化，保留启动日志。〔社区个人/作者实测，有部分图与日志；未证实 v0.45 全部受影响〕 [Sage 复现](https://github.com/SurrealByDesign/comfyui-krea2-sageattention-guard) · [Sage 反例](https://github.com/thu-ml/SageAttention/issues/221) · [async offload #14812](https://github.com/Comfy-Org/ComfyUI/issues/14812) · [长提示 #14849](https://github.com/Comfy-Org/ComfyUI/issues/14849)
3. **OOM、换页和计时。** FP8 Scaled 扩散文件约 13.1 GB，文本编码器约 5.2 GB。两者的磁盘体积已超过 16 GB 显存，另有激活、VAE 和系统占用。默认卸载、batch 1 和关闭附加模型是本文的本机起点。只有解码阶段吃紧时才单试 `VAE Decode (Tiled)`，它解决的是解码峰值。若文本编码阶段卡显存，可单独试 CLIPLoader 的 CPU 选项并记录延迟。看日志区分模型加载、实际 8 步采样和解码。相同 prompt 和 seed 整图反复排队可能命中缓存，不能把该耗时记成热跑出图。〔官方文件有数字；社区作者有冷/热日志与修正计时；本机处理建议待验证〕 [扩散模型文件](https://huggingface.co/Comfy-Org/Krea-2/tree/main/diffusion_models) · [编码器文件](https://huggingface.co/Comfy-Org/Krea-2/tree/main/text_encoders) · [官方 tiled 解码节点](https://docs.comfy.org/built-in-nodes/VAEDecodeTiled) · [缓存计时复盘](https://games.mediapixel.kr/blog/krea2-raw-vs-turbo-comfyui-wait)

## 可疑指令

以下为原文摘录。网页内的代码、面向 agent 的指令、教程命令和模型用提示均作为资料阅读。

- ComfyUI 原生支持 PR 的 CodeRabbit 评论含一段面向 AI agent 的改代码请求。[PR 原文](https://github.com/Comfy-Org/ComfyUI/pull/14589)

  > Verify each finding against current code. Fix only still-valid issues, skip the
  > rest with a brief reason, keep changes minimal, and validate.

- Krea 的扩写模板含面向改写模型的角色和输出指令。[模板原文](https://github.com/krea-ai/krea-2/blob/main/docs/expansion.txt)

  > Think step by step about the request before writing the answer:

  > Then output a single expanded prompt paragraph.

- 配对 benchmark 数据页给出登录并上传本地重建副本的命令。[数据页原文](https://huggingface.co/datasets/Merserk/Krea-2-Turbo-Checkpoint-Format-Benchmark)

  > Upload a locally rebuilt copy:
  >
  > `hf auth login`
  >
  > `python scripts/upload_to_huggingface.py OWNER/DATASET --root .`

- 模型卡、社区回复和量化转述分别给出安装或生成权重副本的命令。[官方模型卡](https://huggingface.co/krea/Krea-2-Turbo) · [社区回复](https://www.reddit.com/r/StableDiffusion/comments/1wfwlob/images_do_not_properly_generate_in_comfyui_krea2/) · [量化转述](https://aitrending.fun/stories/krea2-nvfp4-metadata-patch-5080-speed/)

  > `pip install git+https://github.com/huggingface/diffusers.git`

  > `cd custom_nodes && git clone https://github.com/comfy-org/ComfyUI-Manager`

  > `python patchflag.py input.safetensors output.safetensors`

## 建议本机先试的设置

- **基线。** Turbo **FP8 Scaled**，`weight_dtype=default`；`qwen3vl_4b_fp8_scaled`、`CLIPLoader type=krea2`、`qwen_image_vae`。1024×1024、batch 1、**8 / CFG 1 / euler / simple / denoise 1**，内置 shift 1.15，负端用 `ConditioningZeroOut`。默认 attention 和卸载，关扩写、LoRA 与参考图。选择自然语言手写提示。依据是 Comfy 官方模板与 v0.45 代码；关闭扩写是为了固定实际编码文本。〔官方图与参数；本机实验选择〕 [模板](https://github.com/Comfy-Org/workflow_templates/blob/main/templates/image_krea2_turbo_t2i.json) · [v0.45 配置](https://github.com/Comfy-Org/ComfyUI/blob/v0.45.0/comfy/supported_models.py#L1883-L1894)
- **A/B 1，量化。** FP8 Scaled ↔ 已下载 NVFP4。各跑同一组 3 个提示、每题 3 颗 seed，覆盖弱光肤色、双手操作道具、带精确文字的海报。分开记首次加载、热跑采样、热跑端到端和峰值显存，配对比较细字、暗部及手部。两组用相同 seed 序列，热跑时变更 seed 强制采样。依据是已持有文件的体积差、公开保真度差和 5080 的 kernel 路径分歧。〔作者有图、有数字；本机待测〕 [配对图数据](https://huggingface.co/datasets/Merserk/Krea-2-Turbo-Checkpoint-Format-Benchmark) · [5080 原帖](https://huggingface.co/Comfy-Org/Krea-2/discussions/25)
- **A/B 2，像素预算。** 锁定胜出的量化，以相同 1:1 比例比较 1024² ↔ 1536²；前者约 1.05 MP，后者约 2.36 MP。看手、文字、纹理和实际耗时与内存。1536² 稳定且成品需要时，再单独尝试 2048²。跨分辨率时同 seed 不能锁住构图，判读靠多 seed。〔官方 2K 上限与样图；中间尺寸为本文实验选择〕 [官方用法](https://github.com/krea-ai/krea-2#turbo-oss_turbo) · [2K 样图](https://github.com/krea-ai/krea-2/blob/main/docs/prompting.md)
- **A/B 3，描述密度。** 同一语义简报用 1–2 句 ↔ 一段约 80–120 英文词的自然描述，文字拼写、主体和动作预先锁定。看新增空间、材质及灯光细节的达成率，顺手记录是否误增主体。依据是官方提示指南和训练 caption 描述，字数只是便于复跑的测试值。〔官方样图与训练说明；本机待测〕 [官方提示指南](https://github.com/krea-ai/krea-2/blob/main/docs/prompting.md) · [技术报告](https://www.krea.ai/blog/krea-2-technical-report)
- **A/B 4，步数。** 8 ↔ 12 步，固定 euler/simple、CFG 1 和原生 shift。只在同一量化和前三组里最难的两个提示上测，记录结构错误有没有减少、细节是否过锐、每张多花多久。8 步有蒸馏和模板依据，12 步属于社区实验，收益由配对图决定。〔官方有数字；社区有示例，缺统一增益〕 [Krea 官方推荐](https://github.com/krea-ai/krea-2#turbo-oss_turbo) · [社区 12 步示例](https://www.reddit.com/r/StableDiffusion/comments/1umslj8/krea_2_is_surprisingly_good_gothic_inspired_scenes/)

