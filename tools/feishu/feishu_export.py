#!/usr/bin/env python3
"""飞书云文档递归导出（仅用 Python 标准库）

用法：
  python3 feishu_export.py login                # 首次：输入 App ID/Secret，浏览器授权
  python3 feishu_export.py export <文档链接> [--depth 2] [--out 目录]

支持 docx 文档与 wiki 知识库节点（指向 docx 的）；其他类型（表格、多维表格等）只记录链接。
凭据保存在 ~/.feishu_reader/（权限 600），不会上传到任何第三方。
"""
import argparse, getpass, html, http.server, json, os, re, secrets, sys, time, threading
import urllib.parse, urllib.request, urllib.error, webbrowser

API = "https://open.feishu.cn/open-apis"
AUTH_URL = "https://accounts.feishu.cn/open-apis/authen/v1/authorize"
REDIRECT = "http://localhost:8765/callback"
SCOPES = "docx:document:readonly wiki:wiki:readonly offline_access board:whiteboard:node:read docs:document.media:download"
CONF_DIR = os.path.expanduser("~/.feishu_reader")
CONF = os.path.join(CONF_DIR, "config.json")
TOKEN = os.path.join(CONF_DIR, "token.json")


# ---------- 存储 ----------
def _save(path, data):
    os.makedirs(CONF_DIR, mode=0o700, exist_ok=True)
    with open(path, "w") as f:
        json.dump(data, f, ensure_ascii=False, indent=2)
    os.chmod(path, 0o600)


def _load(path):
    try:
        with open(path) as f:
            return json.load(f)
    except FileNotFoundError:
        return None


# ---------- HTTP ----------
def _http(method, url, body=None, token=None, retries=4):
    headers = {"Content-Type": "application/json; charset=utf-8"}
    if token:
        headers["Authorization"] = "Bearer " + token
    data = json.dumps(body).encode() if body is not None else None
    for i in range(retries):
        req = urllib.request.Request(url, data=data, headers=headers, method=method)
        try:
            with urllib.request.urlopen(req, timeout=30) as r:
                return json.loads(r.read().decode())
        except urllib.error.HTTPError as e:
            payload = e.read().decode(errors="replace")
            if e.code == 429 or "99991400" in payload:  # 频率限制
                time.sleep(1.5 * (i + 1))
                continue
            try:
                return json.loads(payload)
            except ValueError:
                raise RuntimeError(f"HTTP {e.code}: {payload[:300]}")
    raise RuntimeError("请求多次被限流，稍后再试")


# ---------- 登录 / 令牌 ----------
def cmd_login(_args):
    conf = _load(CONF) or {}
    app_id = input(f"App ID [{conf.get('app_id', '')}]: ").strip() or conf.get("app_id")
    secret = getpass.getpass("App Secret（输入不显示，回车沿用已保存的）: ").strip() or conf.get("app_secret")
    if not app_id or not secret:
        sys.exit("需要 App ID 和 App Secret")
    _save(CONF, {"app_id": app_id, "app_secret": secret})

    state = secrets.token_urlsafe(16)
    result = {}

    class H(http.server.BaseHTTPRequestHandler):
        def do_GET(self):
            q = urllib.parse.parse_qs(urllib.parse.urlparse(self.path).query)
            if q.get("state", [""])[0] == state and "code" in q:
                result["code"] = q["code"][0]
                msg = "授权成功，可以关闭此页面回到终端。"
            else:
                result["error"] = q.get("error", ["state 不匹配或缺少 code"])[0]
                msg = "授权失败：" + result["error"]
            self.send_response(200)
            self.send_header("Content-Type", "text/html; charset=utf-8")
            self.end_headers()
            self.wfile.write(f"<h3>{msg}</h3>".encode())

        def log_message(self, *a):
            pass

    srv = http.server.HTTPServer(("127.0.0.1", 8765), H)
    threading.Thread(target=srv.handle_request, daemon=True).start()
    url = AUTH_URL + "?" + urllib.parse.urlencode({
        "client_id": app_id, "redirect_uri": REDIRECT, "scope": SCOPES,
        "state": state, "response_type": "code"})
    print("正在打开浏览器授权；如未自动打开，请手动访问：\n" + url)
    webbrowser.open(url)
    for _ in range(300):
        if result:
            break
        time.sleep(1)
    srv.server_close()
    if "code" not in result:
        sys.exit("授权失败：" + result.get("error", "超时"))

    r = _http("POST", API + "/authen/v2/oauth/token", {
        "grant_type": "authorization_code", "client_id": app_id, "client_secret": secret,
        "code": result["code"], "redirect_uri": REDIRECT})
    _store_token(r)
    print("登录成功，令牌已保存到", TOKEN)


