# Krea 2 LoRA 训练社区调研与 16 GB 显存（RTX 5080 Laptop / Windows）实操指南

> **调研日期**：2026-11-29  
> **目标硬件**：RTX 5080 Laptop（16 GB VRAM，Blackwell 架构）、Windows  
> **目标用途**：原创二次元角色 LoRA（约 30 张训练图）与风格 LoRA  
> **架构基线**：Krea 2（12B 单流 MMDiT，28 个主 Block，GQA 48Q/12KV；文本编码器 `Qwen3-VL-4B-Instruct`；VAE `Qwen-Image VAE`，f8 / 16 通道）。原生未压缩显存占用：DiT ~24.5 GB + 文本编码器 ~8.3 GB + VAE ~1.1 GB。  
> **来源标注规范**：每条结论均标注 `[来源类型 | 数字/图证]`，类型分为 `官方` / `作者实测` / `社区个人` / `营销转述`。对于部分经由检索摘要获取、未能展开精确帖子路径的 Reddit/Civitai/note.com 讨论，标注平台与检索主题而不编造路径。

---

## 1. 训练工具支持与 16 GB 显存可行性

### 1.1 已支持 Krea 2 的训练工具与版本/提交

| 工具 | 支持状态与版本/提交号 | 架构/特性支持 | 16 GB 可行性 | 来源与证据 |
| :--- | :--- | :--- | :--- | :--- |
| **kohya-ss/musubi-tuner** | 已原生支持：初始提交 `57c0301`（*Add Krea 2 (K2) image model support*）；后续 PR `#1008`/`#1024`/`#1025` 增加 `--convrot_int8`；PR `#1103` 增加 `--turbo_lora` 采样支持 | 完整支持离线潜变量/文本缓存、`--fp8_base --fp8_scaled`、`--convrot_int8`、`--blocks_to_swap`（最高 26）、`--gradient_checkpointing_cpu_offload`、`--timestep_sampling krea2_shift`；默认覆盖全部 264 个 Linear 层 | **高度可行**（社区已有 12 GB / 16 GB 实测） | https://github.com/kohya-ss/musubi-tuner/blob/main/docs/krea2.md (`官方` \| 有代码/参数文档)；PR #1008/#1103 (`作者实测` \| 有代码提交) |
| **ostris/ai-toolkit** | 已原生支持（`arch: "krea2"`，模块 `krea2.py`） | 支持 Raw/Turbo 训练、`ostris/krea2_turbo_training_adapter`、`qfloat8`/`convrot8` 量化、`low_vram`、`layer_offloading`、`cache_latents_to_disk`、`unload_text_encoder`、参考图编辑训练（`model_kwargs.edit: true`） | **可行但有坑**（16 GB 需量化+卸载，但曾存在 `layer_offloading`+`qfloat8` 零权重 Bug #925） | https://github.com/ostris/ai-toolkit (`官方` \| 有代码与 issue)；https://github.com/ostris/ai-toolkit/issues (`社区个人` \| 有报错日志与复现数据) |
| **Nerogar/OneTrainer** | 已原生支持：Issue `#1562`，PR `#1568`（*New Model: Krea 2*，2026 年 7 月初合并），后续 PR `#1764`（override transformer） | 支持 `Krea-2-Raw` LoRA 微调，内置 16 GB 显存的 layer offloading 社区预设 | **可行**（社区有 16 GB 预设，但需 32–64 GB 系统内存） | https://github.com/Nerogar/OneTrainer (`官方` \| PR #1568/#1764) |
| **huggingface/diffusers** | 已支持推理管道 `Krea2Pipeline`（PR `#14056` *Modular pipeline: Krea 2*）及 LoRA 训练分支/脚本（PR `#14046` `krea2-lora`） | 标准 DreamBooth-LoRA 训练；托管 Space `multimodalart/krea2-lora-trainer` 基于此构建 | 偏重云端/大显存，本地 16 GB 省显存生态不如 musubi-tuner 完善 | https://github.com/huggingface/diffusers (`官方` \| PR #14056/#14046)；https://huggingface.co/spaces/multimodalart/krea2-lora-trainer (`作者实测` \| 有可运行 Space) |
| **SimpleTuner** | 已原生支持（`Krea2` 架构，里程碑 M14 / ADR-0004） | 支持 `krea/Krea-2-Raw` LoRA / LoKR 训练与多 caption | 需配合量化与 offload，社区 16 GB Windows 实测较少 | https://github.com/bghira/SimpleTuner (`官方` \| 有架构文档) |
| **社区低显存打包/衍生工具** | `AcademiaSD/AcademiaSD_LoRAlab-Krea2`（已整合进 LoRAlab Trainer Studio）；`shootthesound/Fizgig` | 面向 Windows 低显存用户的 GUI/脚本封装，支持 4-bit/NF4 优化 | **可行**，但上游迭代快，曾出现 caption 阶段显存计算卡死 Bug | https://github.com/AcademiaSD/AcademiaSD_LoRAlab-Krea2 (`社区个人` \| 有仓库与脚本)；https://github.com/shootthesound/Fizgig (`社区个人` \| 有 issue 记录) |

