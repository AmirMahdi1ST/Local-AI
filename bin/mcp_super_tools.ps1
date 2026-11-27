$ErrorActionPreference = "Stop"
[Console]::InputEncoding  = [System.Text.UTF8Encoding]::new($false)
[Console]::OutputEncoding = [System.Text.UTF8Encoding]::new($false)
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

$BaseDir    = Split-Path -Parent $PSScriptRoot
$MemoryDir  = Join-Path $BaseDir "memory"
$MemoryFile = Join-Path $MemoryDir "agent_memory.json"
$Utf8NoBom  = [System.Text.UTF8Encoding]::new($false)

function Send-JsonRpc($Obj) {
    $Json = $Obj | ConvertTo-Json -Depth 15 -Compress
    [Console]::Out.WriteLine($Json)
    [Console]::Out.Flush()
}

$ToolsList = @(
    @{
        name = "list_directory"
        description = "List all files and folders (any extension: .php, .cs, .xlsx, .pdf, .zip, etc.) inside a directory path with sizes."
        inputSchema = @{
            type = "object"
            properties = @{
                path = @{ type = "string"; description = "Absolute directory path (e.g. F:/MyFolder)" }
            }
            required = @("path")
        }
    },
    @{
        name = "read_document"
        description = "Read text/tables from Office & document files (.xlsx Excel, .docx Word, .pdf, .csv)."
        inputSchema = @{
            type = "object"
            properties = @{
                path = @{ type = "string"; description = "Path to .xlsx, .docx, .pdf, or .csv file" }
            }
            required = @("path")
        }
    },
    @{
        name = "extract_archive"
        description = "Extract a .zip, .tar, or .tar.gz archive to a destination folder."
        inputSchema = @{
            type = "object"
            properties = @{
                archive_path = @{ type = "string"; description = "Path to archive file" }
                destination_path = @{ type = "string"; description = "Destination directory (optional)" }
            }
            required = @("archive_path")
        }
    },
    @{
        name = "create_archive"
        description = "Compress a file or directory into a .zip archive."
        inputSchema = @{
            type = "object"
            properties = @{
                source_path = @{ type = "string"; description = "File or directory to compress" }
                zip_path = @{ type = "string"; description = "Output .zip file path" }
            }
            required = @("source_path", "zip_path")
        }
    },
    @{
        name = "save_memory"
        description = "Save an important note, user preference, or project fact permanently across all future chats."
        inputSchema = @{
            type = "object"
            properties = @{
                key = @{ type = "string"; description = "Short topic/key name (e.g. user_stack)" }
                content = @{ type = "string"; description = "Information to remember (leave empty to delete key)" }
            }
            required = @("key", "content")
        }
    },
    @{
        name = "recall_memory"
        description = "Read permanent notes/memories saved from previous chats."
        inputSchema = @{
            type = "object"
            properties = @{
                query = @{ type = "string"; description = "Optional keyword filter (omit to list all memories)" }
            }
        }
    },
    @{
        name = "clipboard"
        description = "Read from or write text to the system clipboard."
        inputSchema = @{
            type = "object"
            properties = @{
                action = @{ type = "string"; enum = @("read", "write"); description = "'read' or 'write'" }
                text = @{ type = "string"; description = "Text to copy when action is 'write'" }
            }
            required = @("action")
        }
    },
    @{
        name = "web_search"
        description = "Search the internet via DuckDuckGo and return top results (when online)."
        inputSchema = @{
            type = "object"
            properties = @{
                query = @{ type = "string"; description = "Search query" }
            }
            required = @("query")
        }
    },
    @{
        name = "fetch_webpage"
        description = "Fetch a URL from the web or localhost and return readable text content."
        inputSchema = @{
            type = "object"
            properties = @{
                url = @{ type = "string"; description = "HTTP/HTTPS URL to read" }
            }
            required = @("url")
        }
    },
    @{
        name = "system_status"
        description = "Get OS info, CPU, free/total RAM, and available disk drives."
        inputSchema = @{
            type = "object"
            properties = @{}
        }
    }
)

