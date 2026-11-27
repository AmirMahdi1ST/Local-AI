$ErrorActionPreference = "Stop"

$BaseDir = Split-Path -Parent $PSScriptRoot
$ModelsDir = Join-Path $BaseDir "models"
$TemplatesDir = Join-Path $BaseDir "templates"
$QwenJinja = (Join-Path $TemplatesDir "qwen-coder-tools.jinja") -replace '\\', '/'
$PresetsIni = Join-Path $TemplatesDir "presets.ini"
$McpJsonPath = Join-Path $TemplatesDir "mcp-servers.json"
$McpScriptPath = (Join-Path $PSScriptRoot "mcp_super_tools.ps1") -replace '\\', '/'
$Port = 8090

New-Item -ItemType Directory -Force -Path $ModelsDir, $TemplatesDir | Out-Null

$GgufFiles = Get-ChildItem -Path $ModelsDir -Filter "*.gguf" | Sort-Object Name
Write-Host "[Local-AI] Found $($GgufFiles.Count) GGUF model(s) in $ModelsDir :" -ForegroundColor Cyan

$PresetLines = New-Object System.Collections.Generic.List[string]
$YamlLines = New-Object System.Collections.Generic.List[string]
$YamlLines.Add("name: Local Offline AI Hub")
$YamlLines.Add("version: 1.0.0")
$YamlLines.Add("schema: v1")
$YamlLines.Add("")
$YamlLines.Add("models:")

$Index = 0
foreach ($File in $GgufFiles) {
    $Index++
    $Stem = [System.IO.Path]::GetFileNameWithoutExtension($File.Name)
    $SizeGB = [Math]::Round($File.Length / 1GB, 2)
    Write-Host "  $Index. $Stem ($SizeGB GB)" -ForegroundColor Green

    if ($Stem -match "(?i)qwen2[._]?5-coder") {
        $PresetLines.Add("[$Stem]")
        $PresetLines.Add("chat-template-file = $QwenJinja")
        $PresetLines.Add("")
    }

    $YamlLines.Add("  - name: `"$Stem (Local)`"")
    $YamlLines.Add("    provider: openai")
    $YamlLines.Add("    model: `"$Stem`"")
    $YamlLines.Add("    apiBase: http://127.0.0.1:$Port/v1")
    $YamlLines.Add("    apiKey: local")
    $YamlLines.Add("    contextLength: 32768")
    $YamlLines.Add("    roles:")
    $YamlLines.Add("      - chat")
    $YamlLines.Add("      - edit")
    $YamlLines.Add("      - apply")
    $YamlLines.Add("      - summarize")
    if ($Index -eq 1 -or $Stem -match "(?i)coder") {
        $YamlLines.Add("      - autocomplete")
    }
    $YamlLines.Add("    capabilities:")
    $YamlLines.Add("      - tool_use")
    $YamlLines.Add("    defaultCompletionOptions:")
    $YamlLines.Add("      contextLength: 32768")
    $YamlLines.Add("      maxTokens: 2048")
    $YamlLines.Add("      temperature: 0.2")
    $YamlLines.Add("")
}

$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllLines($PresetsIni, $PresetLines, $Utf8NoBom)

$McpConfigJson = @{
    mcpServers = @{
        "local-super-tools" = @{
            command = "powershell"
            args    = @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $McpScriptPath)
        }
    }
} | ConvertTo-Json -Depth 10
[System.IO.File]::WriteAllText($McpJsonPath, $McpConfigJson, $Utf8NoBom)

$YamlLines.Add("mcpServers:")
$YamlLines.Add("  - name: Local Super Tools")
$YamlLines.Add("    type: stdio")
$YamlLines.Add("    command: powershell")
$YamlLines.Add("    args:")
$YamlLines.Add("      - -NoProfile")
$YamlLines.Add("      - -ExecutionPolicy")
$YamlLines.Add("      - Bypass")
$YamlLines.Add("      - -File")
$YamlLines.Add("      - `"$McpScriptPath`"")

if ($GgufFiles.Count -gt 0) {
    $ContinueDir = Join-Path $env:USERPROFILE ".continue"
    New-Item -ItemType Directory -Force -Path $ContinueDir | Out-Null
    $ConfigYaml = Join-Path $ContinueDir "config.yaml"
    [System.IO.File]::WriteAllLines($ConfigYaml, $YamlLines, $Utf8NoBom)
    Write-Host "[Local-AI] Synced $($GgufFiles.Count) model(s) + Super-Tools MCP to VS Code Continue ($ConfigYaml)" -ForegroundColor Yellow
}
