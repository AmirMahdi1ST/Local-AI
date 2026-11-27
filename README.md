<div align="center">

# 🚀 Local-AI Hub

### Zero-Dependency, Offline-First Multi-Model AI Server & Coding Agent
**Run `.gguf` LLMs locally with Web Chat + VS Code Coding Agent — No Ollama, No LM Studio, No Python, No Docker!**

[![Platform](https://img.shields.io/badge/Platform-Windows%20%7C%20macOS%20%7C%20Linux-blue)](#)
[![Engine](https://img.shields.io/badge/Powered%20by-llama.cpp-orange)](https://github.com/ggml-org/llama.cpp)
[![Offline](https://img.shields.io/badge/100%25-Offline%20Ready-success)](#)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](./LICENSE)

[**🇬🇧 English Documentation**](#-english-documentation) • [**🇮🇷 راهنمای کامل فارسی**](#-راهنمای-فارسی)

</div>

---

## 🇬🇧 English Documentation

**Local-AI Hub** turns a single portable folder into a complete **Offline AI Workstation** for chatting and agentic coding:
- **Zero Bloat & Zero Dependencies:** Uses only native OS shells (PowerShell on Windows, Bash on macOS/Linux) + portable `llama.cpp`. No Python, Node.js, Docker, Ollama, or LM Studio required.
- **Drop-and-Go Multi-Model Router:** Drop any number of `.gguf` models into `./models/`. On startup, Local-AI automatically discovers every model, exposes a model switcher in the Web UI, and keeps **at most 1 model in RAM (`--models-max 1`)** so 8GB–16GB laptops never freeze.
- **Auto-Sync with VS Code (`Continue` Agent):** Automatically generates `~/.continue/config.yaml` with full OpenAI-compatible **Tool Calling (`tool_use`)** for every `.gguf` model in your `./models/` folder.
- **Built-in Qwen2.5-Coder Tool-Call Fix:** Includes a patched Jinja template (`templates/qwen-coder-tools.jinja`) that fixes the `<tool_call>` special-token quirk on quantized `Qwen2.5-Coder` GGUF models so agent tool calls work reliably out of the box.
- **Cross-Platform Hardware Smart Defaults:** Automatically enables Apple Silicon **Metal GPU** offload on macOS (`arm64`) and clean multi-threaded CPU execution on Windows & Linux.

### ⚡ Quick Start (Windows / macOS / Linux)

1. **Clone the repository:**
   ```bash
   git clone https://github.com/AmirMahdi1ST/Local-AI.git
   cd Local-AI
   ```
2. **Drop at least one `.gguf` model into `./models/`:**
   *(Example: `qwen2.5-coder-3b-instruct-q4_k_m.gguf` from Hugging Face)*
3. **Launch!** *(On the very first run, it automatically downloads the portable `llama.cpp` binary for your OS into `./bin/`, and works **100% offline** forever after!)*

   - **Windows:** Double-click **`1-Start-AI-Fast.bat`**
   - **macOS / Linux:**
     ```bash
     chmod +x *.sh bin/*.sh
     ./start-fast.sh
     ```
4. **Use via Browser or VS Code:**
   - **Web Chat UI:** Automatically opens at **`http://127.0.0.1:8090`**
   - **VS Code Coding Agent:** Install the [Continue](https://marketplace.visualstudio.com/items?itemName=Continue.continue) extension in VS Code, press `Ctrl+L` (`Cmd+L` on Mac), switch mode to **`Agent`**, and pick your `(Local)` model!

### 📂 Project Structure

```text
Local-AI/
├── models/                     # Drop any .gguf models here (auto-discovered!)
├── bin/                        # Auto-setup & portable engine installer scripts (+ offline binaries)
│   ├── auto_setup.ps1          # Windows native model discovery & VS Code Continue sync
│   ├── auto_setup.sh           # macOS/Linux native model discovery & VS Code Continue sync
│   ├── install_engine.ps1      # One-time llama.cpp downloader for Windows
│   ├── install_engine.sh       # One-time llama.cpp downloader for macOS & Linux
│   ├── mcp_super_tools.ps1     # Native Windows MCP server (Web search, URL reader, Zip/Unzip, Dir list, System info)
│   └── mcp_super_tools.sh      # Native macOS/Linux MCP server (Web search, URL reader, Zip/Unzip, Dir list, System info)
├── templates/
│   └── qwen-coder-tools.jinja  # Fixes native OpenAI tool_calls on quantized Qwen2.5-Coder models
├── 1-Start-AI-Fast.bat         # [Windows] Fast Web Chat + VS Code Coding Agent server
├── 2-Start-Web-Agent.bat       # [Windows] Browser UI with built-in file read/write agent tools
├── 3-Sync-VSCode-Models.bat    # [Windows] Re-sync ./models with VS Code Continue
├── start-fast.sh               # [macOS/Linux] Fast Web Chat + VS Code Coding Agent server
├── start-agent.sh              # [macOS/Linux] Browser UI with built-in file read/write agent tools
└── sync-vscode.sh              # [macOS/Linux] Re-sync ./models with VS Code Continue
```

### 💡 Recommended Model Sizes by RAM

| System RAM | Recommended GGUF Quantization | Best Coding Models |
| :--- | :--- | :--- |
| **8 GB** | `1.5B` – `3B` (`Q4_K_M`) | `Qwen2.5-Coder-3B-Instruct-Q4_K_M` |
| **12 GB – 16 GB** | `3B` – `7B` (`Q4_K_M` / `Q5_K_M`) | `Qwen2.5-Coder-3B` / `Qwen2.5-Coder-7B` |
| **24 GB+** | `14B` – `32B` (`Q4_K_M`) | `Qwen2.5-Coder-14B` / `Qwen2.5-Coder-32B` |

---

<div dir="rtl">

## 🇮🇷 راهنمای فارسی

**Local-AI Hub** یک پکیج **سبک، پرتابل و ۱۰۰٪ آفلاین** برای اجرای مدل‌های هوش مصنوعی (`.gguf`) روی **ویندوز، مک و لینوکس** است — بدون نیاز به Ollama، بدون LM Studio، بدون Docker و حتی بدون نیاز به نصب Python!

این پروژه طوری طراحی شده که حتی در صورت **قطع کامل اینترنت (اینترنت ملی)** یا جابه‌جایی پوشه با فلش‌مموری، بدون نیاز به دستکاری کدها کار کند.

### ✨ ویژگی‌های کلیدی
* **شناسایی خودکار مدل‌ها (Drop & Play):** هر تعداد فایل `.gguf` دارید، فقط کپی کنید داخل پوشه `models/`. اسکریپت به صورت خودکار همه آن‌ها را شناسایی می‌کند!
* **مدیریت هوشمند رم (`--models-max 1`):** در صفحه چت مرورگر می‌توانید بین تمام مدل‌هایتان جابه‌جا شوید؛ به محض انتخاب مدل جدید، مدل قبلی خودکار از رم خالی می‌شود تا سیستم‌های ۸ یا ۱۲ گیگابایتی هنگ نکنند.
* **اتصال خودکار به ایجنت کدنویسی VS Code:** تمام مدل‌های پوشه `models/` به صورت خودکار داخل تنظیمات افزونه **Continue** در VS Code ثبت می‌شوند تا بتوانید در حالت **Agent** از هوش مصنوعی برای ساخت و ویرایش فایل‌های پروژه‌تان استفاده کنید.
* **رفع باگ Tool Calling در مدل‌های Qwen-Coder:** دارای قالب اختصاصی `qwen-coder-tools.jinja` برای کارکرد دقیق ابزارهای ایجنت روی نسخه‌های کم‌حجم مثل `3B`.
* **مولتی‌پلتفرم واقعی:** قابل اجرا روی **Windows**، **macOS** (با پشتیبانی خودکار از گرافیک Metal در مک‌های سری M1/M2/M3/M4) و **Linux**.

---

### 🚀 راهنمای شروع سریع

#### ۱. در ویندوز (Windows)
1. فایل‌های مدل خود (با پسوند `.gguf`) را داخل پوشه `models\` کپی کنید.
2. روی فایل **`1-Start-AI-Fast.bat`** دبل‌کلیک کنید.
   *(اگر بار اولی است که پروژه را از گیت‌هاب دانلود کرده‌اید و پوشه `bin` خالی است، اسکریپت به صورت خودکار موتور سبک `llama.cpp` را دانلود می‌کند و از دفعه بعد ۱۰۰٪ آفلاین اجرا می‌شود).*
3. مرورگر به صورت خودکار روی آدرس **`http://127.0.0.1:8090`** باز می‌شود!

#### ۲. در مک و لینوکس (macOS & Linux)
1. مدل‌های `.gguf` خود را داخل پوشه `models/` قرار دهید.
2. در ترمینال دستورات زیر را اجرا کنید:
   ```bash
   chmod +x *.sh bin/*.sh
   ./start-fast.sh
   ```
3. مرورگر به صورت خودکار آدرس **`http://127.0.0.1:8090`** را باز می‌کند.

---

### 🛠️ تفاوت فایل‌های راه‌انداز چیست؟

* **`1-Start-AI-Fast.bat` / `./start-fast.sh` (پیشنهادی برای استفاده روزمره):**
  چت مرورگر در **۱ تا ۳ ثانیه** پاسخ می‌دهد و همزمان به عنوان سرور ایجنت برای **VS Code (افزونه Continue)** کار می‌کند.
* **`2-Start-Web-Agent.bat` / `./start-agent.sh`:**
  مخصوص زمانی که VS Code ندارید و می‌خواهید داخل **خودِ مرورگر** به مدل تمام ابزارهای ایجنت (لیست کردن پوشه‌ها، جستجو، خواندن/نوشتن فایل و اجرای دستورات) را بدهید.
* **`3-Sync-VSCode-Models.bat` / `./sync-vscode.sh`:**
  هر زمان مدل جدیدی به پوشه `models` اضافه کردید، لیست مدل‌های افزونه Continue در VS Code را آپدیت می‌کند (البته فایل‌های Start هم در ابتدای اجرا خودکار این کار را انجام می‌دهند).

---

### 💻 استفاده به عنوان Agent برنامه‌نویسی در VS Code
1. مطمئن شوید سرور (`1-Start-AI-Fast.bat` یا `./start-fast.sh`) در پس‌زمینه روشن است.
2. در VS Code افزونه **Continue** را نصب کنید و کلید `Ctrl + L` (در مک `Cmd + L`) را بزنید.
3. در کادر چت، حالت را روی **`Agent`** قرار دهید و یکی از مدل‌های `(Local)` خود را انتخاب کنید.
4. به فارسی یا انگلیسی بگویید چه کدی بنویسد یا کدام فایل پروژه را ویرایش کند!

> **نکته:** هنگام ارسال **اولین پیام** به هر مدل، حدود ۱۵ تا ۲۵ ثانیه زمان می‌برد تا مدل از هارد وارد رم شود؛ از پیام دوم به بعد پاسخ‌دهی بلافاصله انجام می‌شود.

</div>

---

## 📄 License

Released under the [MIT License](./LICENSE). Built with ❤️ for offline freedom.
