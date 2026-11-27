已完成 [RESEARCH-codex.md](/C:/Users/18316/Desktop/AAA/experiments/anime/RESEARCH-codex.md)。未下载模型或使用 GPU。#165 对比站无法访问，报告注明了未能核实的实验条件。

最值得测的 3 个假设

1. **Anima 采样**：同种子比较 `uni_pc/ddim_uniform`、`uni_pc/simple` 和 `er_sde/simple`，看能否缩短耗时，同时保住线条和提示词遵循度。
2. **1.5× 二次放大**：对照纯像素放大和直接 2× 二采样，看 0.25／0.35 去噪能否增加发丝和衣纹，同时保住眼型、手势和构图。
3. **双人提示词**：逐人写明画面左右、外观和持物动作，与纯标签对照，检查角色属性和道具是否更少串位。