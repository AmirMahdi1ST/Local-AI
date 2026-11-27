#!/usr/bin/env bash
# Zero-dependency MCP stdio server for macOS & Linux (Office/PDF, Memory, Clipboard, Zip, Web, SysInfo)

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export LOCAL_AI_BASE="$(cd "$SCRIPT_DIR/.." && pwd)"

if command -v python3 >/dev/null 2>&1; then
exec python3 -u -c '
import sys, os, json, shutil, zipfile, tarfile, subprocess, urllib.parse, urllib.request, re, html, zlib, xml.etree.ElementTree as ET
from datetime import datetime

BASE_DIR = os.environ.get("LOCAL_AI_BASE", os.getcwd())
MEM_DIR = os.path.join(BASE_DIR, "memory")
MEM_FILE = os.path.join(MEM_DIR, "agent_memory.json")

TOOLS = [
    {"name": "list_directory", "description": "List all files and folders (any extension) inside a directory path with sizes.", "inputSchema": {"type": "object", "properties": {"path": {"type": "string"}}, "required": ["path"]}},
    {"name": "read_document", "description": "Read text/tables from Office & document files (.xlsx Excel, .docx Word, .pdf, .csv).", "inputSchema": {"type": "object", "properties": {"path": {"type": "string"}}, "required": ["path"]}},
    {"name": "extract_archive", "description": "Extract a .zip, .tar, or .tar.gz archive to a destination folder.", "inputSchema": {"type": "object", "properties": {"archive_path": {"type": "string"}, "destination_path": {"type": "string"}}, "required": ["archive_path"]}},
    {"name": "create_archive", "description": "Compress a file or directory into a .zip archive.", "inputSchema": {"type": "object", "properties": {"source_path": {"type": "string"}, "zip_path": {"type": "string"}}, "required": ["source_path", "zip_path"]}},
    {"name": "save_memory", "description": "Save an important note, user preference, or project fact permanently across all future chats.", "inputSchema": {"type": "object", "properties": {"key": {"type": "string"}, "content": {"type": "string"}}, "required": ["key", "content"]}},
    {"name": "recall_memory", "description": "Read permanent notes/memories saved from previous chats.", "inputSchema": {"type": "object", "properties": {"query": {"type": "string"}}}},
    {"name": "clipboard", "description": "Read from or write text to the system clipboard.", "inputSchema": {"type": "object", "properties": {"action": {"type": "string", "enum": ["read", "write"]}, "text": {"type": "string"}}, "required": ["action"]}},
    {"name": "web_search", "description": "Search the internet via DuckDuckGo and return top results (when online).", "inputSchema": {"type": "object", "properties": {"query": {"type": "string"}}, "required": ["query"]}},
    {"name": "fetch_webpage", "description": "Fetch a URL and return readable text content.", "inputSchema": {"type": "object", "properties": {"url": {"type": "string"}}, "required": ["url"]}},
    {"name": "system_status", "description": "Get OS info, CPU, RAM, and disk free space.", "inputSchema": {"type": "object", "properties": {}}}
]

def read_docx(path):
    with zipfile.ZipFile(path, "r") as z:
        raw = z.read("word/document.xml").decode("utf-8", "ignore")
    txt = re.sub(r"</w:p>", "\n", raw)
    txt = re.sub(r"<w:tab\s*/>", "\t", txt)
    txt = html.unescape(re.sub(r"<[^>]+>", "", txt))
    return re.sub(r"\n{3,}", "\n\n", txt).strip()

def read_xlsx(path):
    with zipfile.ZipFile(path, "r") as z:
        shared = []
        if "xl/sharedStrings.xml" in z.namelist():
            root = ET.fromstring(z.read("xl/sharedStrings.xml"))
            for si in root:
                shared.append("".join(si.itertext()))
        out = []
        sheets = sorted(n for n in z.namelist() if re.match(r"^xl/worksheets/sheet\d+\.xml$", n))
        for s in sheets:
            out.append(f"=== {os.path.basename(s)} ===")
            sroot = ET.fromstring(z.read(s))
            rows = sroot.findall(".//{*}row")
            for idx, r in enumerate(rows):
                if idx >= 200:
                    out.append("... [truncated after 200 rows]")
                    break
                vals = []
                for c in r.findall("{*}c"):
                    t = c.attrib.get("t", "")
                    v = c.find("{*}v")
                    is_el = c.find("{*}is")
                    if t == "s" and v is not None and v.text:
                        i = int(v.text)
                        vals.append(shared[i] if 0 <= i < len(shared) else "")
                    elif is_el is not None:
                        vals.append("".join(is_el.itertext()))
                    elif v is not None and v.text:
                        vals.append(v.text)
                    else:
                        vals.append("")
                out.append(" | ".join(vals))
            out.append("")
        return "\n".join(out).strip()

