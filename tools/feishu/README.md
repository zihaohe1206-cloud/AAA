# 飞书读取（feishu-reader）

2026-12-02 从用户 Mac 桌面的 `feishu-reader/` 按字节移入。只用 Python 标准库，登记见 [CATALOG](../../CATALOG.md) 与 [依赖登记](../../DEPENDENCIES.md)。

## 用法

```bash
python3 tools/feishu/feishu_export.py login
python3 tools/feishu/feishu_export.py export <飞书文档或知识库链接> --depth 2
python3 tools/feishu/obsidian_export.py --vault <Obsidian 仓库> --parent <父节点token> --roots <节点token> ...
```

- `login` 由用户自己做：输入飞书开放平台应用的 App ID/Secret，浏览器授权。凭据和令牌存在 `~/.feishu_reader/`（权限 600），不进仓库；agent 不代输。令牌过期会用 refresh_token 自动续，续不上就重新 login。
- `export` 默认写到本目录 `export/`，带 `_index.json`（每篇的来源、深度、父文档、链接）。只导出 docx 和指向 docx 的知识库节点，其他类型只记链接。图片和画板在这一步只留 `<<IMG:…>>`/`<<BOARD:…>>` 占位。
- `obsidian_export.py` 按飞书侧边栏顺序生成 `NN 标题` 的文件夹和笔记，下载图片和画板到 `assets/`，站内链接转为 `[[双链]]`，统计写到本目录 `obsidian_report.json`。`--domain` 默认是用户导出过的那个知识库的域名，换知识库时要传。

## 不进 Git

`export/` 和 `obsidian_report.json` 是运行产物，`export/` 还是别人文档的原文，仓库公开，所以在 `.gitignore` 里。移入时带来的那份 25 篇导出已按用户要求删除（2026-12-02），项目只保留流程；agent 用法见技能 [feishu-reader](../../.agents/skills/feishu-reader/SKILL.md)，默认把导出写到自己的临时目录。
