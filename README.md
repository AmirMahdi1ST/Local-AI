<div align="center">

# 🚀 Local-AI Hub

### Zero-Dependency, Offline-First Multi-Model AI Workstation & Autonomous Super-Agent
**Run `.gguf` LLMs locally with Web Chat, 17 Autonomous Host + MCP Tools & VS Code Agent — No Ollama, No LM Studio, No Python, No Docker!**

[![Platform](https://img.shields.io/badge/Platform-Windows%20%7C%20macOS%20%7C%20Linux-blue)](#)
[![Engine](https://img.shields.io/badge/Powered%20by-llama.cpp-orange)](https://github.com/ggml-org/llama.cpp)
[![MCP](https://img.shields.io/badge/MCP-17%20Autonomous%20Tools-purple)](#)
[![Offline](https://img.shields.io/badge/100%25-Offline%20Ready-success)](#)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](./LICENSE)

[**🇬🇧 English Documentation**](#-english-documentation) • [**🇮🇷 راهنمای کامل فارسی**](#-راهنمای-فارسی)

</div>

---

## 🇬🇧 English Documentation

**Local-AI Hub** turns a single portable folder into a complete **Offline AI Workstation & Unrestricted Coding Super-Agent**:

- **Zero Bloat & Zero External Dependencies:** Uses only native OS shells (`PowerShell` on Windows, `Bash` on macOS/Linux) + portable `llama.cpp`. No Ollama, LM Studio, Docker, or Node.js required.
- **17 Built-in Autonomous Agent & MCP Tools:** Ships with a native cross-platform **Super-Tools MCP Server** (`mcp_super_tools.ps1` / `.sh`) alongside `llama-server --agent`, giving local models full access to:
  - **Filesystem & Codebase:** `list_directory`, `file_glob_search`, `grep_search`, `read_file`, `write_file`, `edit_file` (works across `.php`, `.cs`, `.py`, `.js`, `.sql`, and any file type).
  - **Office & PDF Documents:** `read_document` reads `.xlsx` Excel spreadsheets, `.docx` Word documents, `.pdf` files, and `.csv` tables natively without Microsoft Office installed!
  - **Persistent Cross-Chat Memory & Clipboard:** `save_memory` & `recall_memory` store notes/preferences permanently across sessions (`./memory/`), plus `clipboard` for live system clipboard read/write.
  - **Archives & OS Execution:** `extract_archive` (`.zip`, `.tar`, `.tar.gz`), `create_archive` (`.zip`), `exec_shell_command`, `system_status`, `get_info`.
  - **Live Web Access (when online):** `web_search` (DuckDuckGo) and `fetch_webpage` (clean HTML-to-text URL reader), with graceful offline fallback.
- **Drop-and-Go Multi-Model Router (`--models-max 1`):** Drop any number of `.gguf` models into `./models/`. Local-AI automatically discovers every model, exposes a live model switcher in the Web UI, and keeps **at most 1 model in RAM** so 8GB–16GB laptops never freeze.
- **32K `q8_0` KV Cache + Infinite Context Shift:** Configured with `-c 32768 -ctk q8_0 -ctv q8_0 --context-shift -n -1`, cutting KV cache RAM usage in half while sliding old context automatically so long sessions never hit context-limit errors.
- **Auto-Sync with VS Code (`Continue` Agent + MCP):** Automatically generates `~/.continue/config.yaml` with every local `.gguf` model **plus** the `Local Super Tools` MCP server pre-wired.
- **Patched Qwen2.5-Coder Tool Calling:** Includes `templates/qwen-coder-tools.jinja` to resolve the `<tool_call>` special-token quirk on quantized `Qwen2.5-Coder` GGUF models.

---

### ⚡ Quick Start (Windows / macOS / Linux)

1. **Clone the repository:**
   ```bash
   git clone https://github.com/AmirMahdi1ST/Local-AI.git
   cd Local-AI
   ```
2. **Drop at least one `.gguf` model into `./models/`:**
   *(Recommended: `qwen2.5-coder-7b-instruct-q4_k_m.gguf` or `qwen2.5-coder-3b-instruct-q4_k_m.gguf`)*
3. **Launch!** *(On the very first run, if `./bin` has no binary yet, it automatically downloads the official portable `llama.cpp` build for your OS and runs **100% offline** forever after!)*

   - **Windows:**
     - Double-click **`1-Start-AI-Fast.bat`** *(Fast Web Chat + VS Code Agent backend)*
     - Or double-click **`2-Start-Web-Agent.bat`** *(Full Unrestricted Browser Super-Agent with all 17 host + MCP tools)*
   - **macOS / Linux:**
     ```bash
     chmod +x *.sh bin/*.sh
     ./start-fast.sh    # Fast Web Chat + VS Code Agent backend
     # or:
     ./start-agent.sh   # Full Unrestricted Browser Super-Agent (all 17 tools)
     ```
4. **Open Browser or VS Code:**
   - **Web UI:** Automatically opens at **`http://127.0.0.1:8090`**
   - **VS Code Coding Agent:** Install [Continue](https://marketplace.visualstudio.com/items?itemName=Continue.continue), press `Ctrl+L` (`Cmd+L` on Mac), switch mode to **`Agent`**, and select your `(Local)` model!

---

### 🧰 Full Suite of 17 Autonomous Tools

| Category | Tool Name | Capability |
| :--- | :--- | :--- |
| **Directory & Search** | `list_directory` | Lists all files & subfolders (any extension) with human-readable sizes |
| **Directory & Search** | `file_glob_search` | Recursive wildcard search across directories |
| **Directory & Search** | `grep_search` | Fast regex/text search across source code files |
| **Code & Files** | `read_file` | Reads source code & text files (`.php`, `.cs`, `.py`, `.ts`, etc.) |
| **Code & Files** | `write_file` | Creates or overwrites files anywhere on disk |
| **Code & Files** | `edit_file` | Surgical line/block edits on existing files |
| **Office & PDF** | `read_document` | Extracts tables & text from `.xlsx` (Excel), `.docx` (Word), `.pdf`, and `.csv` |
| **Memory & Clipboard** | `save_memory` | Stores persistent facts/preferences across chats in `./memory/agent_memory.json` |
| **Memory & Clipboard** | `recall_memory` | Searches or recalls saved persistent memories from past chats |
| **Memory & Clipboard** | `clipboard` | Reads from or copies text directly into the OS clipboard |
| **Archives** | `extract_archive` | Extracts `.zip`, `.tar`, and `.tar.gz` archives |
| **Archives** | `create_archive` | Compresses files or folders into `.zip` archives |
| **System & Shell** | `exec_shell_command` | Unrestricted PowerShell / CMD / Bash command execution |
| **System & Shell** | `system_status` | Live OS, CPU, free/total RAM, and disk space diagnostics |
| **System & Shell** | `get_info` | Current timestamp and runtime environment info |
| **Web (Optional)** | `web_search` | Live DuckDuckGo search when internet is available |
| **Web (Optional)** | `fetch_webpage` | Fetches and cleans any HTTP/HTTPS webpage into readable text |

---

### 📂 Project Structure

```text
Local-AI/
├── models/                     # Drop any .gguf models here (auto-discovered on startup!)
├── memory/                     # Local persistent cross-chat agent memory (git-ignored for privacy)
├── bin/                        # Cross-platform setup, MCP servers & offline llama.cpp binaries
│   ├── auto_setup.ps1          # [Windows] Auto model discovery, presets & VS Code Continue + MCP sync
│   ├── auto_setup.sh           # [macOS/Linux] Auto model discovery, presets & VS Code Continue + MCP sync
│   ├── mcp_super_tools.ps1     # [Windows] Native JSON-RPC MCP server (Office/PDF, Memory, Clipboard, Web, Zip)
│   ├── mcp_super_tools.sh      # [macOS/Linux] Native JSON-RPC MCP server (Office/PDF, Memory, Clipboard, Web, Zip)
│   ├── install_engine.ps1      # [Windows] One-time portable llama.cpp downloader
│   └── install_engine.sh       # [macOS/Linux] One-time portable llama.cpp downloader
├── templates/
│   └── qwen-coder-tools.jinja  # Fixes native OpenAI tool_calls on quantized Qwen2.5-Coder models
├── 1-Start-AI-Fast.bat         # [Windows] Fast Web Chat + VS Code Continue Agent server
├── 2-Start-Web-Agent.bat       # [Windows] Full Unrestricted Browser Super-Agent (all 17 tools)
├── 3-Sync-VSCode-Models.bat    # [Windows] Manually re-sync ./models & MCP with VS Code Continue
├── start-fast.sh               # [macOS/Linux] Fast Web Chat + VS Code Continue Agent server
├── start-agent.sh              # [macOS/Linux] Full Unrestricted Browser Super-Agent (all 17 tools)
└── sync-vscode.sh              # [macOS/Linux] Manually re-sync ./models & MCP with VS Code Continue
```

### 💡 Recommended Model Sizes by System RAM

| System RAM | Recommended GGUF Quantization | Top Models |
| :--- | :--- | :--- |
| **8 GB** | `1.5B` – `4B` (`Q4_K_M`) | `Qwen2.5-Coder-3B-Instruct` / `Qwen3-4B` / `Gemma-3-4B-IT` |
| **12 GB – 16 GB** | `4B` – `8B` (`Q4_K_M` / `Q5_K_M`) | `Qwen2.5-Coder-7B-Instruct` / `Qwen3-8B` |
| **24 GB+** | `14B` – `32B` (`Q4_K_M`) | `Qwen2.5-Coder-14B-Instruct` / `Qwen2.5-Coder-32B-Instruct` |

---

<div dir="rtl">

## 🇮🇷 راهنمای فارسی

**Local-AI Hub** یک ایستگاه کاری **سبک، پرتابل، چندمدله و ۱۰۰٪ آفلاین** به همراه **سوپر-ایجنت ۱۷ ابزاری بدون محدودیت** برای اجرای مدل‌های هوش مصنوعی (`.gguf`) روی **ویندوز، مک و لینوکس** است — بدون نیاز به Ollama، بدون LM Studio، بدون Docker و بدون پیش‌نیازهای سنگین!

این پروژه طوری طراحی شده که حتی در صورت **قطع کامل اینترنت (اینترنت ملی)** یا انتقال پوشه روی فلش‌مموری، بدون نیاز به هیچ تنظیم دستی کار کند.

### ✨ امکانات و ۱۷ ابزار کامل ایجنت

شامل سرور بومی `Local Super Tools MCP` که چه در مرورگر و چه در VS Code به مدل قدرت کامل می‌دهد:

1. **مدیریت پوشه‌ها و سورس‌کد (`list_directory`، `file_glob_search`، `grep_search`):**
   لیست دقیق فایل‌ها با هر پسوندی (`.php`, `.cs`, `.zip`, `.xlsx`, ...) و جستجوی سریع داخل کل کدهای پروژه.
2. **خواندن، ساختن و ویرایش کد (`read_file`، `write_file`، `edit_file`):**
   ایجاد و ویرایش خط‌به‌خط فایل‌های برنامه‌نویسی در تمام درایوهای سیستم.
3. **خواندن مستقیم فایل‌های آفیس و اسناد (`read_document`):**
   استخراج مستقیم جدول‌ها و متن فارسی/انگلیسی از فایل‌های **اکسل (`.xlsx`)**، **ورد (`.docx`)**، **پی‌دی‌اف (`.pdf`)** و `.csv` بدون نیاز به نصب بودن برنامه آفیس!
4. **حافظه دائمی بین چت‌ها (`save_memory` و `recall_memory`):**
   ذخیره همیشگی نکات مهم، تنظیمات پروژه‌ها و سلیقه شما در پوشه خصوصی `memory/` تا حتی در چت‌های جدید و روزهای بعد هم فراموش نشود!
5. **ارتباط مستقیم با کلیپ‌بورد سیستم (`clipboard`):**
   خواندن متنی که کپی کرده‌اید یا کپی کردن مستقیم خروجی کد به کلیپ‌بورد ویندوز/مک/لینوکس.
6. **مدیریت فایل‌های فشرده (`extract_archive` و `create_archive`):**
   باز کردن فایل‌های `.zip` / `.tar.gz` و فشرده‌سازی پوشه‌ها به `.zip`.
7. **اجرای کامل دستورات سیستم و وضعیت سخت‌افزار (`exec_shell_command`، `system_status`، `get_info`):**
   اجرای آزادانه دستورات PowerShell / CMD / Bash به همراه مانیتورینگ زنده رم آزاد و فضای خالی درایوها.
8. **جستجو و وب‌گردی زنده (`web_search` و `fetch_webpage`):**
   جستجو در اینترنت و خواندن متن صفحات وب هر زمان که اینترنت متصل باشد!

---

### 🚀 راهنمای شروع سریع

#### ۱. در ویندوز (Windows)
1. فایل‌های مدل خود (با پسوند `.gguf`) را داخل پوشه `models\` قرار دهید.
2. یکی از دو راه‌انداز زیر را اجرا کنید:
   * **`1-Start-AI-Fast.bat`:** چت فوق‌سریع در مرورگر (پاسخ‌دهی ۱ تا ۳ ثانیه) + سرور ایجنت و MCP برای **VS Code Continue**.
   * **`2-Start-Web-Agent.bat`:** حالت **سوپر-ایجنت مستقیم داخل مرورگر** با هر **۱۷ ابزار** فعال (دسترسی کامل به شل، فایل‌ها، اکسل/ورد/PDF، حافظه دائمی، کلیپ‌بورد، زیپ و وب).
3. مرورگر به صورت خودکار آدرس **`http://127.0.0.1:8090`** را باز می‌کند!

#### ۲. در مک و لینوکس (macOS & Linux)
1. مدل‌های `.gguf` خود را داخل پوشه `models/` کپی کنید.
2. در ترمینال اجرا کنید:
   ```bash
   chmod +x *.sh bin/*.sh
   ./start-fast.sh    # چت سریع + سرور VS Code
   # یا برای سوپر-ایجنت ۱۷ ابزاری در مرورگر:
   ./start-agent.sh
   ```

---

### 🔄 اضافه کردن مدل‌های جدید در زمان قطع اینترنت (اینترنت ملی)
1. کافی است فایل `.gguf` جدید را کپی کنید داخل پوشه `models/`.
2. فایل `1-Start-AI-Fast.bat` یا `2-Start-Web-Agent.bat` (در مک/لینوکس `./start-fast.sh`) را اجرا کنید.
3. بدون هیچ دستکاری در کدها، مدل جدید هم به منوی چت مرورگر و هم به لیست افزونه **Continue** در VS Code اضافه می‌شود و با قابلیت `--models-max 1` هر بار فقط یک مدل در رم می‌ماند!

---

### 📊 بهترین مدل‌های پیشنهادی بر اساس رم سیستم شما

| مقدار رم سیستم | سایز پیشنهادی مدل (`Q4_K_M`) | بهترین مدل‌های پیشنهادی |
| :--- | :--- | :--- |
| **۸ گیگابایت** | `1.5B` تا `4B` | `Qwen2.5-Coder-3B-Instruct` / `Qwen3-4B` / `Gemma-3-4B-IT` |
| **۱۲ تا ۱۶ گیگابایت** | `4B` تا `8B` | **`Qwen2.5-Coder-7B-Instruct`** (بهترین برای ایجنت کدنویسی) / `Qwen3-8B` |
| **۲۴ گیگابایت به بالا** | `14B` تا `32B` | `Qwen2.5-Coder-14B-Instruct` / `Qwen2.5-Coder-32B-Instruct` |

</div>

---

## 📄 License

Released under the [MIT License](./LICENSE). Built with ❤️ by [AMIR MAHDI (AmirMahdi1ST)](https://github.com/AmirMahdi1ST) for offline freedom.
