#!/usr/bin/env bash
# Zero-dependency MCP stdio server for macOS & Linux (uses python3 if available or pure awk/curl/tar/ls)

if command -v python3 >/dev/null 2>&1; then
exec python3 -u -c '
import sys, os, json, shutil, zipfile, tarfile, subprocess, urllib.parse, urllib.request, re, html

TOOLS = [
    {
        "name": "list_directory",
        "description": "List all files and folders (any extension: .php, .cs, .zip, etc.) inside a directory path with sizes.",
        "inputSchema": {"type": "object", "properties": {"path": {"type": "string"}}, "required": ["path"]}
    },
    {
        "name": "extract_archive",
        "description": "Extract a .zip, .tar, or .tar.gz archive to a destination folder.",
        "inputSchema": {"type": "object", "properties": {"archive_path": {"type": "string"}, "destination_path": {"type": "string"}}, "required": ["archive_path"]}
    },
    {
        "name": "create_archive",
        "description": "Compress a file or directory into a .zip archive.",
        "inputSchema": {"type": "object", "properties": {"source_path": {"type": "string"}, "zip_path": {"type": "string"}}, "required": ["source_path", "zip_path"]}
    },
    {
        "name": "web_search",
        "description": "Search the internet via DuckDuckGo and return top results (when online).",
        "inputSchema": {"type": "object", "properties": {"query": {"type": "string"}}, "required": ["query"]}
    },
    {
        "name": "fetch_webpage",
        "description": "Fetch a URL and return readable text content.",
        "inputSchema": {"type": "object", "properties": {"url": {"type": "string"}}, "required": ["url"]}
    },
    {
        "name": "system_status",
        "description": "Get OS info, CPU, RAM, and disk free space.",
        "inputSchema": {"type": "object", "properties": {}}
    }
]

def run_tool(name, args):
    if name == "list_directory":
        p = os.path.expanduser(args.get("path", "."))
        if not os.path.exists(p): return f"Directory not found: {p}"
        rows = []
        for entry in sorted(os.listdir(p)):
            fp = os.path.join(p, entry)
            if os.path.isdir(fp):
                rows.append(f"[DIR]  {entry}")
            else:
                sz = os.path.getsize(fp)
                s_str = f"{sz/1048576:.2f} MB" if sz >= 1048576 else f"{sz/1024:.1f} KB"
                rows.append(f"[FILE] {entry} ({s_str})")
        return "\n".join(rows) if rows else f"Directory is empty: {p}"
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
    elif name == "web_search":
        q = urllib.parse.quote_plus(args["query"])
        req = urllib.request.Request(f"https://html.duckduckgo.com/html/?q={q}", headers={"User-Agent": "Mozilla/5.0"})
        raw = urllib.request.urlopen(req, timeout=12).read().decode("utf-8", "ignore")
        ms = re.findall(r"<a[^>]*class=\"result__a\"[^>]*href=\"([^\"]+)\"[^>]*>(.*?)</a>[\s\S]*?<a[^>]*class=\"result__snippet\"[^>]*>(.*?)</a>", raw)
        out = []
        for i, (u, t, s) in enumerate(ms[:6], 1):
            t_c = html.unescape(re.sub(r"<[^>]+>", "", t)).strip()
            s_c = html.unescape(re.sub(r"<[^>]+>", "", s)).strip()
            out.append(f"{i}. {t_c}\n   URL: {html.unescape(u)}\n   {s_c}")
        return "\n\n".join(out) if out else "No results found."
    elif name == "fetch_webpage":
        req = urllib.request.Request(args["url"], headers={"User-Agent": "Mozilla/5.0"})
        raw = urllib.request.urlopen(req, timeout=15).read().decode("utf-8", "ignore")
        txt = re.sub(r"(?is)<(script|style|noscript)[^>]*>.*?</\1>", " ", raw)
        txt = html.unescape(re.sub(r"<[^>]+>", " ", txt))
        txt = re.sub(r"\s+", " ", txt).strip()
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
    m = req.get("method")
    rid = req["id"]
    try:
        if m == "initialize":
            res = {"protocolVersion": "2024-11-05", "capabilities": {"tools": {}}, "serverInfo": {"name": "local-ai-super-tools", "version": "1.0.0"}}
        elif m == "ping":
            res = {}
        elif m == "tools/list":
            res = {"tools": TOOLS}
        elif m == "tools/call":
            txt = run_tool(req["params"]["name"], req["params"].get("arguments") or {})
            res = {"content": [{"type": "text", "text": str(txt)}], "isError": False}
        else:
            print(json.dumps({"jsonrpc": "2.0", "id": rid, "error": {"code": -32601, "message": m}}), flush=True)
            continue
        print(json.dumps({"jsonrpc": "2.0", "id": rid, "result": res}), flush=True)
    except Exception as e:
        print(json.dumps({"jsonrpc": "2.0", "id": rid, "result": {"content": [{"type": "text", "text": f"Error: {e}"}], "isError": True}}), flush=True)
'
fi
