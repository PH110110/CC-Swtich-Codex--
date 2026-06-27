Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$ProviderName = "AquaCloud"
$BaseUrl = "https://apibeta.aquacloud.io/v1"
$ModelsUrl = "$BaseUrl/models"
$ChatEndpoint = "$BaseUrl/chat/completions"
$BackupRoot = Join-Path $env:LOCALAPPDATA "AquaCloud\CodexSetup\backups"
$script:LastConnectionOk = $false

function New-Label($text, $x, $y, $w, $h, $bold = $false) {
    $label = New-Object System.Windows.Forms.Label
    $label.Text = $text
    $label.Location = New-Object System.Drawing.Point($x, $y)
    $label.Size = New-Object System.Drawing.Size($w, $h)
    $label.Font = New-Object System.Drawing.Font("Segoe UI", 9, $(if ($bold) { [System.Drawing.FontStyle]::Bold } else { [System.Drawing.FontStyle]::Regular }))
    return $label
}

function New-Button($text, $x, $y, $w, $h) {
    $button = New-Object System.Windows.Forms.Button
    $button.Text = $text
    $button.Location = New-Object System.Drawing.Point($x, $y)
    $button.Size = New-Object System.Drawing.Size($w, $h)
    $button.Font = New-Object System.Drawing.Font("Segoe UI", 9)
    return $button
}

function Set-Status($text, $isError = $false) {
    $StatusLabel.Text = $text
    if ($isError) {
        $StatusLabel.ForeColor = [System.Drawing.Color]::FromArgb(150, 55, 25)
    } else {
        $StatusLabel.ForeColor = [System.Drawing.Color]::FromArgb(14, 105, 88)
    }
}

function Get-CleanApiKey {
    return $ApiKeyBox.Text.Trim()
}

function Test-AquaCloudConnection($apiKey) {
    if ([string]::IsNullOrWhiteSpace($apiKey)) {
        throw "请先粘贴 AquaCloud API key。"
    }

    $headers = @{
        Authorization = "Bearer $apiKey"
        Accept = "application/json"
    }

    $response = Invoke-WebRequest -Method Get -Uri $ModelsUrl -Headers $headers -TimeoutSec 30 -UseBasicParsing

    if ($response.StatusCode -lt 200 -or $response.StatusCode -ge 300) {
        throw "AquaCloud 返回 HTTP $($response.StatusCode)。"
    }

    if ([string]::IsNullOrWhiteSpace($response.Content)) {
        throw "AquaCloud 返回了空响应。"
    }

    return $true
}

function Get-BackupCandidateFiles {
    $candidates = New-Object System.Collections.Generic.List[System.IO.FileInfo]

    $singleFiles = @(
        (Join-Path $env:USERPROFILE ".codex\config.toml")
    )

    foreach ($file in $singleFiles) {
        if (Test-Path -LiteralPath $file -PathType Leaf) {
            $candidates.Add((Get-Item -LiteralPath $file))
        }
    }

    $dirs = @(
        (Join-Path $env:APPDATA "CC Switch"),
        (Join-Path $env:LOCALAPPDATA "CC Switch"),
        (Join-Path $env:APPDATA "cc-switch"),
        (Join-Path $env:LOCALAPPDATA "cc-switch"),
        (Join-Path $env:APPDATA "ccswitch"),
        (Join-Path $env:LOCALAPPDATA "ccswitch"),
        (Join-Path $env:APPDATA "com.ccswitch.app"),
        (Join-Path $env:LOCALAPPDATA "com.ccswitch.app")
    )

    $extensions = @(".json", ".toml", ".yaml", ".yml", ".db", ".sqlite", ".sqlite3")

    foreach ($dir in $dirs) {
        if (Test-Path -LiteralPath $dir -PathType Container) {
            Get-ChildItem -LiteralPath $dir -Recurse -File -ErrorAction SilentlyContinue |
                Where-Object { $extensions -contains $_.Extension.ToLowerInvariant() } |
                Select-Object -First 200 |
                ForEach-Object { $candidates.Add($_) }
        }
    }

    return $candidates | Sort-Object FullName -Unique
}