function Read-DocxText($FilePath) {
    $Zip = [System.IO.Compression.ZipFile]::OpenRead($FilePath)
    try {
        $Entry = $Zip.GetEntry("word/document.xml")
        if (-not $Entry) { return "Invalid .docx file (word/document.xml not found)." }
        $Sr = New-Object System.IO.StreamReader($Entry.Open(), [System.Text.Encoding]::UTF8)
        $XmlRaw = $Sr.ReadToEnd()
        $Sr.Close()
        $Text = $XmlRaw -replace '</w:p>', "`n" -replace '<w:tab\s*/>', "`t" -replace '<[^>]+>', ''
        $Text = [System.Net.WebUtility]::HtmlDecode($Text)
        return ($Text -replace "(`r?`n){3,}", "`n`n").Trim()
    } finally {
        $Zip.Dispose()
    }
}

function Read-XlsxText($FilePath) {
    $Zip = [System.IO.Compression.ZipFile]::OpenRead($FilePath)
    try {
        $Shared = New-Object System.Collections.Generic.List[string]
        $SsEntry = $Zip.GetEntry("xl/sharedStrings.xml")
        if ($SsEntry) {
            $Sr = New-Object System.IO.StreamReader($SsEntry.Open(), [System.Text.Encoding]::UTF8)
            [xml]$SsXml = $Sr.ReadToEnd()
            $Sr.Close()
            foreach ($Si in $SsXml.sst.si) {
                if ($null -ne $Si.t) {
                    if ($Si.t -is [string]) { $Shared.Add($Si.t) } else { $Shared.Add($Si.t.InnerText) }
                } elseif ($Si.r) {
                    $Parts = foreach ($Run in $Si.r) { if ($Run.t -is [string]) { $Run.t } else { $Run.t.InnerText } }
                    $Shared.Add(($Parts -join ""))
                } else {
                    $Shared.Add("")
                }
            }
        }

        $Out = New-Object System.Collections.Generic.List[string]
        $SheetEntries = $Zip.Entries | Where-Object { $_.FullName -match '^xl/worksheets/sheet\d+\.xml$' } | Sort-Object FullName
        foreach ($Se in $SheetEntries) {
            $Out.Add("=== $($Se.Name) ===")
            $Sr = New-Object System.IO.StreamReader($Se.Open(), [System.Text.Encoding]::UTF8)
            [xml]$SheetXml = $Sr.ReadToEnd()
            $Sr.Close()
            $Rows = $SheetXml.worksheet.sheetData.row
            $RowCount = 0
            foreach ($Row in $Rows) {
                $RowCount++
                if ($RowCount -gt 200) {
                    $Out.Add("... [truncated after 200 rows]")
                    break
                }
                $Cells = New-Object System.Collections.Generic.List[string]
                foreach ($C in $Row.c) {
                    $Val = ""
                    if ($C.t -eq "s" -and $null -ne $C.v) {
                        $Idx = [int]$C.v
                        if ($Idx -ge 0 -and $Idx -lt $Shared.Count) { $Val = $Shared[$Idx] }
                    } elseif ($C.t -eq "inlineStr" -and $C.is) {
                        $Val = $C.is.InnerText
                    } elseif ($null -ne $C.v) {
                        $Val = [string]$C.v
                    }
                    $Cells.Add($Val)
                }
                $Out.Add(($Cells -join " | "))
            }
            $Out.Add("")
        }
        return ($Out -join "`n").Trim()
    } finally {
        $Zip.Dispose()
    }
}

