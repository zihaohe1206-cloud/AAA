# 二次元人物图：选模型、调参、LoRA 微调（2026-11-27，进行中）

用户方向：多关注二次元人物图，看别人怎样微调、优化和调参，可以尽情使用本机资源、换模型。本文是阶段性记录，**断点**见文末。

## 已得结论

### 1. 模型横评（双盲排名，已完成）

8 个原创角色题目（`prompts/briefs.json`，含多角色、手部、全身、细节眼睛），每题 2 个种子，832×1216。每个模型用模型卡或 ComfyUI 官方模板推荐的格式和参数（`presets.py`）。每题把 6 张图打乱编号放进一张网格，Codex 和 Claude 子 agent 按保真度、人体缺陷、美感、总评各排名一次（标准见 [judge_a/JUDGE.md](judge_a/JUDGE.md)），用 `python -I judge_a/tally.py` 复算。

| 模型 | Codex 总评平均名次 | Claude 总评平均名次 | 单张耗时 | 许可 |
|---|---|---|---|---|
| NetaYume Lumina v4 | 2.56 | **2.25** | 31 秒（40 步） | Apache-2.0 |
| Anima Turbo v1.1 | **2.31** | 3.44 | 3.6 秒（10 步） | 模型非商用，产出可商用 |
| Anima Aesthetic v1.0 | 3.00 | 3.25 | 18 秒（30 步） | 同上 |
| Z-Image Turbo | 3.62 | 3.06 | 3.6 秒 | Apache-2.0 |
| NewBie-image Exp0.1 | 4.31 | 3.81 | 22 秒 | 非商用 |
| NoobAI-XL 1.1（SDXL） | 5.19 | 5.19 | 8 秒 | 非商用 |

- 两位评委的排名相关系数（逐题 Spearman）平均 0.64，分歧主要在 Anima Turbo 和 Z-Image 上。
- 2026 年的博客综述多推荐 NoobAI、Animagine、Illustrious，但本机两位评委都把 NoobAI 排在最后。纯 danbooru 标签写不出“精灵坐在骑士左肩上”这类关系，它在 A6 多角色题上画成了坐在头盔上，还多出一个骑士。
- Z-Image 的人体缺陷最少（Codex 给的人体平均名次 1.81），但二次元美感排倒数。

### 2. 角色 LoRA 第一版：学习率 2e-5 学不够

- **环境**：Codex 搭建，kohya sd-scripts main 固定在 `88ff6b5`，torch 2.9.1+cu128，详见 [lora/SETUP.md](lora/SETUP.md)。
- **数据**：原创角色 `aaakiri`，特征是青色波波头、一条长辫、金/青异色瞳、星形发卡、雀斑、黄雨衣加白卫衣。用 Anima Turbo 写全外观描述，生成 30 个场景 × 2 个种子，每场景取种子 101 那张，共 30 张。caption 只写触发词加场景，不写外观（`lora/character.json`）。
- **训练**：在 anima-base-v1.0 上训练，rank/alpha 32/32，AdamW，学习率 2e-5（模型卡的起点），1500 步，1024 分桶，每 500 步存一个检查点。用时 49.6 分钟，速度 1.99 秒/步，显存约 8 GB。
- **评测**：Anima Aesthetic 推理，8 个训练集外的新场景 × 2 个种子。每张图和参考图并排，评委逐项核对 7 个特征，判断是否同一角色，并打画质分（`lora/judge/`，`python -I lora/judge/tally.py`）。

| 组 | 特征出现率 Codex / Claude | 认得出 | 黄雨衣 | 画质（满分 5） |
|---|---|---|---|---|
| 不加 LoRA + 写全外观描述 | **99% / 99%** | 100% / 100% | 100% | 4.81 / 4.00 |
| 不加 LoRA + 只写触发词 | 5% / 5% | 0% / 0% | 0% | 4.25 / 3.81 |
| LoRA 500 步 | 38% / 34% | 50% / 44% | 0% | 4.75 / 3.94 |
| LoRA 1000 步 | 56% / 53% | 88% / 69% | 0% | 4.75 / 3.94 |
| LoRA 1500 步 | 54% / 53% | 69% / 56% | 0% | 4.81 / 3.94 |

- 两位评委在每组的特征出现率上只差 0 到 4 个百分点。
- 结论：2e-5 下 LoRA 学到了发色和部分辫子、发卡，服装完全没学到，1000 步以后不再提升。
- **实用结论**：Anima 只要把外观写全，不用 LoRA 也能做到 99% 一致。LoRA 的价值应在难以用文字描述的设计，或者需要短提示词复用的场合，这有待第二版验证。

### 3. 社区做法调研（Codex，已完成）

见 [RESEARCH-codex.md](RESEARCH-codex.md)。每条都标了来源类型：作者自述、社区实测或营销文。要点：
- Anima 讨论 #165 推荐 `uni_pc + ddim_uniform`，也有人复测后更偏好 `uni_pc + simple`。
- hires fix 单次放大 1.5 倍左右就到顶，二次重绘去噪 0.25–0.35。
- 不要训练 LLM adapter。
- 合成数据训练角色时，要留未参与合成的原图做检查。
- SeedVR2 已合入 ComfyUI 核心，本机模板里有。

## 进行中 / 断点（悉尼 11 月 27 日约 19:10，用户要用电脑，暂停）

- **第二轮 Anima 调参**：8 组，每组只改一处，与 ra2 基线对比（`make_tune.py`）：unipc、unipcs、cfg3、hires（1.5 倍、去噪 0.35、Euler a）、hires25、boost（官方 highres-aesthetic-boost LoRA）、nlonly、tagsonly。共 128 张，已全部出完，没有失败（hires 组每张约 47 秒）。PNG 在 `out/comfy/`，没有提交，耗时记在 `out/results.jsonl`。盲评没有做：下次先运行 `python -I make_bpairs.py unipc unipcs cfg3 hires hires25 boost nlonly tagsonly`，再用 `judge_b/JUDGE.md` 派 Codex 评审（可复制 `judge_a/codex.ps1`，把 `grids/` 改成 `pairs/`）。
- **LoRA 第二版没有开训**：配置 `lora/anima-lora-lr1e4.toml`，只把学习率改成 1e-4。命令：`pwsh -File lora/train.ps1 -DatasetDir kiri -OutputName kiri-v2 -Steps 1500 -TrainConfig anima-lora-lr1e4.toml`（约 50 分钟，训练前先调用 ComfyUI 的 `/free` 卸载显存）。训完把检查点复制成 `tools/image/base/models/loras/kiri-v2-<步数>.safetensors`，然后运行 `python -I lora/make_eval.py le2 base_desc lorav2_500 lorav2_1000 lorav2_1500`，再用 `make_kjudge.py` 和 `judge/tally.py` 评审。
- **待试**：SeedVR2 3B 模型已下载，驱动已有 `seedvr2` 类型，与 hires fix、ESRGAN 的放大对比没有做；NetaYume 的 CFG 扫描（4、5.5、7）没有做；多角色提示词写法对照没有做。
- **复现**：模型用 `bash experiments/anime/download.sh` 下载，约 45 GB，放在 `tools/image/base/models`。启动服务时设 `$env:AAA_IMAGE_OUT=experiments/anime/out/comfy`，再运行 `tools/image/serve.ps1`。