### 1.2 16 GB 显存必需的省显存选项

原生加载 `Krea-2-Raw`（~24.5 GB）+ `Qwen3-VL-4B`（~8.3 GB）+ `Qwen-Image VAE`（~1.1 GB）合计超过 33 GB，16 GB 显存必须同时启用以下四类优化（来源：https://github.com/kohya-ss/musubi-tuner/blob/main/docs/krea2.md `官方` \| 有参数说明；Civitai *How to Train a Krea 2 LoRA on a 12GB GPU* `社区个人` \| 有显存数字）：

1. **离线预缓存文本编码器与潜变量（最关键）**：
   - `musubi-tuner` 通过 `krea2_cache_latents.py` 和 `krea2_cache_text_encoder_outputs.py` 将 VAE 和 Qwen3-VL-4B 输出缓存为 `.npz`，训练主循环中**完全不加载文本编码器与 VAE**，直接省下 ~9.4 GB 显存（`官方` \| 有脚本说明）。
   - `ai-toolkit` 需开启 `cache_latents_to_disk: true`、`cache_text_embeddings: true`；若训练中不做在线预览，开启 `disable_sampling: true` + `unload_text_encoder: true` 彻底释放 TE（`社区个人` \| Reddit/GitHub 配置实测）。
2. **底模 8-bit 量化**：
   - `musubi-tuner`：**必须同时传 `--fp8_base --fp8_scaled`**。官方明确禁止单独使用 `--fp8_base`，因为未缩放 FP8 会将归一化层转为 FP8 导致模型崩坏；FP8 仅作用于 28 个主 DiT Block，text-fusion transformer 保持 `bf16`（https://github.com/kohya-ss/musubi-tuner/blob/main/docs/krea2.md `官方` \| 无图证、有代码强制校验）。
   - 备选 `--convrot_int8`（PR #1008）：同样将权重显存减半，基于 ConvRot Hadamard 旋转平滑激活离群值，但依赖 Triton 融合核（主要用于无原生 FP8 硬件的 RTX 30 系；RTX 5080 原生支持 FP8，且 Windows 下 Triton 容易回退慢路径，**5080 优先 `--fp8_base --fp8_scaled`**）（https://github.com/kohya-ss/musubi-tuner `作者实测` \| PR #1008 说明）。
   - `ai-toolkit`：`quantize: true`、`qtype: "qfloat8"`（或 `convrot8`），以及 `quantize_te: true`、`qtype_te: "qfloat8"`。
3. **梯度检查点（Gradient Checkpointing）**：
   - 必开 `--gradient_checkpointing`（`musubi-tuner` 可追加 `--gradient_checkpointing_cpu_offload` 进一步压显存）。
4. **块交换 / 层卸载（Block Swap / Layer Offloading）+ 充足系统内存**：
   - `musubi-tuner`：`--blocks_to_swap N`（上限 `26`，即 28 个主块减 2）。12 GB 显卡社区常用 `16–20`；16 GB 显卡通常仅需 `6–12` 即可留足余量（`官方` + `社区个人` \| 有 12 GB/16 GB 参数实测）。还可搭配 `--block_swap_h2d_only` 与 `--block_swap_ring_size 2` 减少冗余传输（Civitai 12 GB 指南 `社区个人` \| 有命令参数）。
   - `ai-toolkit`：`low_vram: true` + `layer_offloading: true`（`layer_offloading_transformer_percent: 0.1–0.5`）。
   - **系统内存硬前提**：社区一致指出开启块交换/层卸载后需 **32 GB–64 GB 系统内存**，否则会触发 RAM OOM 或严重卡顿（Reddit `r/StableDiffusion` `社区个人` \| 有多贴实测）。

---

## 2.「在 Raw 上训、在 Turbo 上用」vs 直接在 Turbo 上训，以及 `krea2_turbo_lora_rank_64` 的真实作用

### 2.1「在 Raw 上训、在 Turbo 上用」是否成立？