def _store_token(r):
    if "access_token" not in r:
        sys.exit("换取令牌失败：" + json.dumps(r, ensure_ascii=False))
    now = time.time()
    _save(TOKEN, {
        "access_token": r["access_token"],
        "refresh_token": r.get("refresh_token"),
        "expires_at": now + r.get("expires_in", 7200) - 120,
        "refresh_expires_at": now + r.get("refresh_token_expires_in", 0),
    })


def get_token():
    t = _load(TOKEN)
    if not t:
        sys.exit("尚未登录，请先运行：python3 feishu_export.py login")
    if time.time() < t["expires_at"]:
        return t["access_token"]
    conf = _load(CONF)
    if not t.get("refresh_token"):
        sys.exit("令牌已过期，请重新运行 login")
    r = _http("POST", API + "/authen/v2/oauth/token", {
        "grant_type": "refresh_token", "client_id": conf["app_id"],
        "client_secret": conf["app_secret"], "refresh_token": t["refresh_token"]})
    if "access_token" not in r:
        sys.exit("刷新令牌失败，请重新运行 login：" + json.dumps(r, ensure_ascii=False))
    _store_token(r)
    return r["access_token"]


# ---------- 链接解析 ----------
LINK_RE = re.compile(r"https?://[\w.-]*(?:feishu\.cn|larksuite\.com|larkoffice\.com)/"
                     r"(docx|wiki|docs|sheets|base|mindnotes|file)/([A-Za-z0-9]+)")


def parse_link(url):
    m = LINK_RE.search(urllib.parse.unquote(url))
    return (m.group(1), m.group(2)) if m else None


# ---------- 文档读取 ----------
def api_get(path, token, params=None):
    url = API + path + ("?" + urllib.parse.urlencode(params) if params else "")
    r = _http("GET", url, token=token)
    if r.get("code") != 0:
        raise RuntimeError(f"{path} -> code={r.get('code')} msg={r.get('msg')}")
    return r["data"]


def resolve(kind, tok, token):
    """返回 (obj_type, obj_token, title)；wiki 节点解析为实际对象。"""
    if kind == "wiki":
        n = api_get("/wiki/v2/spaces/get_node", token, {"token": tok})["node"]
        return n["obj_type"], n["obj_token"], n.get("title", "")
    return kind, tok, ""


def fetch_blocks(doc_id, token):
    items, page = [], None
    while True:
        p = {"page_size": 500, "document_revision_id": -1}
        if page:
            p["page_token"] = page
        d = api_get(f"/docx/v1/documents/{doc_id}/blocks", token, p)
        items += d.get("items", [])
        if not d.get("has_more"):
            return items
        page = d["page_token"]


TEXT_KEYS = {2: "text", 12: "bullet", 13: "ordered", 14: "code", 15: "quote", 17: "todo"}
TEXT_KEYS.update({i: f"heading{i - 2}" for i in range(3, 12)})


def render_elements(elements, links):
    out = []
    for el in elements or []:
        if "text_run" in el:
            tr = el["text_run"]
            txt = tr.get("content", "")
            st = tr.get("text_element_style", {}) or {}
            url = (st.get("link") or {}).get("url")
            if url:
                url = urllib.parse.unquote(url)
                links.append(url)
                txt = f"[{txt}]({url})"
            elif st.get("bold") and txt.strip():
                txt = f"**{txt}**"
            elif st.get("inline_code"):
                txt = f"`{txt}`"
            out.append(txt)
        elif "mention_doc" in el:
            md = el["mention_doc"]
            url = urllib.parse.unquote(md.get("url", ""))
            links.append(url)
            out.append(f"[{md.get('title') or url}]({url})")
        elif "mention_user" in el:
            out.append("@用户")
        elif "equation" in el:
            out.append(f"${el['equation'].get('content', '').strip()}$")
    s = html.unescape("".join(out))
    links.extend(m.group(0) for m in LINK_RE.finditer(s))
    return s