function New-BackupSnapshot {
    New-Item -ItemType Directory -Force -Path $BackupRoot | Out-Null

    $timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
    $snapshotDir = Join-Path $BackupRoot $timestamp
    $filesDir = Join-Path $snapshotDir "files"
    New-Item -ItemType Directory -Force -Path $filesDir | Out-Null

    $manifest = New-Object System.Collections.Generic.List[object]
    $index = 0

    foreach ($file in @(Get-BackupCandidateFiles)) {
        $index += 1
        $destName = "{0:D4}{1}" -f $index, $file.Extension
        $destPath = Join-Path $filesDir $destName

        try {
            Copy-Item -LiteralPath $file.FullName -Destination $destPath -Force -ErrorAction Stop
            $manifest.Add([pscustomobject]@{
                originalPath = $file.FullName
                backupFile = "files/$destName"
                length = $file.Length
                lastWriteTimeUtc = $file.LastWriteTimeUtc.ToString("o")
            })
        } catch {
            $manifest.Add([pscustomobject]@{
                originalPath = $file.FullName
                backupFile = $null
                skipped = $true
            })
        }
    }

    $summary = [pscustomobject]@{
        createdAtUtc = (Get-Date).ToUniversalTime().ToString("o")
        tool = "AquaCloud Codex Setup"
        note = "这个清单只记录文件路径，不会保存设置窗口中输入的 API key。"
        files = $manifest
    }

    $summary | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $snapshotDir "manifest.json") -Encoding UTF8
    return $snapshotDir
}

function Get-LatestBackupSnapshot {
    if (-not (Test-Path -LiteralPath $BackupRoot -PathType Container)) {
        return $null
    }

    return Get-ChildItem -LiteralPath $BackupRoot -Directory -ErrorAction SilentlyContinue |
        Sort-Object Name -Descending |
        Select-Object -First 1
}