- **官方立场**：**明确推荐**。Krea 官方仓库（https://github.com/krea-ai/krea-2 `官方`）、HuggingFace 模型卡（https://huggingface.co/krea/Krea-2-Raw `官方`）及技术报告（https://www.krea.ai/blog/krea-2-technical-report `官方`）均说明：`Krea-2-Raw`（`oss_raw`，无蒸馏，支持 CFG，默认 52 步 CFG 3.5）保留了完整潜空间可塑性，专用于微调与 LoRA 训练；在 Raw 上训出的 LoRA 可直接加载到 8 步无 CFG 蒸馏版 `Krea-2-Turbo`（`oss_turbo`）上推理（无官方量化对比表，属官方架构声明）。
- **社区实测效果与局限（存在分歧）**：
  - **正向反馈**：多数社区教程（`musubi-tuner` 文档、`abide1622/ldc-workflow-krea2-lora`、Civitai 12 GB 指南、note.com 角色 LoRA 指南）均采用 Raw 训练 + Turbo 推理，确认角色与风格可正常迁移并在 8 步内出图（`社区个人` \| 有成品案例）。
  - **负向/细节问题**：部分 Reddit `r/StableDiffusion` 与 GitHub 用户实测指出，Raw 训出的 LoRA 直接套在独立 `Krea-2-Turbo` 上时，偶尔会出现**边缘噪点、过度锐化（"crunchiness"，尤其在头发和反光材质处）、高光过曝或构图轻度变形**；且独立 Turbo 本身会丢失部分皮肤/物体微纹理、多样性低于 Raw（`社区个人` \| Reddit 对比讨论，部分贴含同种子对比图）。

### 2.2 直接在 Turbo 上训的做法与问题

- **直接裸训 Turbo 的问题**：`Krea-2-Turbo` 是 8 步强蒸馏模型，直接在其上做 LoRA 训练会导致**步数蒸馏结构迅速崩坏**，产生严重伪影与不可预测的画质退化（https://huggingface.co/ostris/krea2_turbo_training_adapter `作者实测` \| 有技术说明）。
- **De-distill / 辅助 LoRA 解法**：Ostris 发布了 `ostris/krea2_turbo_training_adapter`（文件 `krea2_turbo_training_adapter_v1.safetensors`，约 229 MB）。
  - **原理**：Ostris 用 `Krea-2-Turbo` 生成数千张多分辨率/多画幅图像，以极低学习率（`1e-5`）训出一个"去蒸馏"辅助 LoRA。训练时将其作为 assistant adapter 挂载，由它吸收蒸馏破坏的梯度，你的目标 LoRA 只学习角色/风格；**推理时卸载该 adapter**，目标 LoRA 即可在 Turbo 8 步下工作（https://huggingface.co/ostris/krea2_turbo_training_adapter `作者实测` \| 有文件大小与方法说明）。
  - **局限**：Ostris 明确说明这只是**延缓蒸馏崩坏的 hack**，**仅适合短训（角色/风格/概念）**；训练步数过长时，卸载 adapter 后仍会出现伪影（`作者实测`）。

### 2.3 仓库里的 `krea2_turbo_lora_rank_64` 与此是否有关？

- **结论：无关（两者用途完全相反，切勿混淆）**。
- `krea2_turbo_lora_rank_64_bf16.safetensors` 位于 **`Comfy-Org/Krea-2`**（https://huggingface.co/Comfy-Org/Krea-2 `官方/打包方` \| 有权重文件），它是**面向推理的 Turbo 加速蒸馏 LoRA**（社区亦有 rank 64/128/256 提取版本），**不是**训练用的 de-distill adapter。
- **实际用法**：
  1. **替代独立 Turbo 推理**：加载 `Krea-2-Raw` 底模 + `krea2_turbo_lora_rank_64`（社区推荐权重 **`0.60–0.75`**，12–16 步，Euler + beta/beta57 调度器，低 CFG 如 1.5）。社区 Reddit 对比认为「Raw + 0.6–0.75 强度 Turbo LoRA + 你的角色/风格 LoRA」比直接套独立 Turbo **保留了更多微纹理、更好表情细节，且多 LoRA 叠加时更不容易崩图**；权重拉到 `1.0` 则更接近独立 Turbo 且文字渲染更稳（`社区个人` \| Reddit `r/StableDiffusion` / `r/comfyui` 同种子对比实测）。
  2. **训练期间加速预览采样**：`musubi-tuner` PR `#1103` 新增 `--turbo_lora` 参数，允许在训 Raw 时挂载该 Turbo LoRA 以较少步数快速出预览图（不参与梯度更新）（https://github.com/kohya-ss/musubi-tuner `作者实测` \| PR #1103）。

---

## 3. 具体超参汇总与依据

