$ErrorActionPreference = "Stop"
[Console]::InputEncoding  = [System.Text.UTF8Encoding]::new($false)
[Console]::OutputEncoding = [System.Text.UTF8Encoding]::new($false)

function Send-JsonRpc($Obj) {
    $Json = $Obj | ConvertTo-Json -Depth 15 -Compress
    [Console]::Out.WriteLine($Json)
    [Console]::Out.Flush()
}

$ToolsList = @(
    @{
        name = "list_directory"
        description = "List all files and folders (any extension: .php, .cs, .zip, etc.) inside a directory path with sizes."
        inputSchema = @{
            type = "object"
            properties = @{
                path = @{ type = "string"; description = "Absolute directory path (e.g. F:/MyFolder)" }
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
                destination_path = @{ type = "string"; description = "Destination directory (optional; defaults to folder next to archive)" }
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
        name = "web_search"
        description = "Search the internet via DuckDuckGo and return top results (when internet is connected)."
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

function Invoke-SuperTool($Name, $ArgsObj) {
    switch ($Name) {
        "list_directory" {
            $Target = ($ArgsObj.path -replace '/', '\')
            if (-not (Test-Path -LiteralPath $Target)) {
                return "Directory not found: $Target"
            }
            $Items = Get-ChildItem -LiteralPath $Target -Force | Select-Object @{
                N='Type'; E={ if ($_.PSIsContainer) { '[DIR]' } else { '[FILE]' } }
            }, Name, @{
                N='Size'; E={ if ($_.PSIsContainer) { '-' } elseif ($_.Length -ge 1MB) { "$([Math]::Round($_.Length/1MB,2)) MB" } else { "$([Math]::Round($_.Length/1KB,1)) KB" } }
            }
            if (-not $Items) { return "Directory is empty: $Target" }
            return ($Items | Format-Table -AutoSize | Out-String).Trim()
        }
        "extract_archive" {
            $Arch = ($ArgsObj.archive_path -replace '/', '\')
            if (-not (Test-Path -LiteralPath $Arch)) { return "Archive not found: $Arch" }
            $Dest = if ($ArgsObj.destination_path) { ($ArgsObj.destination_path -replace '/', '\') } else {
                Join-Path (Split-Path -Parent $Arch) ([System.IO.Path]::GetFileNameWithoutExtension($Arch))
            }
            New-Item -ItemType Directory -Force -Path $Dest | Out-Null
            if ($Arch -match '\.zip$') {
                Expand-Archive -LiteralPath $Arch -DestinationPath $Dest -Force
            } else {
                & tar.exe -xf $Arch -C $Dest
            }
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
            $Clean = $Raw -replace '(?is)<(script|style|noscript)[^>]*>.*?</\1>', ' '
            $Clean = $Clean -replace '<[^>]+>', ' '
            $Clean = [System.Net.WebUtility]::HtmlDecode($Clean)
            $Clean = ($Clean -replace '\s+', ' ').Trim()
            if ($Clean.Length -gt 8000) { $Clean = $Clean.Substring(0, 8000) + " ... [truncated]" }
            return $Clean
        }
        "system_status" {
            $Os = Get-CimInstance Win32_OperatingSystem
            $Cpu = (Get-CimInstance Win32_Processor | Select-Object -First 1).Name
            $TotalGB = [Math]::Round($Os.TotalVisibleMemorySize / 1MB, 2)
            $FreeGB  = [Math]::Round($Os.FreePhysicalMemory / 1MB, 2)
            $Drives = Get-PSDrive -PSProvider FileSystem | ForEach-Object {
                "$($_.Name): $([Math]::Round($_.Free/1GB,2)) GB free"
            }
            return "OS: $($Os.Caption)`nCPU: $Cpu`nRAM: $FreeGB GB free / $TotalGB GB total`nDrives: $($Drives -join ', ')"
        }
        default {
            throw "Unknown tool: $Name"
        }
    }
}

while ($null -ne ($Line = [Console]::In.ReadLine())) {
    if ([string]::IsNullOrWhiteSpace($Line)) { continue }
    try {
        $Req = $Line | ConvertFrom-Json
    } catch {
        continue
    }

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
                        serverInfo      = @{ name = "local-ai-super-tools"; version = "1.0.0" }
                    }
                }
            }
            "ping" {
                Send-JsonRpc @{ jsonrpc = "2.0"; id = $Req.id; result = @{} }
            }
            "tools/list" {
                Send-JsonRpc @{
                    jsonrpc = "2.0"
                    id      = $Req.id
                    result  = @{ tools = $ToolsList }
                }
            }
            "tools/call" {
                $ToolName = $Req.params.name
                $ToolArgs = $Req.params.arguments
                $TextOut  = Invoke-SuperTool -Name $ToolName -ArgsObj $ToolArgs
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
                Send-JsonRpc @{
                    jsonrpc = "2.0"
                    id      = $Req.id
                    error   = @{ code = -32601; message = "Method not found: $Method" }
                }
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