function Restore-LatestBackup {
    $snapshot = Get-LatestBackupSnapshot
    if ($null -eq $snapshot) {
        Set-Status "没有找到 AquaCloud 设置备份。" $true
        return
    }

    $manifestPath = Join-Path $snapshot.FullName "manifest.json"
    if (-not (Test-Path -LiteralPath $manifestPath -PathType Leaf)) {
        Set-Status "最新备份没有清单文件，无法恢复。" $true
        return
    }

    $confirm = [System.Windows.Forms.MessageBox]::Show(
        "要从备份 $($snapshot.Name) 恢复文件吗？这只会覆盖本工具捕获到的文件。",
        "恢复 AquaCloud 备份",
        [System.Windows.Forms.MessageBoxButtons]::YesNo,
        [System.Windows.Forms.MessageBoxIcon]::Warning
    )

    if ($confirm -ne [System.Windows.Forms.DialogResult]::Yes) {
        Set-Status "已取消恢复。"
        return
    }

    $manifest = Get-Content -Raw -LiteralPath $manifestPath | ConvertFrom-Json
    $restored = 0

    foreach ($entry in @($manifest.files)) {
        if ([string]::IsNullOrWhiteSpace($entry.backupFile)) {
            continue
        }

        $src = Join-Path $snapshot.FullName ($entry.backupFile -replace "/", "\")
        $dest = [string]$entry.originalPath
        if (Test-Path -LiteralPath $src -PathType Leaf) {
            $parent = Split-Path -Parent $dest
            if (-not (Test-Path -LiteralPath $parent -PathType Container)) {
                New-Item -ItemType Directory -Force -Path $parent | Out-Null
            }
            Copy-Item -LiteralPath $src -Destination $dest -Force
            $restored += 1
        }
    }

    Set-Status "已从备份 $($snapshot.Name) 恢复 $restored 个文件。"
}

function Open-CCSwitch {
    try {
        Start-Process "ccswitch://"
        Set-Status "正在打开 CC Switch。请在 Codex 供应商里选择自定义配置，不要选择 OpenAI Official。"
    } catch {
        try {
            Start-Process "https://github.com/farion1231/cc-switch"
            Set-Status "无法直接打开 CC Switch，已改为打开 CC Switch 官方 GitHub 页面。" $true
        } catch {
            Set-Status "无法打开 CC Switch，请手动打开。" $true
        }
    }
}

function Copy-Text($text, $status) {
    [System.Windows.Forms.Clipboard]::SetText($text)
    Set-Status $status
}

function ConvertTo-QueryValue($value) {
    return [System.Uri]::EscapeDataString([string]$value)
}

function New-CCSwitchImportLink($apiKey) {
    if ([string]::IsNullOrWhiteSpace($apiKey)) {
        throw "需要填写 AquaCloud API key。"
    }

    $pairs = @(
        "resource=provider",
        "app=codex",
        "name=$(ConvertTo-QueryValue $ProviderName)",
        "homepage=$(ConvertTo-QueryValue 'https://docs.aquacloud.io')",
        "endpoint=$(ConvertTo-QueryValue $BaseUrl)",
        "apiKey=$(ConvertTo-QueryValue $apiKey)",
        "notes=$(ConvertTo-QueryValue 'AquaCloud Codex 自定义供应商。由 AquaCloud 设置工具以未启用状态导入；需要使用时请手动启用。')",
        "enabled=false"
    )
    return "ccswitch://v1/import?$($pairs -join '&')"
}

$Form = New-Object System.Windows.Forms.Form
$Form.Text = "AquaCloud Codex 设置"
$Form.StartPosition = "CenterScreen"
$Form.Size = New-Object System.Drawing.Size(780, 670)
$Form.MinimumSize = New-Object System.Drawing.Size(780, 670)
$Form.Font = New-Object System.Drawing.Font("Segoe UI", 9)
$Form.BackColor = [System.Drawing.Color]::FromArgb(247, 249, 252)

$TitleLabel = New-Object System.Windows.Forms.Label
$TitleLabel.Text = "AquaCloud Codex 设置"
$TitleLabel.Location = New-Object System.Drawing.Point(22, 18)
$TitleLabel.Size = New-Object System.Drawing.Size(700, 34)
$TitleLabel.Font = New-Object System.Drawing.Font("Segoe UI", 16, [System.Drawing.FontStyle]::Bold)
$Form.Controls.Add($TitleLabel)

$HelpLabel = New-Object System.Windows.Forms.Label
$HelpLabel.Text = "这个工具会把 AquaCloud 导入为 CC Switch 里的未启用 Codex 供应商，不会自动切换 Codex。"
$HelpLabel.Location = New-Object System.Drawing.Point(24, 56)
$HelpLabel.Size = New-Object System.Drawing.Size(690, 42)
$HelpLabel.ForeColor = [System.Drawing.Color]::FromArgb(86, 99, 115)
$Form.Controls.Add($HelpLabel)

$Form.Controls.Add((New-Label "AquaCloud API key" 24 108 200 22 $true))

$ApiKeyBox = New-Object System.Windows.Forms.TextBox
$ApiKeyBox.Location = New-Object System.Drawing.Point(24, 134)
$ApiKeyBox.Size = New-Object System.Drawing.Size(500, 27)
$ApiKeyBox.UseSystemPasswordChar = $true
$ApiKeyBox.Anchor = "Top,Left,Right"
$ApiKeyBox.Text = ""
$Form.Controls.Add($ApiKeyBox)

$ShowKeyButton = New-Button "显示" 534 132 78 31
$ShowKeyButton.Anchor = "Top,Right"
$Form.Controls.Add($ShowKeyButton)

$PasteKeyButton = New-Button "粘贴" 622 132 78 31
$PasteKeyButton.Anchor = "Top,Right"
$Form.Controls.Add($PasteKeyButton)

$Form.Controls.Add((New-Label "固定 AquaCloud 参数" 24 184 260 22 $true))

$BaseUrlBox = New-Object System.Windows.Forms.TextBox
$BaseUrlBox.Location = New-Object System.Drawing.Point(24, 210)
$BaseUrlBox.Size = New-Object System.Drawing.Size(500, 27)
$BaseUrlBox.ReadOnly = $true
$BaseUrlBox.Text = $BaseUrl
$BaseUrlBox.Anchor = "Top,Left,Right"
$Form.Controls.Add($BaseUrlBox)

$CopyBaseButton = New-Button "复制 Base URL" 534 208 166 31
$CopyBaseButton.Anchor = "Top,Right"
$Form.Controls.Add($CopyBaseButton)

$FormatLabel = New-Object System.Windows.Forms.Label
$FormatLabel.Location = New-Object System.Drawing.Point(24, 246)
$FormatLabel.Size = New-Object System.Drawing.Size(676, 34)
$FormatLabel.ForeColor = [System.Drawing.Color]::FromArgb(86, 99, 115)
$FormatLabel.Text = "CC Switch 路径：Codex 供应商 -> 自定义配置 -> OpenAI 兼容。不要选择任何预设供应商。"
$Form.Controls.Add($FormatLabel)

$VerifyButton = New-Button "验证 AquaCloud 连接" 24 300 220 38
$VerifyButton.BackColor = [System.Drawing.Color]::FromArgb(12, 122, 117)
$VerifyButton.ForeColor = [System.Drawing.Color]::White
$VerifyButton.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
$Form.Controls.Add($VerifyButton)

$OpenButton = New-Button "打开 CC Switch" 478 300 140 38
$Form.Controls.Add($OpenButton)

$GeneratePackButton = New-Button "导入未启用供应商" 256 300 210 38
$GeneratePackButton.BackColor = [System.Drawing.Color]::FromArgb(12, 122, 117)
$GeneratePackButton.ForeColor = [System.Drawing.Color]::White
$GeneratePackButton.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
$Form.Controls.Add($GeneratePackButton)

$CopyKeyButton = New-Button "复制 API key" 24 352 140 38
$Form.Controls.Add($CopyKeyButton)

$CopyEndpointButton = New-Button "复制聊天端点" 176 352 160 38
$Form.Controls.Add($CopyEndpointButton)

$RestoreButton = New-Button "恢复上一次备份" 24 404 220 34
$Form.Controls.Add($RestoreButton)

$LaunchCodexButton = New-Button "启动 Codex" 256 404 150 34
$Form.Controls.Add($LaunchCodexButton)

$InstructionLabel = New-Object System.Windows.Forms.Label
$InstructionLabel.Location = New-Object System.Drawing.Point(24, 458)
$InstructionLabel.Size = New-Object System.Drawing.Size(690, 62)
$InstructionLabel.ForeColor = [System.Drawing.Color]::FromArgb(49, 63, 81)
$InstructionLabel.Text = "三步：粘贴 key 并验证，点击导入未启用供应商，在 CC Switch 中确认 AquaCloud Codex 导入。需要使用时再手动启用。"
$Form.Controls.Add($InstructionLabel)

$WarningLabel = New-Object System.Windows.Forms.Label
$WarningLabel.Location = New-Object System.Drawing.Point(24, 526)
$WarningLabel.Size = New-Object System.Drawing.Size(690, 34)
$WarningLabel.ForeColor = [System.Drawing.Color]::FromArgb(150, 55, 25)
$WarningLabel.Text = "安全规则：导入链接使用 enabled=false。它只创建可切换供应商，不会自动切换 Codex。"
$Form.Controls.Add($WarningLabel)

$StatusLabel = New-Object System.Windows.Forms.Label
$StatusLabel.Location = New-Object System.Drawing.Point(24, 576)
$StatusLabel.Size = New-Object System.Drawing.Size(690, 42)
$StatusLabel.ForeColor = [System.Drawing.Color]::FromArgb(86, 99, 115)
$StatusLabel.Text = "这个工具在本地运行。它会检查 AquaCloud 连通性、备份本地状态，然后请求 CC Switch 导入未启用供应商。"
$Form.Controls.Add($StatusLabel)

$ShowKeyButton.Add_Click({
    $ApiKeyBox.UseSystemPasswordChar = -not $ApiKeyBox.UseSystemPasswordChar
    $ShowKeyButton.Text = $(if ($ApiKeyBox.UseSystemPasswordChar) { "显示" } else { "隐藏" })
})

$PasteKeyButton.Add_Click({
    if ([System.Windows.Forms.Clipboard]::ContainsText()) {
        $ApiKeyBox.Text = [System.Windows.Forms.Clipboard]::GetText().Trim()
        Set-Status "已在本地粘贴 key。请点击验证 AquaCloud 连接。"
    } else {
        Set-Status "剪贴板中没有文本。" $true
    }
})

$CopyBaseButton.Add_Click({
    Copy-Text $BaseUrl "已复制 AquaCloud Base URL。"
})

$CopyEndpointButton.Add_Click({
    Copy-Text $ChatEndpoint "已复制 AquaCloud 聊天端点。"
})

$CopyKeyButton.Add_Click({
    $apiKey = Get-CleanApiKey
    if ([string]::IsNullOrWhiteSpace($apiKey)) {
        Set-Status "请先粘贴 AquaCloud API key。" $true
        $ApiKeyBox.Focus()
        return
    }
    Copy-Text $apiKey "已在本地复制 API key。请只粘贴到 CC Switch。"
})

$VerifyButton.Add_Click({
    $apiKey = Get-CleanApiKey
    $VerifyButton.Enabled = $false
    $VerifyButton.Text = "检查中..."
    $Form.Cursor = [System.Windows.Forms.Cursors]::WaitCursor
    $script:LastConnectionOk = $false

    try {
        [void](Test-AquaCloudConnection $apiKey)
        $script:LastConnectionOk = $true
        Set-Status "AquaCloud 已连接，API key 和端点可访问。"
    } catch {
        Set-Status "AquaCloud 连接失败。请检查 key、网络或账号是否有 /v1/models 访问权限。" $true
    } finally {
        $VerifyButton.Enabled = $true
        $VerifyButton.Text = "验证 AquaCloud 连接"
        $Form.Cursor = [System.Windows.Forms.Cursors]::Default
    }
})

$OpenButton.Add_Click({
    Open-CCSwitch
})

$GeneratePackButton.Add_Click({
    $apiKey = Get-CleanApiKey
    if ([string]::IsNullOrWhiteSpace($apiKey)) {
        Set-Status "请先粘贴 AquaCloud API key。" $true
        $ApiKeyBox.Focus()
        return
    }

    if (-not $script:LastConnectionOk) {
        $choice = [System.Windows.Forms.MessageBox]::Show(
            "当前会话还没有验证 AquaCloud 连接。仍要继续导入未启用供应商吗？",
            "AquaCloud 连接未验证",
            [System.Windows.Forms.MessageBoxButtons]::YesNo,
            [System.Windows.Forms.MessageBoxIcon]::Warning
        )
        if ($choice -ne [System.Windows.Forms.DialogResult]::Yes) {
            Set-Status "已取消导入。请先验证 AquaCloud 连接。"
            return
        }
    }

    try {
        $snapshotDir = New-BackupSnapshot
        $deepLink = New-CCSwitchImportLink $apiKey
        Start-Process $deepLink
        Set-Status "已创建备份：$snapshotDir。CC Switch 应显示 AquaCloud Codex 导入确认；确认后仍保持未启用，直到你手动启用。"
    } catch {
        Set-Status "无法启动 CC Switch 导入。当前 Codex 实时配置没有被修改。" $true
    }
})

$RestoreButton.Add_Click({
    Restore-LatestBackup
})

$LaunchCodexButton.Add_Click({
    try {
        Start-Process "codex"
        Set-Status "正在启动 Codex。请确认它使用的是 CC Switch 中选择的 AquaCloud 供应商。"
    } catch {
        Set-Status "无法从 PATH 启动 Codex。请通过 CC Switch 或终端启动 Codex。" $true
    }
})

[void]$Form.ShowDialog()