| 超参 | 社区主流取值 | 差异与依据 | 来源与证据 |
| :--- | :--- | :--- | :--- |
| **Rank / Alpha** | 推荐 **`32 / 32`**；轻量或简单概念可用 `16 / 16` | `musubi-tuner` 官方文档默认 rank/alpha 均为 `32`（覆盖全部 264 个 Linear 层）；社区实测 rank 16 对复杂角色/画风仅能捕捉约 60% 特征，rank 32 在面部与二次元线条还原上明显更好；保持 `alpha = rank` 避免缩放异常 | https://github.com/kohya-ss/musubi-tuner/blob/main/docs/krea2.md (`官方`)；rkrra.com 指南 (`社区个人` \| 有参数说明)；`abide1622/ldc-workflow-krea2-lora` (`社区个人` \| 用 rank 16) |
| **学习率（LR）** | **`1e-4`**（稳健首选）~ **`2e-4`**（收敛更快） | `musubi-tuner` 官方示例与 `ai-toolkit` 常见模板均为 `1e-4`；部分动漫角色教程用 `2e-4`（`adamw8bit`）；若用自适应优化器 `Prodigy` 则设 `1.0` | `musubi-tuner` docs (`官方`)；`ai-toolkit` 社区 YAML (`社区个人`)；Reddit `r/StableDiffusion` (`社区个人`) |
| **优化器** | **`adamw8bit`**（绝对主流）；次选 `automagic3`、`Prodigy` | `adamw8bit` 省显存且最稳，在 `musubi-tuner` 与 `ai-toolkit` 中均为默认推荐 | `musubi-tuner` docs (`官方`)；Reddit (`社区个人`) |
| **步数 / Epoch** | 角色：**1,500–3,000 步**（30 张图约 50–100 epoch；部分 1,100–1,750 步已出效果）；风格：**2,000–3,000 步** | Krea 2 容易在 3,000+ 步过拟合面部或背景；建议每 250 步（或每 5–10 epoch）保存 checkpoint 盲挑，不要迷信 loss 曲线 | Reddit `r/StableDiffusion` (`社区个人` \| 有 1,100/1,750/2,500/3,000 步实测)；comfyui-wiki.com (`营销转述`) |
| **分辨率与分桶** | 推荐 **`1024×1024`**（开启 `enable_bucket = true`）或 `[512, 1024]`；12 GB 显存才降到 `768` | **存在分歧**：部分社区教程强调 Krea 2 预训练于 256/512/1024，避开 `768` 以免浪费步数；但 `ai-toolkit` 常用示例仍写 `[512, 768, 1024]`，12 GB 教程为了不 OOM 用 768。16 GB 显卡可直接用 `1024` 分桶 | rkrra.com (`社区个人`) vs `ai-toolkit` 社区配置 (`社区个人`) vs 12 GB Reddit 贴 (`社区个人`) |
| **Timestep 采样 / Shift** | `musubi-tuner`：首选 **`--timestep_sampling krea2_shift`**（多分辨率分桶动态适配）；固定 1024px 可用 `--timestep_sampling shift --weighting_scheme none --discrete_flow_shift 2.5` | 官方文档明确说明 Krea 2 的原生推理 time-shift 随分辨率变化（256px 约 `1.6`、1024px 为 `2.5`、1280px 约 `3.2`），`krea2_shift` 按样本分辨率动态计算；`ai-toolkit` 使用 `noise_scheduler: "flowmatch"` | https://github.com/kohya-ss/musubi-tuner/blob/main/docs/krea2.md (`官方` \| 有精确公式/数值) |
| **Batch Size** | **`1`**（`gradient_accumulation = 1`） | 12–24 GB 显存全部采用 `batch_size = 1`；小数据集（30 张）下 `batch_size = 1` 更新更细且最省显存 | `musubi-tuner` docs (`官方`)；`ai-toolkit` (`社区个人`) |
| **Caption 写法** | **触发词置首 + 自然语言描述 + 角色 LoRA 省略固定外貌**；`caption_dropout_rate: 0.05` | Krea 2 采用 Qwen3-VL-4B，极度偏好**自然语言完整句子**而非 Danbooru 逗号 tag 堆砌。<br>**核心原则（角色）**：「未写进 caption 的特征会绑定到触发词」。因此**不要写**固定脸型、发色、瞳色、固有发型；**必须写**姿势、景别、表情、服装、光影、背景，以解耦可变元素。可用 Qwen-VL / Gemini 辅助打标后人工删去固定外貌词。<br>**风格 LoRA**：详细描述画面主体、构图、场景，不写"high quality"等空洞质量词，不把特定人脸绑进风格词 | Reddit `r/StableDiffusion` (`社区个人` \| 多篇角色/风格打标指南)；note.com (`社区个人`) |

---

## 4. 角色一致性与风格 LoRA：推荐数据量与成功案例

### 4.1 推荐数据量对比

