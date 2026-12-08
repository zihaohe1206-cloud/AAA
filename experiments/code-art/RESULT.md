# 代码画图上壁纸（2026-12-08）

**目标**：照用户转来的方向「用代码画出精美图片」，下载 Hermes Agent 的 p5js 技能原件，按它的规范画两张动态壁纸，交给 AWall（`C:\Users\18316\Desktop\AWall`，另一个项目）展示。

## 原件

- Hermes Agent `skills/creative/p5js`，提交 `4da9081ca72c55b8ec3d1611f8c900427ddd3946`。本地副本 `upstream-hermes-p5js/`（只取了 SKILL.md、README、三份 references、viewer 模板，已加入 .gitignore，不进公开仓库）。
- 实读结论：它的价值主要在**创作规范**，不在脚本。规范要点：固定随机种子；HSB 自定义 3–7 色调色板；多倍频噪声和域扭曲；用 `createGraphics` 分层；背景不能纯色；粗细线条要分层次；每件作品至少有一处原创设计；参数要能改变算法的行为，不只是外观。导出流程依赖 Puppeteer 和 ffmpeg，本轮没用。

## 产出（本机实测）

| 文件 | 做法 | 截图（本地，未提交） |
| --- | --- | --- |
| `wallpapers/ink-currents.html` 墨流 | p5.js 1.11.3。CPU 粒子沿域扭曲流场走，16px 网格缓存流场并分批刷新。透明墨层用 `destination-out` 淡出，叠在独立纸面层上。墨丝颜色由出生地的「水团」决定 | `shots/ink-currents.png` |
| `wallpapers/nebula-ridge.html` 星云山脊 | p5.js WEBGL 片元着色器。域扭曲星云、两层星点、三层山脊，山脊边缘光的强度取自同一个星云场 | `shots/nebula-ridge.png` |

两张都遵守 AWall 的 网页壁纸规范（AWall 仓库 `docs/AI-WALLPAPER-PROMPT.md`）：单文件，CDN 只用 jsDelivr 且写明版本，限制 `pixelDensity`，用 rAF 加 dt 驱动动画，提供 `awall-properties` 可调参数。截图用 Edge 无头模式 2560×1600 渲染（本机主屏分辨率）。墨流截图带了 `?warm=400` 参数，先预演 400 帧。

## 踩坑（都已修）

1. **p5 内部 uniform 重名**：着色器里自定义的 `uTint` 被 p5 的 `tint()` 内部 uniform 覆盖，星云整片纯白。改名为 `uNebColor`/`uHorizonColor`。排查方法：只输出 `dens` 或 `gas` 的调试截图对比。
2. **`smoothstep(e0, e1)` 边界写反**（e0 > e1）：GLSL 未定义行为，改成 `1 - smoothstep(e1, e0, x)`。这个不是星云发白的原因，但确实是错误。
3. **resize 清空画布**：无头截图前会触发一次 `resize`，AWall 挂载时也可能触发。原来的 `windowResized` 重建画布后不重新预演，画面只剩零星短线。现在尺寸没变就跳过，重建后重新预演。
4. **淡出残留发灰**：`ADD` 叠加，再加上 8 位 alpha 的淡出残留，会把底色糊成灰。改为透明墨层每帧 2.5% 的 `destination-out`，每 30 帧加强到 12%，清掉残留。
5. **墨丝太暗**：0.4 到 1px 的线带抗锯齿后实际亮度很低。改为 0.9–1.6px，粗线 2.4–3.4px。

## AWall 实播（用户授权复制后，2026-12-08）

- 复制两份 html 到 `AWall\library\wallpapers\html\`（文件名 `ink-currents.html`、`nebula-ridge.html`），运行 `AWallCmd library.scan` 后用 `wallpaper.apply file=<标题>` 播放。两张都满屏正常显示，`wallpaper.snapshot` 截图和无头截图一致（本地 `shots/awall-*.png`）。
- 资源占用：先等 15 秒稳定，再采样 20 秒，单次测量。CPU 是 AWall 加全部 msedgewebview2 进程合计，占全部核心的比例；GPU 是这些进程的 3D 引擎利用率；内存是这些进程的私有内存合计，可能包含其他程序的 WebView2：

| 壁纸 | CPU | GPU 3D | 内存 |
| --- | --- | --- | --- |
| 墨流（Canvas2D，2500 根墨丝） | 1.2%（0.20 核） | 6.2% | 940 MB |
| 星云山脊（着色器） | 0.4%（0.06 核） | 11.1% | 934 MB |
| 原壁纸 光色练习Final 4K（PKG） | 0.6%（0.10 核） | 12.3% | 1607 MB |

  结论：两张的占用都和原来的 PKG 壁纸同一量级，在 30 FPS 限帧下没有明显的 CPU 负担。星云的 GPU 占用接近原壁纸，墨流的 GPU 只有一半。
- **坑**：从 pwsh 传中文标题 `file=光色练习Final 4K` 没有生效，但命令也没报错，壁纸停在上一张。改传完整 `.pkg` 路径才恢复。所以第一次「对照」测量作废，表中原壁纸一行是恢复后重测的结果。
- 收尾状态：已恢复为「光色练习Final 4K」，两份 html 留在 AWall 素材库供用户以后选用。要删除就删掉上述两个文件，再运行 `library.scan`。
## 下一步

- 试 GenClaw 的思路：用代码画构图草图，再用本机 Z-Image（`local-image-gen`）补质感，对照纯生图。