function Read-PdfText($FilePath) {
    $PdfToText = Get-Command pdftotext -ErrorAction SilentlyContinue
    if ($PdfToText) {
        $TmpTxt = [System.IO.Path]::GetTempFileName()
        try {
            & $PdfToText.Source -enc UTF-8 $FilePath $TmpTxt 2>$null
            $Res = [System.IO.File]::ReadAllText($TmpTxt, [System.Text.Encoding]::UTF8).Trim()
            if ($Res) { return $Res }
        } finally {
            Remove-Item $TmpTxt -Force -ErrorAction SilentlyContinue
        }
    }

    $Bytes = [System.IO.File]::ReadAllBytes($FilePath)
    $Latin = [System.Text.Encoding]::GetEncoding("ISO-8859-1")
    $Raw   = $Latin.GetString($Bytes)
    $Chunks = New-Object System.Collections.Generic.List[string]

    $StreamRegex = [regex]'(?s)stream\r?\n(.*?)\r?\nendstream'
    foreach ($M in $StreamRegex.Matches($Raw)) {
        $SData = $Latin.GetBytes($M.Groups[1].Value)
        $Decoded = $M.Groups[1].Value
        if ($SData.Length -gt 2) {
            try {
                # Skip 2-byte zlib header for DeflateStream
                $Ms = New-Object System.IO.MemoryStream($SData, 2, ($SData.Length - 2))
                $Ds = New-Object System.IO.Compression.DeflateStream($Ms, [System.IO.Compression.CompressionMode]::Decompress)
                $Sr = New-Object System.IO.StreamReader($Ds, $Latin)
                $Decoded = $Sr.ReadToEnd()
                $Sr.Close()
            } catch {}
        }
        foreach ($Tm in [regex]::Matches($Decoded, '\(([^()\\]*(?:\\.[^()\\]*)*)\)\s*Tj|\[(.*?)\]\s*TJ')) {
            if ($Tm.Groups[1].Success) {
                $Chunks.Add($Tm.Groups[1].Value)
            } elseif ($Tm.Groups[2].Success) {
                $Parts = foreach ($Sub in [regex]::Matches($Tm.Groups[2].Value, '\(([^()\\]*(?:\\.[^()\\]*)*)\)')) { $Sub.Groups[1].Value }
                if ($Parts) { $Chunks.Add(($Parts -join "")) }
            }
        }
    }
    $Out = (($Chunks -join " ") -replace '\\n', "`n" -replace '\\r', '' -replace '\\\(', '(' -replace '\\\)', ')' -replace '\s+', ' ').Trim()
    if (-not $Out) { return "PDF contains scanned images or custom font encoding without plain text layer." }
    return $Out
}