| 类型 | 推荐数据量 | 数据集构建要点 | 来源与证据 |
| :--- | :--- | :--- | :--- |
| **原创二次元角色 LoRA** | **30 张已足够**（社区常见区间 **30–80 张**） | 质量远胜数量。30 张干净、无重度滤镜、景别均衡（特写脸部 + 半身 + 全身）、多角度/多表情/多服装/多背景的图即可获得高一致性；切忌大量同构图/同衣服重复图导致过拟合 | Reddit `r/StableDiffusion` 角色实测贴 (`社区个人` \| 明确提到 30 张精选图优于 80 张重复图) |
| **风格 LoRA** | **100–200+ 张**（画风高度统一的小众手绘/扁平风可缩至 40–60 张，但泛化性略低） | 主体多样性要大（不同人物、景物、构图），避免同一张脸反复出现导致风格 LoRA 顺带锁脸；步数控制在 2,000–3,000 步 | Reddit `r/StableDiffusion` 风格实测贴 (`社区个人` \| 有数据量与步数经验) |

### 4.2 社区成功案例与参考仓库

1. **官方/托管训练参考**：`multimodalart/krea2-lora-trainer`（https://huggingface.co/spaces/multimodalart/krea2-lora-trainer `作者实测` \| 可直接查看基于 diffusers PR #14046 的训练流程与参数）。
2. **标准 Raw→Turbo 配方仓库**：`abide1622/ldc-workflow-krea2-lora`（https://huggingface.co/abide1622/ldc-workflow-krea2-lora `社区个人` \| 含版本化 `ai-toolkit` YAML 配方，展示 Raw 训完迁 Turbo）。
3. **日文低显存角色 LoRA 完整实操**：note.com 教程 *「[VRAM 12GB] Krea 2 キャラクター LoRA 作成完全ガイド (musubi-tuner)」*（`社区个人` \| 含完整 `musubi-tuner` 缓存/训练命令与角色生成图证；检索摘要确认存在，未直接打开全文 URL）。
4. **Civitai 风格与复古二次元 LoRA**：Civitai Krea 2 模型区（https://civitai.com/models `社区个人` \| 含大量带图证成品，如 90 年代复古动漫风 *Slayers* / *Sailor Moon* 风格、水彩插画风 *Ida Rentoul Outhwaite*、扁平卡通 *flat-toon*、手绘 *friendly sketch* 等，社区验证这些风格 LoRA 可干净叠加）。
5. **HuggingFace 社区功能/风格 LoRA**：社区发布了精准网格 Pixel Art LoRA、写实增强 LoRA 及 `krea2_identity_edit` 身份编辑框架（https://huggingface.co `社区个人` \| 有模型权重与样例图）。

---

## 5. 训练耗时与显存数字（按具体显卡）

| 显卡与显存 | 工具与省显存配置 | 分辨率 | 峰值显存 | 单步速度 | 总耗时与步数 | 来源与证据 |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **RTX 5080 / RTX Pro 4500（16 GB）** | 4-bit/FP8 底模 + 梯度检查点 + 离线缓存 / 轻度 offload | `1024×1024` | **~15.2 GB / 16 GB** | **~3.4–7.8 s/it** | 1,100 步约 **67 分钟**；常规数据集（约 1,500–2,000 步）约 **1.5–2 小时** | Reddit `r/StableDiffusion` (`社区个人` \| 有 15.2 GB、67 min/1100 steps 数字)；note.com (`社区个人` \| 报告 RTX 5080 约 1.5–2 小时) |
| **RTX 3060 / 4070 / 5070（12 GB）** | `musubi-tuner` `--fp8_base --fp8_scaled` + `--blocks_to_swap 16–20` + 32–64 GB 内存 | `768px` 或优化 `1024px` | <12 GB | 调优后 ~7–10 s/it；未调优/重卸载 **22–25+ s/it** | 3,000 步约 **8–19 小时** | Reddit `r/StableDiffusion` & HuggingFace 社区实测 (`社区个人` \| 有 s/it 与小时数)；Civitai 12 GB 指南 (`社区个人`) |
| **RTX 3090 / 4090（24 GB）** | `ai-toolkit` `qfloat8` + `low_vram`；不开 layer offloading 仍可能首步 OOM，开 **5%–10%** layer offloading 或 TE offload 后顺畅 | `1024×1024` | ~20–23 GB | 快于 16 GB（无大比例块交换） | — | `ostris/ai-toolkit` GitHub issues & Reddit (`社区个人` \| 有 5%–10% offloading 实测) |

> **本机 RTX 5080 Laptop（16 GB）换算提示**：移动端 RTX 5080 Laptop 的核心规模、显存位宽与持续功耗上限（通常 120–175 W）低于桌面版 RTX 5080（360 W），但显存容量同为 16 GB。因此显存占用曲线应与桌面 16 GB 高度一致，而单步速度预计比桌面 5080 慢约 20%–40%（估算 ~5–10 s/it，2,000 步约 2.5–5 小时，视块交换数量与散热而定）。

---

## 6. 已知坑（避坑清单）