def blocks_to_md(items):
    """按块树递归渲染为 Markdown。图片/画板输出占位符 <<IMG:token>> / <<BOARD:token>>。"""
    by_id = {b["block_id"]: b for b in items}
    links, lines = [], []
    LIST = (12, 13, 17)

    def emit(text, prefix):
        for ln in text.split("\n"):
            lines.append((prefix + ln).rstrip() if (prefix + ln).strip() else prefix.rstrip())

    def cell_text(cid):
        parts = []

        def walk(bid):
            cb = by_id.get(bid)
            if not cb:
                return
            t = cb["block_type"]
            key = TEXT_KEYS.get(t)
            if key:
                txt = render_elements((cb.get(key) or {}).get("elements"), links)
                if t == 12:
                    txt = "• " + txt
                parts.append(txt)
            elif t == 27:
                parts.append(f"<<IMG:{(cb.get('image') or {}).get('token', '')}>>")
            elif t == 43:
                parts.append(f"<<BOARD:{(cb.get('board') or {}).get('token', '')}>>")
            for ch in cb.get("children", []):
                walk(ch)

        for ch in by_id.get(cid, {}).get("children", []):
            walk(ch)
        return "<br>".join(x.replace("|", "\\|").replace("\n", "<br>") for x in parts if x)

    def render(bid, prefix, ind):
        b = by_id.get(bid)
        if not b:
            return
        t = b["block_type"]
        key = TEXT_KEYS.get(t)
        child_prefix, child_ind = prefix, ind
        if key:
            body = b.get(key, {}) or {}
            txt = render_elements(body.get("elements"), links)
            if 3 <= t <= 11:
                lines.append(prefix.rstrip())
                emit(f"{'#' * min(t - 2, 6)} {txt}", prefix)
                lines.append(prefix.rstrip())
            elif t == 12:
                emit(f"{ind}- {txt}", prefix)
                child_ind = ind + "    "
            elif t == 13:
                emit(f"{ind}1. {txt}", prefix)
                child_ind = ind + "    "
            elif t == 17:
                done = (body.get("style") or {}).get("done")
                emit(f"{ind}- [{'x' if done else ' '}] {txt}", prefix)
                child_ind = ind + "    "
            elif t == 14:
                emit(f"```\n{txt}\n```", prefix)
            elif t == 15:
                emit(txt, prefix + "> ")
            else:
                emit(ind + txt if ind else txt, prefix)
                if not ind:
                    lines.append(prefix.rstrip())
        elif t == 31:
            tb = b.get("table", {}) or {}
            cols = (tb.get("property") or {}).get("column_size") or 1
            cells = tb.get("cells") or b.get("children", [])
            rows = [cells[i:i + cols] for i in range(0, len(cells), cols)]
            lines.append(prefix.rstrip())
            for ri, row in enumerate(rows):
                lines.append(prefix + "| " + " | ".join(cell_text(c) for c in row) + " |")
                if ri == 0:
                    lines.append(prefix + "|" + " --- |" * cols)
            lines.append(prefix.rstrip())
            return
        elif t == 19:  # 高亮块 -> Obsidian callout
            lines.append(prefix.rstrip())
            lines.append(prefix + "> [!note]")
            child_prefix, child_ind = prefix + "> ", ""
        elif t == 34:  # 引用容器
            child_prefix, child_ind = prefix + "> ", ""
        elif t == 22:
            lines.append(prefix + "---")
        elif t == 27:
            emit(f"{ind}<<IMG:{(b.get('image') or {}).get('token', '')}>>", prefix)
        elif t == 43:
            emit(f"{ind}<<BOARD:{(b.get('board') or {}).get('token', '')}>>", prefix)
        elif t == 23:
            emit(f"{ind}[附件 {(b.get('file') or {}).get('name', '')}]", prefix)
        elif t == 30:
            emit(f"{ind}[内嵌电子表格，未导出]", prefix)
        elif t == 18:
            emit(f"{ind}[内嵌多维表格，未导出]", prefix)
        for ch in b.get("children", []):
            render(ch, child_prefix, child_ind)
        if t == 19:
            lines.append(prefix.rstrip())

    page = next((x for x in items if x["block_type"] == 1), None)
    title = render_elements((page or {}).get("page", {}).get("elements"), links) if page else ""
    for ch in (page or {}).get("children", []):
        render(ch, "", "")

    # 合并多余空行
    out = []
    for ln in lines:
        if out and ln == "" and out[-1] == "":
            continue
        if out and ln == "" and out[-1].strip() == ">":
            out[-1] = ""  # callout 结尾的 ">" 换成真正的空行，避免与下一个块粘连
            continue
        out.append(ln)
    seen, uniq = set(), []
    for u in links:
        if u and u not in seen:
            seen.add(u)
            uniq.append(u)
    return title, "\n".join(out).strip() + "\n", uniq