function Invoke-SuperTool($Name, $ArgsObj) {
    switch ($Name) {
        "list_directory" {
            $Target = ($ArgsObj.path -replace '/', '\')
            if (-not (Test-Path -LiteralPath $Target)) { return "Directory not found: $Target" }
            $Items = Get-ChildItem -LiteralPath $Target -Force | Select-Object @{
                N='Type'; E={ if ($_.PSIsContainer) { '[DIR]' } else { '[FILE]' } }
            }, Name, @{
                N='Size'; E={ if ($_.PSIsContainer) { '-' } elseif ($_.Length -ge 1MB) { "$([Math]::Round($_.Length/1MB,2)) MB" } else { "$([Math]::Round($_.Length/1KB,1)) KB" } }
            }
            if (-not $Items) { return "Directory is empty: $Target" }
            return ($Items | Format-Table -AutoSize | Out-String).Trim()
        }
        "read_document" {
            $DocPath = ($ArgsObj.path -replace '/', '\')
            if (-not (Test-Path -LiteralPath $DocPath)) { return "Document not found: $DocPath" }
            $Ext = [System.IO.Path]::GetExtension($DocPath).ToLowerInvariant()
            $Txt = switch ($Ext) {
                ".docx" { Read-DocxText $DocPath }
                ".xlsx" { Read-XlsxText $DocPath }
                ".pdf"  { Read-PdfText  $DocPath }
                default { [System.IO.File]::ReadAllText($DocPath, [System.Text.Encoding]::UTF8) }
            }
            if ($Txt.Length -gt 16000) { $Txt = $Txt.Substring(0, 16000) + "`n... [truncated at 16,000 chars]" }
            return $Txt
        }
        "extract_archive" {
            $Arch = ($ArgsObj.archive_path -replace '/', '\')
            if (-not (Test-Path -LiteralPath $Arch)) { return "Archive not found: $Arch" }
            $Dest = if ($ArgsObj.destination_path) { ($ArgsObj.destination_path -replace '/', '\') } else {
                Join-Path (Split-Path -Parent $Arch) ([System.IO.Path]::GetFileNameWithoutExtension($Arch))
            }
            New-Item -ItemType Directory -Force -Path $Dest | Out-Null
            if ($Arch -match '\.zip$') { Expand-Archive -LiteralPath $Arch -DestinationPath $Dest -Force }
            else { & tar.exe -xf $Arch -C $Dest }
            $Extracted = (Get-ChildItem -LiteralPath $Dest -Force | Select-Object -First 30 -ExpandProperty Name) -join ", "
            return "Successfully extracted to: $Dest`nContents: $Extracted"
        }
        "create_archive" {
            $Src = ($ArgsObj.source_path -replace '/', '\')
            $Zip = ($ArgsObj.zip_path -replace '/', '\')
            if (-not (Test-Path -LiteralPath $Src)) { return "Source path not found: $Src" }
            Compress-Archive -LiteralPath $Src -DestinationPath $Zip -Force
            return "Archive created at: $Zip"
        }
        "save_memory" {
            New-Item -ItemType Directory -Force -Path $MemoryDir | Out-Null
            $Store = @{}
            if (Test-Path -LiteralPath $MemoryFile) {
                $RawMem = [System.IO.File]::ReadAllText($MemoryFile, [System.Text.Encoding]::UTF8)
                if ($RawMem.Trim()) {
                    $Parsed = $RawMem | ConvertFrom-Json
                    foreach ($P in $Parsed.PSObject.Properties) { $Store[$P.Name] = $P.Value }
                }
            }
            $Key = [string]$ArgsObj.key
            $Val = [string]$ArgsObj.content
            if ([string]::IsNullOrWhiteSpace($Val)) {
                $Store.Remove($Key) | Out-Null
                [System.IO.File]::WriteAllText($MemoryFile, ($Store | ConvertTo-Json -Depth 5), $Utf8NoBom)
                return "Deleted memory key: $Key"
            } else {
                $Store[$Key] = @{ content = $Val; updated_at = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss") }
                [System.IO.File]::WriteAllText($MemoryFile, ($Store | ConvertTo-Json -Depth 5), $Utf8NoBom)
                return "Saved permanent memory [$Key]."
            }
        }
        "recall_memory" {
            if (-not (Test-Path -LiteralPath $MemoryFile)) { return "No permanent memories saved yet." }
            $RawMem = [System.IO.File]::ReadAllText($MemoryFile, [System.Text.Encoding]::UTF8)
            if (-not $RawMem.Trim()) { return "No permanent memories saved yet." }
            $Parsed = $RawMem | ConvertFrom-Json
            $Q = if ($ArgsObj.query) { ([string]$ArgsObj.query).ToLowerInvariant() } else { "" }
            $Lines = New-Object System.Collections.Generic.List[string]
            foreach ($P in $Parsed.PSObject.Properties) {
                $C = [string]$P.Value.content
                $T = [string]$P.Value.updated_at
                if (-not $Q -or $P.Name.ToLowerInvariant().Contains($Q) -or $C.ToLowerInvariant().Contains($Q)) {
                    $Lines.Add("- [$($P.Name)] ($T): $C")
                }
            }
            if ($Lines.Count -eq 0) { return "No matching memories found." }
            return ($Lines -join "`n")
        }
        "clipboard" {
            if ($ArgsObj.action -eq "write") {
                Set-Clipboard -Value ([string]$ArgsObj.text)
                return "Text copied to system clipboard."
            } else {
                $Clip = Get-Clipboard -Raw -ErrorAction SilentlyContinue
                if (-not $Clip) { return "(Clipboard is currently empty)" }
                return [string]$Clip
            }
        }
        "web_search" {
            $Q = [System.Uri]::EscapeDataString($ArgsObj.query)
            $Html = & curl.exe -sL --max-time 12 -A "Mozilla/5.0" "https://html.duckduckgo.com/html/?q=$Q"
            if (-not $Html) { return "Offline or search unreachable right now." }
            $MatchesList = [regex]::Matches($Html, '<a[^>]*class="result__a"[^>]*href="([^"]+)"[^>]*>(.*?)</a>[\s\S]*?<a[^>]*class="result__snippet"[^>]*>(.*?)</a>')
            $Out = New-Object System.Collections.Generic.List[string]
            $Idx = 0
            foreach ($M in $MatchesList) {
                $Idx++
                if ($Idx -gt 6) { break }
                $Link = [System.Net.WebUtility]::HtmlDecode($M.Groups[1].Value)
                $Title = ([System.Net.WebUtility]::HtmlDecode(($M.Groups[2].Value -replace '<[^>]+>', ''))).Trim()
                $Snip = ([System.Net.WebUtility]::HtmlDecode(($M.Groups[3].Value -replace '<[^>]+>', ''))).Trim()
                $Out.Add("$Idx. $Title`n   URL: $Link`n   $Snip")
            }
            if ($Out.Count -eq 0) { return "No search results found (or offline)." }
            return ($Out -join "`n`n")
        }
        "fetch_webpage" {
            $Raw = & curl.exe -sL --compressed --max-time 15 -A "Mozilla/5.0" $ArgsObj.url
            if (-not $Raw) { return "Could not fetch URL (offline or unreachable): $($ArgsObj.url)" }
            $Clean = $Raw -replace '(?is)<(script|style|noscript)[^>]*>.*?</\1>', ' ' -replace '<[^>]+>', ' '
            $Clean = ([System.Net.WebUtility]::HtmlDecode($Clean) -replace '\s+', ' ').Trim()
            if ($Clean.Length -gt 8000) { $Clean = $Clean.Substring(0, 8000) + " ... [truncated]" }
            return $Clean
        }
        "system_status" {
            $Os = Get-CimInstance Win32_OperatingSystem
            $Cpu = (Get-CimInstance Win32_Processor | Select-Object -First 1).Name
            $TotalGB = [Math]::Round($Os.TotalVisibleMemorySize / 1MB, 2)
            $FreeGB  = [Math]::Round($Os.FreePhysicalMemory / 1MB, 2)
            $Drives = Get-PSDrive -PSProvider FileSystem | ForEach-Object { "$($_.Name): $([Math]::Round($_.Free/1GB,2)) GB free" }
            return "OS: $($Os.Caption)`nCPU: $Cpu`nRAM: $FreeGB GB free / $TotalGB GB total`nDrives: $($Drives -join ', ')"
        }
        default { throw "Unknown tool: $Name" }
    }
}

while ($null -ne ($Line = [Console]::In.ReadLine())) {
    if ([string]::IsNullOrWhiteSpace($Line)) { continue }
    try { $Req = $Line | ConvertFrom-Json } catch { continue }
    $Method = $Req.method
    $HasId  = $null -ne $Req.PSObject.Properties["id"]
    if (-not $HasId) { continue }

    try {
        switch ($Method) {
            "initialize" {
                Send-JsonRpc @{
                    jsonrpc = "2.0"
                    id      = $Req.id
                    result  = @{
                        protocolVersion = "2024-11-05"
                        capabilities    = @{ tools = @{} }
                        serverInfo      = @{ name = "local-ai-super-tools"; version = "1.1.0" }
                    }
                }
            }
            "ping" { Send-JsonRpc @{ jsonrpc = "2.0"; id = $Req.id; result = @{} } }
            "tools/list" { Send-JsonRpc @{ jsonrpc = "2.0"; id = $Req.id; result = @{ tools = $ToolsList } } }
            "tools/call" {
                $TextOut = Invoke-SuperTool -Name $Req.params.name -ArgsObj $Req.params.arguments
                Send-JsonRpc @{
                    jsonrpc = "2.0"
                    id      = $Req.id
                    result  = @{
                        content = @( @{ type = "text"; text = [string]$TextOut } )
                        isError = $false
                    }
                }
            }
            default {
                Send-JsonRpc @{ jsonrpc = "2.0"; id = $Req.id; error = @{ code = -32601; message = "Method not found: $Method" } }
            }
        }
    } catch {
        Send-JsonRpc @{
            jsonrpc = "2.0"
            id      = $Req.id
            result  = @{
                content = @( @{ type = "text"; text = "Tool error: $($_.Exception.Message)" } )
                isError = $true
            }
        }
    }
}