1. **`ai-toolkit`「零权重 / 死 LoRA」Bug（高危）**：
   - 在 `ostris/ai-toolkit` 中，组合使用 `bf16` + `gradient_checkpointing` + `layer_offloading` + `qfloat8`/`int8` 量化时，曾出现 `lora_B` 梯度为 `NaN` 或全零（$\|\Delta W\|_F = 0$），训练正常跑完但导出的 `.safetensors` 推理时拉到权重 2.0 也**完全无效**（https://github.com/ostris/ai-toolkit/issues Issue `#925` `社区个人` \| 有明确复现报告）。
   - **规避**：16 GB 显存优先改用 **`musubi-tuner`**；若坚持用 `ai-toolkit`，务必在 250 步时先检查权重范数或出样图验证。
2. **`musubi-tuner` 单独开启 `--fp8_base` 报错/崩模**：
   - 必须写 `--fp8_base --fp8_scaled`，不可省略 `--fp8_scaled`（https://github.com/kohya-ss/musubi-tuner/blob/main/docs/krea2.md `官方`）。
3. **Windows 16 GB 显存溢出触发共享内存回退（Sysmem Fallback）**：
   - NVIDIA Windows 驱动默认在显存逼近 16 GB 时静默把张量溢写到系统内存，**不会直接 OOM 报错**，而是训练中途单步时间突然暴涨 5–10 倍（`ostris/ai-toolkit` Issue `#990` 模式，RTX 5080 16 GB 用户高频踩坑，`社区个人`）。
   - **规避**：在 NVIDIA 控制面板为 Python 关闭「CUDA - 系统内存回退策略（Sysmem Fallback Policy → Prefer No Sysmem Fallback）」，宁可立刻 OOM 调大 `--blocks_to_swap`，也不要白白慢跑一整晚。
4. **`ai-toolkit` 上游更新回归 & GQA 性能坑**：
   - Issue `#1037` 报告部分提交更新后 Krea 2 训练突然出纯噪声/黑图；Issue `#1120` 指出 Krea 2 的 GQA（48 Q / 12 KV）在特定 padding mask 下会让 SDPA 退化为 MATH 后端（ROCm 上慢 1.8x；NVIDIA 上也需确保 `--sdpa` / PyTorch 2.8+ CUDA 12.8 正常走 Flash/Efficient Attention）（https://github.com/ostris/ai-toolkit/issues `社区个人`）。
5. **PyTorch 新版本显存回归 & Windows 下 `--convrot_int8` 陷阱**：
   - 社区反馈部分 PyTorch 次版本更新会导致显存分配变大（`ostris/ai-toolkit` issues `社区个人`）。
   - `musubi-tuner` 的 `--convrot_int8` 依赖 Triton 融合核，Windows 下若未装好匹配的 `triton-windows` 会静默退回慢路径；RTX 5080 具备原生 FP8 硬件，直接用 `--fp8_base --fp8_scaled` 更稳更快。
6. **Loss 曲线误导（看似过拟合实则欠拟合）**：
   - Reddit 多名用户报告 Krea 2 角色训练在 1,000–1,500 步时 loss 曲线就出现上升，但实测 checkpoint 仍明显欠拟合，直到 2,000–3,000 步面部才收敛（`社区个人`）。**务必按固定间隔保存权重并用相同种子肉眼对比，不要单看 loss 停训**。
7. **Raw→Turbo 推理噪点 / 锐化过度**：
   - Raw 训出的 LoRA 若直接挂到独立 Turbo 上出现发丝噪点或塑料感，优先改用 **`Krea-2-Raw` + `krea2_turbo_lora_rank_64`（权重 0.6–0.75，12–16 步）+ 你的 LoRA**，或适当下调 LoRA 权重至 0.7–0.85（`社区个人`）。
8. **在线预览/自动打标显存冲突卡死**：
   - 在 16 GB 显存上同时开在线采样预览，重新加载 Qwen3-VL-4B（8.3 GB）极易 OOM 或像 Fizgig 一样无限挂起（`社区个人`）。**首次训练强烈建议关闭训练中在线采样**，训完后在 ComfyUI 中批量跑 checkpoint 对比。

---

## 7. 社区主要矛盾与分歧汇总

