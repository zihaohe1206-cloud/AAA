# Krea 2 本地跑通、调参与 LoRA（2026-11-29）

用户 11 月 29 日晚要求：现在下载 Krea 2；LoRA 等优化先调研社区做法再动手；下好后跑通并多家协作优化。外部评价见 [image-gen RESULT](../image-gen/RESULT.md) 末节。

## 结论（目前）

- **跑通**：ComfyUI v0.45 原生支持（`CLIPLoader type=krea2`），用官方模板设置：8 步、CFG 1、euler/simple、1024²、负面条件置零。RTX 5080 Laptop 16 GB 上，FP8 Scaled 热跑中位 **11.6 秒/张**（48 张），NVFP4 约 11 秒（冒烟 12 s，冷启动 FP8 23 s）。Z-Image Turbo nvfp4 是 3.6 秒，Krea 2 慢约 3 倍。
- **Krea 2 胜过现用的 Z-Image**：同一扩写提示词、同种子 16 对，三评委多数票 **14 : 2**（agy 15:1、Claude 13:3、Codex 7:9）。Codex 是唯一反对者，理由集中在动作细节（补网的手、风筝是否在空中）。
- **中文招牌写对了**：P5「山海茶馆」FP8 两张横匾（按传统从右往左）和原句那张竖牌都对，本机亲眼核对（`out/p5_check.jpg`，未提交）；NVFP4 那张「海」字变形。外部资料此前没有任何中文测评。
- **用 FP8 Scaled，不用 NVFP4**：多数票 11 : 3（2 对无多数），与社区 LPIPS 对 BF16 的差距一致（FP8 Scaled 0.094，NVFP4 0.205，见 [调研](research/infer-codex.md)）。
- **Krea 2 不需要 agent 先扩写**：扩写对原句多数票 7 : 9。Z-Image 上同样的扩写是 14:2 大胜。可能原因：Krea 2 的编码器自带一段要求描写颜色、形状、数量、文字和空间关系的 system 模板（[调研](research/infer-codex.md) 第 2 节），训练 caption 也是长描述。未单独验证原因。

## 调研（先网搜，再动手）

- [推理调参](research/infer-codex.md)（Codex，`-Web`）：官方参数、提示词、五种量化的 LPIPS 和耗时、两个附带 LoRA 的用途、2K/4K 与修手工作流、黑图排查。给出 4 个 A/B：量化、1536²、提示词长短、8 对 12 步。
- [LoRA 训练](research/lora-agy.md)（agy）：musubi-tuner / ai-toolkit / OneTrainer 支持情况，16 GB 必需的省显存项，「Raw 上训、Turbo 上用」，超参与已知坑。主导抽查了关键条目（musubi-tuner `docs/krea2.md`、fp8 必须成对、rank 32 为作者默认、`krea2_shift`、Ostris 训练适配器），均属实；不少「Reddit 社区个人」条目没有链接，未采信为依据。
- 许可：Krea 2 Community License v1（2026-06-22）。个人本地使用可以；**商用只限年收入低于 100 万美元**（媒体写的 500 万是 FLUX.3 Klein 的门槛）；分发改动后的模型须以「Krea」开头命名并附声明；对外部署须加内容过滤。

## 方法

- 模型（`tools/image/base/models/`，Comfy-Org/Krea-2，免登录）：`krea2_turbo_fp8_scaled`、`krea2_turbo_nvfp4`、`krea2_raw_bf16`、`qwen3vl_4b_fp8_scaled`、`qwen3vl_4b_bf16`、`qwen_image_vae`、`loras/krea2_turbo_lora_rank_64_bf16`。
- 出图：`make_jobs.py` 生成任务（沿用 image-gen 的 8 题 × 种子 11/22，P5 是中文招牌），`tools/image/gen.py` 的通用 `t2i` 驱动，服务用 `AAA_IMAGE_OUT=experiments/krea2/out/comfy`。官方模板里的提示词扩写系统提示存为 `official-upsampler-system.txt`。
- 盲评：`make_pairs.py r1` 生成左右随机、编号打乱的配对，评审标准沿用 [image-gen 的 JUDGE.md](../image-gen/judge/JUDGE.md)。评委 Codex（low，`judge_r1/codex.ps1`）、4 个 Claude 子 agent（low）、agy（low，第三评委，因前两位在 K1、K3 意见相反 10/16、9/16）。`python -I tally.py r1` 计票，含三评委多数票。

## 第二轮：社区推荐的三种调法都没赢官方默认

对第一轮胜者（FP8、8 步、1024²、扩写）各改一处，同 8 题 × 2 种子，三评委（Codex、Claude 子 agent、agy，均 low）多数票：

| 对比 | 多数票（改动 : 基线 : 无多数） | 中位耗时 | 结论 |
|---|---|---|---|
| K4 12 步 | 7 : 8 : 1 | 17.7 s（基线 11.6 s） | 打平，不值得多花 50% 时间 |
| K5 1536² | 5 : 11 : 0 | 28.8 s | 1024² 胜，1536² 瑕疵更多（Claude 判缺陷 1:6） |
| K6 Raw bf16（fp8 加载）+ Turbo LoRA 0.7、12 步 | 8 : 7 : 1 | 约 24 s | 打平，慢一倍，社区说的「纹理更好」没体现 |

