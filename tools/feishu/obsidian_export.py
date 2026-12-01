#!/usr/bin/env python3
"""把飞书知识库子树按原层级导出到 Obsidian 仓库（含图片/画板，站内链接转为 [[双链]]）。

用法：
  python3 obsidian_export.py --vault <仓库路径> --parent <父节点token> --roots <节点token> [<节点token> ...]

布局：
  <vault>/<父节点标题>/<父节点标题>.md
  <vault>/<父节点标题>/<子节点标题>/<子节点标题>.md      # 有子页面的节点 -> 文件夹 + 同名笔记
  <vault>/<父节点标题>/<子节点标题>/<孙节点标题>.md
  <vault>/<父节点标题>/assets/<token>.png                # 图片与画板
"""
import argparse, json, os, re, sys, urllib.error, urllib.parse, urllib.request
import feishu_export as fx


def note_name(title):
    # Obsidian 文件名禁用字符：\ / : * ? " < > | # ^ [ ]
    s = re.sub(r'[\\/:*?"<>|#^\[\]]+', " ", title)
    return re.sub(r"\s+", " ", s).strip()[:120] or "untitled"


def list_children(space, parent, token):
    out, pt = [], None
    while True:
        q = {"page_size": 50, "parent_node_token": parent}
        if pt:
            q["page_token"] = pt
        d = fx.api_get(f"/wiki/v2/spaces/{space}/nodes", token, q)
        out += d.get("items", [])
        if not d.get("has_more"):
            return out
        pt = d["page_token"]


def download(url, token, dest_noext):
    """下载到 dest_noext.<ext>，返回文件名；已存在则跳过。"""
    for ext in (".png", ".jpg", ".jpeg", ".gif", ".webp", ".svg"):
        if os.path.exists(dest_noext + ext):
            return os.path.basename(dest_noext + ext)
    for attempt in range(4):
        req = urllib.request.Request(url, headers={"Authorization": "Bearer " + token})
        try:
            with urllib.request.urlopen(req, timeout=60) as r:
                ctype = (r.headers.get("Content-Type") or "").split(";")[0]
                data = r.read()
            break
        except urllib.error.HTTPError as e:
            body = e.read().decode(errors="replace")
            if e.code == 429 or "99991400" in body:
                import time; time.sleep(2 * (attempt + 1)); continue
            raise RuntimeError(f"HTTP {e.code}: {body[:200]}")
    else:
        raise RuntimeError("下载多次被限流")
    ext = {"image/png": ".png", "image/jpeg": ".jpg", "image/gif": ".gif",
           "image/webp": ".webp", "image/svg+xml": ".svg"}.get(ctype, ".png")
    with open(dest_noext + ext, "wb") as f:
        f.write(data)
    return os.path.basename(dest_noext + ext)