def read_pdf(path):
    if shutil.which("pdftotext"):
        res = subprocess.run(["pdftotext", "-enc", "UTF-8", path, "-"], capture_output=True, text=True)
        if res.stdout.strip(): return res.stdout.strip()
    data = open(path, "rb").read()
    chunks = []
    for m in re.finditer(rb"stream\r?\n(.*?)\r?\nendstream", data, re.S):
        s = m.group(1)
        try: dec = zlib.decompress(s).decode("latin1", "ignore")
        except Exception: dec = s.decode("latin1", "ignore")
        for tm in re.finditer(r"\(([^()\\]*(?:\\.[^()\\]*)*)\)\s*Tj|\[(.*?)\]\s*TJ", dec):
            if tm.group(1) is not None: chunks.append(tm.group(1))
            elif tm.group(2): chunks.append("".join(re.findall(r"\(([^()\\]*(?:\\.[^()\\]*)*)\)", tm.group(2))))
    out = re.sub(r"\s+", " ", " ".join(chunks)).strip()
    return out if out else "PDF contains scanned images or custom font encoding."

def run_tool(name, args):
    if name == "list_directory":
        p = os.path.expanduser(args.get("path", "."))
        if not os.path.exists(p): return f"Directory not found: {p}"
        rows = []
        for entry in sorted(os.listdir(p)):
            fp = os.path.join(p, entry)
            if os.path.isdir(fp): rows.append(f"[DIR]  {entry}")
            else:
                sz = os.path.getsize(fp)
                rows.append(f"[FILE] {entry} ({sz/1048576:.2f} MB)" if sz >= 1048576 else f"[FILE] {entry} ({sz/1024:.1f} KB)")
        return "\n".join(rows) if rows else f"Directory is empty: {p}"
    elif name == "read_document":
        p = os.path.expanduser(args["path"])
        if not os.path.exists(p): return f"Document not found: {p}"
        ext = os.path.splitext(p)[1].lower()
        if ext == ".docx": txt = read_docx(p)
        elif ext == ".xlsx": txt = read_xlsx(p)
        elif ext == ".pdf": txt = read_pdf(p)
        else: txt = open(p, "r", encoding="utf-8", errors="ignore").read()
        return txt[:16000] + ("\n... [truncated]" if len(txt) > 16000 else "")
    elif name == "extract_archive":
        arch = os.path.expanduser(args["archive_path"])
        if not os.path.exists(arch): return f"Archive not found: {arch}"
        dest = os.path.expanduser(args.get("destination_path") or os.path.splitext(arch)[0])
        os.makedirs(dest, exist_ok=True)
        if arch.lower().endswith(".zip"):
            with zipfile.ZipFile(arch, "r") as z: z.extractall(dest)
        else:
            with tarfile.open(arch, "r:*") as t: t.extractall(dest)
        return f"Extracted to {dest}: " + ", ".join(os.listdir(dest)[:30])
    elif name == "create_archive":
        src = os.path.expanduser(args["source_path"])
        zp = os.path.expanduser(args["zip_path"])
        base = zp[:-4] if zp.lower().endswith(".zip") else zp
        out = shutil.make_archive(base, "zip", root_dir=os.path.dirname(src) or ".", base_dir=os.path.basename(src))
        return f"Archive created at: {out}"
    elif name == "save_memory":
        os.makedirs(MEM_DIR, exist_ok=True)
        store = json.loads(open(MEM_FILE, encoding="utf-8").read()) if os.path.exists(MEM_FILE) else {}
        k, v = args["key"], args.get("content", "").strip()
        if not v:
            store.pop(k, None)
            open(MEM_FILE, "w", encoding="utf-8").write(json.dumps(store, ensure_ascii=False, indent=2))
            return f"Deleted memory key: {k}"
        store[k] = {"content": v, "updated_at": datetime.now().strftime("%Y-%m-%d %H:%M:%S")}
        open(MEM_FILE, "w", encoding="utf-8").write(json.dumps(store, ensure_ascii=False, indent=2))
        return f"Saved permanent memory [{k}]."
    elif name == "recall_memory":
        if not os.path.exists(MEM_FILE): return "No permanent memories saved yet."
        store = json.loads(open(MEM_FILE, encoding="utf-8").read())
        q = (args.get("query") or "").lower()
        lines = [f"- [{k}] ({v.get(\"updated_at\",\"\")}): {v.get(\"content\",\"\")}" for k, v in store.items() if not q or q in k.lower() or q in v.get("content", "").lower()]
        return "\n".join(lines) if lines else "No matching memories found."
    elif name == "clipboard":
        act = args["action"]
        if sys.platform == "darwin":
            if act == "write":
                subprocess.run(["pbcopy"], input=args.get("text", ""), text=True, check=True)
                return "Copied to macOS clipboard."
            return subprocess.run(["pbpaste"], capture_output=True, text=True).stdout or "(Clipboard empty)"
        else:
            cmd_w = ["wl-copy"] if shutil.which("wl-copy") else (["xclip", "-selection", "clipboard"] if shutil.which("xclip") else None)
            cmd_r = ["wl-paste"] if shutil.which("wl-paste") else (["xclip", "-selection", "clipboard", "-o"] if shutil.which("xclip") else None)
            if act == "write" and cmd_w:
                subprocess.run(cmd_w, input=args.get("text", ""), text=True, check=True)
                return "Copied to clipboard."
            elif act == "read" and cmd_r:
                return subprocess.run(cmd_r, capture_output=True, text=True).stdout or "(Clipboard empty)"
            return "Clipboard utility (xclip/wl-clipboard) not installed on this Linux host."
    elif name == "web_search":
        q = urllib.parse.quote_plus(args["query"])
        req = urllib.request.Request(f"https://html.duckduckgo.com/html/?q={q}", headers={"User-Agent": "Mozilla/5.0"})
        raw = urllib.request.urlopen(req, timeout=12).read().decode("utf-8", "ignore")
        ms = re.findall(r"<a[^>]*class=\"result__a\"[^>]*href=\"([^\"]+)\"[^>]*>(.*?)</a>[\s\S]*?<a[^>]*class=\"result__snippet\"[^>]*>(.*?)</a>", raw)
        out = [f"{i}. {html.unescape(re.sub(r\"<[^>]+>\", \"\", t)).strip()}\n   URL: {html.unescape(u)}\n   {html.unescape(re.sub(r\"<[^>]+>\", \"\", s)).strip()}" for i, (u, t, s) in enumerate(ms[:6], 1)]
        return "\n\n".join(out) if out else "No results found."
    elif name == "fetch_webpage":
        req = urllib.request.Request(args["url"], headers={"User-Agent": "Mozilla/5.0"})
        raw = urllib.request.urlopen(req, timeout=15).read().decode("utf-8", "ignore")
        txt = re.sub(r"(?is)<(script|style|noscript)[^>]*>.*?</\1>", " ", raw)
        txt = re.sub(r"\s+", " ", html.unescape(re.sub(r"<[^>]+>", " ", txt))).strip()
        return txt[:8000]
    elif name == "system_status":
        du = shutil.disk_usage("/")
        return f"OS: {os.uname().sysname} {os.uname().machine}\nDisk Free: {du.free / (1024**3):.2f} GB"
    raise ValueError(f"Unknown tool: {name}")

for line in sys.stdin:
    line = line.strip()
    if not line: continue
    try: req = json.loads(line)
    except Exception: continue
    if "id" not in req: continue
    m, rid = req.get("method"), req["id"]
    try:
        if m == "initialize": res = {"protocolVersion": "2024-11-05", "capabilities": {"tools": {}}, "serverInfo": {"name": "local-ai-super-tools", "version": "1.1.0"}}
        elif m == "ping": res = {}
        elif m == "tools/list": res = {"tools": TOOLS}
        elif m == "tools/call": res = {"content": [{"type": "text", "text": str(run_tool(req["params"]["name"], req["params"].get("arguments") or {}))}], "isError": False}
        else:
            print(json.dumps({"jsonrpc": "2.0", "id": rid, "error": {"code": -32601, "message": m}}), flush=True)
            continue
        print(json.dumps({"jsonrpc": "2.0", "id": rid, "result": res}), flush=True)
    except Exception as e:
        print(json.dumps({"jsonrpc": "2.0", "id": rid, "result": {"content": [{"type": "text", "text": f"Error: {e}"}], "isError": True}}), flush=True)
'
fi