结论：**默认就用官方模板设置**（FP8 Scaled、8 步、CFG 1、1024²）。局限：配对图缩到 768 像素，1536² 和 Raw 的细节优势会被缩图抹掉一部分；没测 2K 原生、放大修复。

## LoRA：480 步就够，后期雨衣被染成青色

musubi-tuner 固定在 `f8a1b03`，Codex 搭环境（[SETUP](lora/SETUP.md)）。数据沿用二次元实验的原创角色 `aaakiri` 30 张，caption 只保留自然语言那行（Krea 2 偏好完整句子，外观不写以绑定触发词）。`lora/train.ps1`：Raw bf16 + `--fp8_base --fp8_scaled`、rank/alpha 32、1e-4、adamw8bit、shift 2.5（1024² 下等同 `krea2_shift`）、64 epoch（1920 步）每 8 epoch 存一次。

- **块交换 10 层踩坑**：显存顶到 15.96 GB，功耗只有 78–104 W，**100 秒/步**（预计 53 小时，日志 `lora/train-kiri-k2-v1-swap10.log`）。这正是 agy 调研里写的 Windows 驱动「显存不足时静默借用系统内存」。改块交换 **20 层**后显存 14.7 GB、功耗 174 W、**9 秒/步**，快 11 倍，1920 步约 4.8 小时。以后 16 GB 笔记本从 20 起，不要从 10 起；agy 的建议值 10 是推测，此处实测否定。另一个办法是在 NVIDIA 控制面板为 Python 关闭系统内存回退（会直接 OOM 而不是变慢），属于改用户设置，未做。
- **训完**：11 月 29 日 22:37，1920 步全程 9.1 s/步，avr_loss 0.099→0.081（`lora/train-kiri-k2-v1.log`）。检查点按 epoch 命名，1 epoch=30 步；评 epoch 16/32/48/64（480/960/1440/1920 步），任务 `lora/jobs_le1.json`。看训练图发现数据本身不统一：异色瞳多张两眼同为金色、左右也不固定，雀斑多数很淡，辫子左右不定，全身图只有 4 张，预计这几项会是 LoRA 的短板。
- 评测：`lora/make_eval.py`，沿用 anime 的 8 个训练集外场景 × 种子 7/8、832×1216、参考图对照逐项核对 7 个外观特征（`anime/lora/JUDGE.md`、`judge/tally.py`）。基线两组：不加 LoRA 写全外观、不加 LoRA 只写触发词。

### 评测结果（`lora/judge_le1/`）

8 个训练集外场景 × 种子 7/8，每组 16 张，三评委（Codex low、Claude Sonnet 子 agent、agy low）对照参考图逐项核对 7 个外观特征：

| 组 | 特征命中（Codex / Claude / agy） | 认作同一角色 | 主要问题 |
|---|---|---|---|
| 不加 LoRA，写全外观 | 100% / 98% / 100% | 100% | 无 |
| 不加 LoRA，只写触发词 | 14% / 14% / 14% | 0% | 画成白发或黑发的别的角色 |
| LoRA 480 步 | **94% / 94% / 94%** | 100% | 异色瞳只有 56% |
| LoRA 960 步 | 89% / 90% / 90% | 100% | 雨衣 44%（变成青色外套） |
| LoRA 1440 步 | 82% / 81% / 86% | 56–100% | 雨衣 38%，异色瞳 56–69% |
| LoRA 1920 步 | 86% / 84% / 86% | 88–100% | 雨衣 19% |

- **LoRA 有效，远好于上次**：只写触发词时，特征命中从 14% 升到 94%。上次二次元实验用 Anima 训的 LoRA v1 最高 56%（同一套场景和核对表，但底模不同）。三位评委的数字几乎一样。
- **训练不用 1920 步**：480 步（16 epoch）综合最好，之后雨衣颜色被头发的青色带偏，960 步以后多数图变成青色外套，属于过拟合把相近特征混在一起。异色瞳反过来要训久一点才稳（960 步 88–94%）。下次同样数据 600–900 步就停，训练时间从 4.8 小时减到约 1.5–2.2 小时。
- **仍不如直接写全外观**（98–100%）。这个角色的外观一句话能写清，LoRA 的意义在于省提示词，以及外观难以用文字描述的角色。
- **评分局限**：agy 的画质分几乎全给 5，没有区分度，画质只看 Codex 和 Claude（两家都是 LoRA 组与写全外观组相当）。雀斑在训练图里很淡，评委仍判多数「有」，这一项可能偏宽。
- **下一步可试**：480/720/960 步检查点加上「yellow raincoat」一词，看能否兼得雨衣和异色瞳；或先整理训练图（统一异色瞳的左右、补全身图）再训。

## 局限

- 每组 16 对、8 个提示词，评委都是大模型。K1 里 Codex 与另两位方向相反，结论靠多数票。
- 扩写文本是 Claude 写的，评委里也有 Claude；K1 两边用的是同一份扩写，不影响 K1，但 K3 可能偏向扩写（实际仍是 7:9）。