def safe_name(s):
    return re.sub(r'[\\/:*?"<>|\s]+', "_", s).strip("_")[:60] or "untitled"


def cmd_export(args):
    token = get_token()
    os.makedirs(args.out, exist_ok=True)
    start = parse_link(args.url)
    if not start:
        sys.exit("无法识别的飞书链接：" + args.url)
    queue = [(start, args.url, 0, None)]
    done, index = set(), []
    while queue:
        (kind, tok), url, d, parent = queue.pop(0)
        if (kind, tok) in done:
            continue
        done.add((kind, tok))
        try:
            obj_type, obj_tok, wtitle = resolve(kind, tok, token)
            if obj_type != "docx":
                index.append({"url": url, "type": obj_type, "status": "跳过（暂不支持此类型）", "parent": parent})
                print(f"{'  ' * d}- 跳过 {obj_type}: {url}")
                continue
            if ("docx", obj_tok) in done and kind == "wiki":
                continue
            done.add(("docx", obj_tok))
            title, md, links = blocks_to_md(fetch_blocks(obj_tok, token))
            title = title or wtitle or obj_tok
            fname = f"{safe_name(title)}_{obj_tok[:8]}.md"
            with open(os.path.join(args.out, fname), "w") as f:
                f.write(f"# {title}\n\n> 来源：{url}\n\n{md}")
            index.append({"url": url, "title": title, "file": fname, "depth": d, "parent": parent,
                          "links": links, "status": "ok"})
            print(f"{'  ' * d}✓ {title}  ({len(links)} 个链接)")
            if d < args.depth:
                for u in links:
                    p = parse_link(u)
                    if p and p not in done:
                        queue.append((p, u, d + 1, title))
        except Exception as e:
            index.append({"url": url, "status": f"失败：{e}", "parent": parent})
            print(f"{'  ' * d}✗ {url}  {e}")
    with open(os.path.join(args.out, "_index.json"), "w") as f:
        json.dump(index, f, ensure_ascii=False, indent=2)
    print(f"\n完成：{sum(1 for i in index if i['status'] == 'ok')} 篇文档 → {os.path.abspath(args.out)}")


def main():
    ap = argparse.ArgumentParser(description="飞书云文档递归导出")
    sub = ap.add_subparsers(dest="cmd", required=True)
    sub.add_parser("login").set_defaults(fn=cmd_login)
    e = sub.add_parser("export")
    e.add_argument("url")
    e.add_argument("--depth", type=int, default=2, help="跟随嵌套链接的层数（默认 2）")
    e.add_argument("--out", default=os.path.join(os.path.dirname(os.path.abspath(__file__)), "export"))
    e.set_defaults(fn=cmd_export)
    a = ap.parse_args()
    a.fn(a)


if __name__ == "__main__":
    main()