| 分歧点 | 观点 A | 观点 B | 我们的判断 |
| :--- | :--- | :--- | :--- |
| **Raw→Turbo 迁移效果** | 官方及多数教程称 Raw 训完无缝迁 Turbo（`官方`/`社区个人`） | 部分 Reddit/GitHub 用户实测在独立 Turbo 上出现噪点、边缘过锐（crunchiness）和微纹理损失（`社区个人`） | 迁移"可用"，但对画质敏感时「Raw + `krea2_turbo_lora_rank_64`（0.6–0.75）」是更稳的推理方案；不必为 Turbo 放弃在 Raw 上训练 |
| **分桶是否包含 `768`** | rkrra.com 指出 Krea 2 预训练于 256/512/1024，用 768 浪费步数（`社区个人`） | `ai-toolkit` 常见 YAML 用 `[512, 768, 1024]`；12 GB 教程因显存被迫用 768（`社区个人`） | 16 GB 显存下直接用 **`1024×1024`（开启 bucket）**，既符合原生分布又避开 768 争议 |
| **Rank 选 16 还是 32** | `abide1622` 配方用 rank 16（`社区个人`） | `musubi-tuner` 官方默认 32，rkrra.com 实测 16 仅抓 60% 特征（`官方`/`社区个人`） | 30 张原创二次元角色与风格均优先 **`32 / 32`**，显存增量极小但表现力显著更稳 |
| **角色数据集规模** | 30 张高质量、多景别无滤镜图已足够且不易过拟合（`社区个人`） | 部分 Reddit 教程建议 40–80 张（`社区个人`） | 你现有的 **30 张**完全在甜蜜点内，重点放在清洗构图重复度与规范自然语言打标 |
| **16 GB Windows 首选工具** | `ai-toolkit` 有 Web UI、上手快、支持 Turbo training adapter | `musubi-tuner` 离线缓存彻底释放 9.4 GB、block swap 粒度精细、无 #925 零权重 Bug | **首次训练首选 `musubi-tuner`**，稳定性和 16 GB 显存可控度最高 |

---

## 8. 本机 16 GB（RTX 5080 Laptop / Windows）首次训练建议配置

### 8.1 总体路线选择

- **训练工具**：`kohya-ss/musubi-tuner`（最新 `main` 分支，确认包含 `57c0301` 及之后修复） **`[有实测支撑]`** —— 彻底离线缓存 VAE 与 Qwen3-VL-4B，规避 `ai-toolkit` 的 `#925` 零权重 Bug 与在线加载 OOM。
- **底模**：`krea/Krea-2-Raw`（`krea2_raw_bf16.safetensors`） **`[有实测支撑]`** —— 官方及社区共识，泛化与画质上限最高；训完后在 ComfyUI 中分别用 `Krea-2-Turbo`（8 步）和 `Krea-2-Raw + krea2_turbo_lora_rank_64 (0.65, 12–16 步)` 双路线验收。
- **前置环境检查（Windows / Blackwell）**：
  - 确认系统内存 ≥32 GB（建议关闭浏览器等占内存软件） **`[有实测支撑]`**。
  - 在 NVIDIA 控制面板关闭 Python 的「系统内存回退策略（Prefer No Sysmem Fallback）」 **`[有实测支撑]`**。
  - 使用支持 Blackwell（`sm_120`）的 PyTorch CUDA 12.8+ 环境 **`[推测/经验外推]`**（基于 RTX 50 系通用要求，非 Krea 2 文档特有）。
  - 笔记本插电切「高性能/野兽模式」并垫高散热，防止 2–4 小时持续满载触发 GPU 降频 **`[推测/经验外推]`**。

### 8.2 数据集与打标配置（`dataset.toml`）

```toml
[general]
resolution = [1024, 1024]
caption_extension = ".txt"
batch_size = 1
enable_bucket = true
bucket_no_upscale = false

[[datasets]]
image_directory = "path/to/your/images"
cache_directory = "path/to/your/cache"
num_repeats = 1
```

**打标规范**：
- **原创二次元角色（~30 张）**：每张 `.txt` 以唯一无歧义触发词开头（例如 `k2char_xxx,`），后接 **1–3 句自然语言** 描述姿势、景别、表情、服装、光影和背景；**刻意省略**角色的固有发型、发色、瞳色、脸型和标志性身体特征，让模型将其绑定到触发词 **`[有实测支撑]`**。
- **风格 LoRA（建议 60–150+ 张；若仅做小规模试水 30–50 张也可，但需缩短总步数防锁人物）**：触发词开头（例如 `k2style_xxx style,`），详细用自然语言描述画面里的主体、构图、服饰、场景，不写画风形容词和"masterpiece/high quality" **`[有实测支撑]`**。

### 8.3 离线预缓存命令（先跑这两步，释放 ~9.4 GB 显存）

```powershell
# 1. 缓存潜变量（Qwen-Image VAE）
python src/musubi_tuner/krea2_cache_latents.py `
  --dataset_config dataset.toml `
  --vae path/to/qwen_image_vae.safetensors

# 2. 缓存文本编码器输出（Qwen3-VL-4B-Instruct）
python src/musubi_tuner/krea2_cache_text_encoder_outputs.py `
  --dataset_config dataset.toml `
  --text_encoder path/to/qwen3_vl_4b_bf16.safetensors `
  --batch_size 1