MD_LINK = re.compile(r"\[([^\]\n]*)\]\((https?://[^)\s]+)\)")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--vault", required=True)
    ap.add_argument("--parent", required=True, help="作为顶层文件夹的父节点 token")
    ap.add_argument("--roots", nargs="+", required=True, help="要导出的子树根节点 token")
    ap.add_argument("--domain", default="kcnjsi69cjvj.feishu.cn", help="写入 frontmatter 的飞书域名")
    a = ap.parse_args()
    token = fx.get_token()

    pnode = fx.api_get("/wiki/v2/spaces/get_node", token, {"token": a.parent})["node"]
    space = pnode["space_id"]
    top_dir = os.path.join(a.vault, note_name(pnode["title"]))
    assets = os.path.join(top_dir, "assets")
    os.makedirs(assets, exist_ok=True)

    # ---- 1. 收集节点与目标路径 ----
    notes = []  # dict(node, obj, title, path)
    used = set()

    def unique(name):
        n, i = name, 2
        while n in used:
            n, i = f"{name} ({i})", i + 1
        used.add(n)
        return n

    # 命名规则（保证 Obsidian 按文件名排序 = 飞书侧边栏顺序）：
    #   有子页面的节点 -> 文件夹 "NN 标题/"，其中父页面为 "00 标题.md"，子页面依次 "01 …"、"02 …"
    #   叶子节点       -> "NN 标题.md"
    def add(node, folder, idx):
        base = note_name(node["title"])
        if node.get("has_child"):
            folder = os.path.join(folder, f"{idx:02d} {base}")
            name = unique(f"00 {base}")
        else:
            name = unique(f"{idx:02d} {base}")
        notes.append({"node": node["node_token"], "obj": node["obj_token"], "type": node["obj_type"],
                      "title": node["title"], "name": name,
                      "path": os.path.join(folder, name + ".md")})
        if node.get("has_child"):
            for i, ch in enumerate(list_children(space, node["node_token"], token), 1):
                add(ch, folder, i)

    pname = unique("00 " + note_name(pnode["title"]))
    notes.append({"node": pnode["node_token"], "obj": pnode["obj_token"], "type": pnode["obj_type"],
                  "title": pnode["title"], "name": pname,
                  "path": os.path.join(top_dir, pname + ".md")})
    siblings = list_children(space, a.parent, token)
    wanted = set(a.roots)
    ordered = [n for n in siblings if n["node_token"] in wanted]  # 按飞书侧边栏顺序
    for i, node in enumerate(ordered, 1):
        add(node, top_dir, i)
    print(f"共 {len(notes)} 个页面", flush=True)

    by_node = {n["node"]: n for n in notes}
    by_obj = {n["obj"]: n for n in notes}
    wiki_cache = {}

    def target(url):
        p = fx.parse_link(url)
        if not p:
            return None
        kind, tok = p
        if kind == "wiki":
            if tok in by_node:
                return by_node[tok]
            if tok not in wiki_cache:
                try:
                    wiki_cache[tok] = fx.api_get("/wiki/v2/spaces/get_node", token, {"token": tok})["node"]["obj_token"]
                except Exception:
                    wiki_cache[tok] = None
            return by_obj.get(wiki_cache[tok])
        return by_obj.get(tok)

    # ---- 2. 逐页导出 ----
    report = {"pages": 0, "images": 0, "boards": 0, "internal_links": 0, "external_links": 0, "errors": []}
    for n in notes:
        if n["type"] != "docx":
            report["errors"].append(f"{n['title']}: 类型 {n['type']} 暂不支持")
            continue
        try:
            items = fx.fetch_blocks(n["obj"], token)
            _, md, _ = fx.blocks_to_md(items)
        except Exception as e:
            report["errors"].append(f"{n['title']}: {e}")
            print("✗", n["title"], e, flush=True)
            continue

        def img(m):
            kind, tok = m.group(1), m.group(2)
            try:
                if kind == "IMG":
                    f = download(f"{fx.API}/drive/v1/medias/{tok}/download", token, os.path.join(assets, tok))
                    report["images"] += 1
                else:
                    f = download(f"{fx.API}/board/v1/whiteboards/{tok}/download_as_image", token,
                                 os.path.join(assets, "board_" + tok))
                    report["boards"] += 1
                return f"![[{f}]]"
            except Exception as e:
                report["errors"].append(f"{n['title']}: {kind} {tok} {e}")
                return f"[{'图片' if kind == 'IMG' else '画板'}下载失败]"

        md = re.sub(r"<<(IMG|BOARD):([A-Za-z0-9]+)>>", img, md)

        def link_line(line):
            in_table = line.lstrip("> ").startswith("|")
            sep = "\\|" if in_table else "|"

            def rep(m):
                text, url = m.group(1), m.group(2)
                t = target(url)
                if not t:
                    report["external_links"] += 1
                    return m.group(0)
                report["internal_links"] += 1
                text = text.replace("\\|", "|").strip()
                return f"[[{t['name']}{sep}{text or t['title']}]]"
            return MD_LINK.sub(rep, line)

        md = "\n".join(link_line(l) for l in md.split("\n"))
        os.makedirs(os.path.dirname(n["path"]), exist_ok=True)
        with open(n["path"], "w") as f:
            f.write(f"---\naliases:\n  - {json.dumps(n['title'], ensure_ascii=False)}\nfeishu: https://{a.domain}/wiki/{n['node']}\n---\n\n# {n['title']}\n\n{md}")
        report["pages"] += 1
        print("✓", os.path.relpath(n["path"], a.vault), flush=True)

    with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "obsidian_report.json"), "w") as f:
        json.dump(report, f, ensure_ascii=False, indent=2)
    print(json.dumps({k: v for k, v in report.items() if k != "errors"}, ensure_ascii=False))
    for e in report["errors"]:
        print("!", e)


if __name__ == "__main__":
    main()