```
*(依据：`musubi-tuner` 官方 `docs/krea2.md` 标准流程 **`[有实测支撑]`**)*

### 8.4 训练启动命令（原创二次元角色 30 张图基准）

```powershell
accelerate launch --num_cpu_threads_per_process 1 --mixed_precision bf16 `
  src/musubi_tuner/krea2_train_network.py `
  --dit path/to/krea2_raw_bf16.safetensors `
  --dataset_config dataset.toml `
  --sdpa --mixed_precision bf16 `
  --fp8_base --fp8_scaled `
  --blocks_to_swap 10 `
  --gradient_checkpointing `
  --timestep_sampling krea2_shift --weighting_scheme none `
  --optimizer_type adamw8bit --learning_rate 1e-4 `
  --lr_scheduler cosine_with_min_lr --lr_warmup_steps 100 `
  --network_module networks.lora_krea2 --network_dim 32 --network_alpha 32 `
  --caption_dropout_rate 0.05 `
  --max_train_epochs 80 --save_every_n_epochs 10 `
  --max_data_loader_n_workers 2 --persistent_data_loader_workers `
  --output_dir output/k2_char_v1 --output_name k2_char_v1
```

### 8.5 每项参数依据与「实测 vs 推测」标注

| 参数 | 建议值 | 依据 | 支撑级别 |
| :--- | :--- | :--- | :--- |
| `--fp8_base --fp8_scaled` | 必选成对开启 | `musubi-tuner` 官方强制要求成对使用以保护归一化层，且 RTX 5080 原生支持 FP8，避免 Windows 下 `--convrot_int8` 的 Triton 兼容风险 | **`[有实测支撑]`** |
| `--blocks_to_swap 10` | 首次给 `10`（上限 `26`） | 12 GB 显卡需 `16–20`；16 GB 桌面 5080 在轻卸载下峰值 15.2 GB。给 `10` 先确保 Windows 桌面合成器（DWM 占 ~0.8–1.2 GB）叠加后绝不触发 OOM；跑通后若显存富余可降到 `6–8` 提速，若 OOM 则升至 `14–16` | **`[推测/经验外推]`**（基于 12 GB 实测 16–20 与 16 GB 峰值 15.2 GB 外推） |
| `--gradient_checkpointing` | 开启 | 16 GB 显存 1024px 训练标配；若仍 OOM 可再追加 `--gradient_checkpointing_cpu_offload` | **`[有实测支撑]`** |
| `--timestep_sampling krea2_shift` | `krea2_shift` | `musubi-tuner` 官方专为 Krea 2 实现的分辨率感知 shift（自动在 256px 1.6 ~ 1024px 2.5 ~ 1280px 3.2 间适配），优于固定 `2.5` | **`[有实测支撑]`** |
| `--network_dim 32 --network_alpha 32` | `32 / 32` | 官方默认且社区实测对角色/二次元线条显著优于 rank 16 | **`[有实测支撑]`** |
| `--optimizer_type adamw8bit` + `--learning_rate 1e-4` | `adamw8bit` / `1e-4` | 官方示例与社区最稳基线；若 2,400 步后仍偏弱，第二轮再尝试 `1.5e-4`–`2e-4` | **`[有实测支撑]`** |
| `--lr_scheduler cosine_with_min_lr --lr_warmup_steps 100` | 余弦退火 + 100 步热身 | 防止 30 张小数据集初期大梯度震荡，中后期平稳收敛 | **`[推测/经验外推]`**（通用扩散 LoRA 经验；Krea 2 官方示例未强制指定调度器） |
| `--caption_dropout_rate 0.05` | `0.05` | `ai-toolkit` 社区标准配置，增强触发词与视觉特征绑定 | **`[有实测支撑]`** |
| `--max_train_epochs 80 --save_every_n_epochs 10` | 30 张图 = 2,400 步，每 300 步存盘（共 8 个档） | 覆盖社区 1,100–2,400 步甜蜜区间；不看 loss，训完用 ComfyUI 同种子横评 epoch 40/50/60/70/80 | **`[有实测支撑]`**（步数区间有实测；30 张×80 epoch 的具体切分为基于步数的换算） |
| **风格 LoRA 调整项** | 数据集 ≥100 张时改 `--max_train_epochs 25`（总步数 ~2,500 步），每 5 epoch 存盘；`--learning_rate 1e-4` | 风格 LoRA 需要更多样化的主体、总步数控制在 2,000–3,000 步防止过拟合人脸 | **`[有实测支撑]`** |
| **关闭训练期在线采样** | 不传 `--sample_prompts` | 避免 16 GB 显存在采样时二次加载 Qwen3-VL 触发 OOM/卡死；若确实需要，后续再通过 PR `#1103` 的 `--turbo_lora` 单独测试 | **`[推测/经验外推]`**（基于 16 GB 显存预算与 Fizgig/ai-toolkit 采样卡死案例） |

---

## 附录：安全检查

本次调研所检索的网页摘要、GitHub 文档/Issue、HuggingFace 模型卡与社区讨论中，**未发现**针对 AI Agent 的提示词注入或可疑指令。
