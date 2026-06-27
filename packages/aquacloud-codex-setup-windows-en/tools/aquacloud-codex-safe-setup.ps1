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
        throw "Paste your AquaCloud API key first."
    }

    $headers = @{
        Authorization = "Bearer $apiKey"
        Accept = "application/json"
    }

    $response = Invoke-WebRequest -Method Get -Uri $ModelsUrl -Headers $headers -TimeoutSec 30 -UseBasicParsing

    if ($response.StatusCode -lt 200 -or $response.StatusCode -ge 300) {
        throw "AquaCloud returned HTTP $($response.StatusCode)."
    }

    if ([string]::IsNullOrWhiteSpace($response.Content)) {
        throw "AquaCloud returned an empty response."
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
        note = "This manifest records file paths only. It never stores the API key entered in the setup UI."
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
        Set-Status "No AquaCloud setup backup was found." $true
        return
    }

    $manifestPath = Join-Path $snapshot.FullName "manifest.json"
    if (-not (Test-Path -LiteralPath $manifestPath -PathType Leaf)) {
        Set-Status "Latest backup has no manifest and cannot be restored." $true
        return
    }

    $confirm = [System.Windows.Forms.MessageBox]::Show(
        "Restore files from backup $($snapshot.Name)? This will overwrite only files captured by this setup package.",
        "Restore AquaCloud backup",
        [System.Windows.Forms.MessageBoxButtons]::YesNo,
        [System.Windows.Forms.MessageBoxIcon]::Warning
    )

    if ($confirm -ne [System.Windows.Forms.DialogResult]::Yes) {
        Set-Status "Restore cancelled."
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

    Set-Status "Restored $restored file(s) from backup $($snapshot.Name)."
}

function Open-CCSwitch {
    try {
        Start-Process "ccswitch://"
        Set-Status "Opening CC Switch. In Codex suppliers, choose Custom Configuration. Do not choose OpenAI Official."
    } catch {
        try {
            Start-Process "https://github.com/farion1231/cc-switch"
            Set-Status "Could not open CC Switch directly. Opened the official CC Switch GitHub page instead." $true
        } catch {
            Set-Status "Could not open CC Switch. Please open CC Switch manually." $true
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
        throw "AquaCloud API key is required."
    }

    $pairs = @(
        "resource=provider",
        "app=codex",
        "name=$(ConvertTo-QueryValue $ProviderName)",
        "homepage=$(ConvertTo-QueryValue 'https://docs.aquacloud.io')",
        "endpoint=$(ConvertTo-QueryValue $BaseUrl)",
        "apiKey=$(ConvertTo-QueryValue $apiKey)",
        "notes=$(ConvertTo-QueryValue 'AquaCloud Codex custom supplier. Imported disabled by AquaCloud setup; enable manually when ready.')",
        "enabled=false"
    )
    return "ccswitch://v1/import?$($pairs -join '&')"
}

$Form = New-Object System.Windows.Forms.Form
$Form.Text = "AquaCloud Codex Setup"
$Form.StartPosition = "CenterScreen"
$Form.Size = New-Object System.Drawing.Size(780, 670)
$Form.MinimumSize = New-Object System.Drawing.Size(780, 670)
$Form.Font = New-Object System.Drawing.Font("Segoe UI", 9)
$Form.BackColor = [System.Drawing.Color]::FromArgb(247, 249, 252)

$TitleLabel = New-Object System.Windows.Forms.Label
$TitleLabel.Text = "AquaCloud Codex Setup"
$TitleLabel.Location = New-Object System.Drawing.Point(22, 18)
$TitleLabel.Size = New-Object System.Drawing.Size(700, 34)
$TitleLabel.Font = New-Object System.Drawing.Font("Segoe UI", 16, [System.Drawing.FontStyle]::Bold)
$Form.Controls.Add($TitleLabel)

$HelpLabel = New-Object System.Windows.Forms.Label
$HelpLabel.Text = "This tool imports AquaCloud as a disabled CC Switch Codex supplier. It does not switch Codex automatically."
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

$ShowKeyButton = New-Button "Show" 534 132 78 31
$ShowKeyButton.Anchor = "Top,Right"
$Form.Controls.Add($ShowKeyButton)

$PasteKeyButton = New-Button "Paste" 622 132 78 31
$PasteKeyButton.Anchor = "Top,Right"
$Form.Controls.Add($PasteKeyButton)

$Form.Controls.Add((New-Label "Fixed AquaCloud values" 24 184 260 22 $true))

$BaseUrlBox = New-Object System.Windows.Forms.TextBox
$BaseUrlBox.Location = New-Object System.Drawing.Point(24, 210)
$BaseUrlBox.Size = New-Object System.Drawing.Size(500, 27)
$BaseUrlBox.ReadOnly = $true
$BaseUrlBox.Text = $BaseUrl
$BaseUrlBox.Anchor = "Top,Left,Right"
$Form.Controls.Add($BaseUrlBox)

$CopyBaseButton = New-Button "Copy base URL" 534 208 166 31
$CopyBaseButton.Anchor = "Top,Right"
$Form.Controls.Add($CopyBaseButton)

$FormatLabel = New-Object System.Windows.Forms.Label
$FormatLabel.Location = New-Object System.Drawing.Point(24, 246)
$FormatLabel.Size = New-Object System.Drawing.Size(676, 34)
$FormatLabel.ForeColor = [System.Drawing.Color]::FromArgb(86, 99, 115)
$FormatLabel.Text = "CC Switch path: Codex suppliers -> Custom Configuration -> OpenAI-compatible. Do not select any preset provider."
$Form.Controls.Add($FormatLabel)

$VerifyButton = New-Button "Verify AquaCloud connection" 24 300 220 38
$VerifyButton.BackColor = [System.Drawing.Color]::FromArgb(12, 122, 117)
$VerifyButton.ForeColor = [System.Drawing.Color]::White
$VerifyButton.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
$Form.Controls.Add($VerifyButton)

$OpenButton = New-Button "Open CC Switch" 478 300 140 38
$Form.Controls.Add($OpenButton)

$GeneratePackButton = New-Button "Import disabled supplier" 256 300 210 38
$GeneratePackButton.BackColor = [System.Drawing.Color]::FromArgb(12, 122, 117)
$GeneratePackButton.ForeColor = [System.Drawing.Color]::White
$GeneratePackButton.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
$Form.Controls.Add($GeneratePackButton)

$CopyKeyButton = New-Button "Copy API key" 24 352 140 38
$Form.Controls.Add($CopyKeyButton)

$CopyEndpointButton = New-Button "Copy chat endpoint" 176 352 160 38
$Form.Controls.Add($CopyEndpointButton)

$RestoreButton = New-Button "Restore previous backup" 24 404 220 34
$Form.Controls.Add($RestoreButton)

$LaunchCodexButton = New-Button "Launch Codex" 256 404 150 34
$Form.Controls.Add($LaunchCodexButton)

$InstructionLabel = New-Object System.Windows.Forms.Label
$InstructionLabel.Location = New-Object System.Drawing.Point(24, 458)
$InstructionLabel.Size = New-Object System.Drawing.Size(690, 62)
$InstructionLabel.ForeColor = [System.Drawing.Color]::FromArgb(49, 63, 81)
$InstructionLabel.Text = "Three steps: paste key and verify, click Import disabled supplier, confirm the AquaCloud Codex import in CC Switch. Enable it manually only when ready."
$Form.Controls.Add($InstructionLabel)

$WarningLabel = New-Object System.Windows.Forms.Label
$WarningLabel.Location = New-Object System.Drawing.Point(24, 526)
$WarningLabel.Size = New-Object System.Drawing.Size(690, 34)
$WarningLabel.ForeColor = [System.Drawing.Color]::FromArgb(150, 55, 25)
$WarningLabel.Text = "Safety rule: the import link uses enabled=false. It creates a switchable supplier but must not auto-switch Codex."
$Form.Controls.Add($WarningLabel)

$StatusLabel = New-Object System.Windows.Forms.Label
$StatusLabel.Location = New-Object System.Drawing.Point(24, 576)
$StatusLabel.Size = New-Object System.Drawing.Size(690, 42)
$StatusLabel.ForeColor = [System.Drawing.Color]::FromArgb(86, 99, 115)
$StatusLabel.Text = "This tool runs locally. It checks AquaCloud connectivity, backs up local state, then asks CC Switch to import a disabled provider."
$Form.Controls.Add($StatusLabel)

$ShowKeyButton.Add_Click({
    $ApiKeyBox.UseSystemPasswordChar = -not $ApiKeyBox.UseSystemPasswordChar
    $ShowKeyButton.Text = $(if ($ApiKeyBox.UseSystemPasswordChar) { "Show" } else { "Hide" })
})

$PasteKeyButton.Add_Click({
    if ([System.Windows.Forms.Clipboard]::ContainsText()) {
        $ApiKeyBox.Text = [System.Windows.Forms.Clipboard]::GetText().Trim()
        Set-Status "Key pasted locally. Click Verify AquaCloud connection."
    } else {
        Set-Status "Clipboard does not contain text." $true
    }
})

$CopyBaseButton.Add_Click({
    Copy-Text $BaseUrl "AquaCloud base URL copied."
})

$CopyEndpointButton.Add_Click({
    Copy-Text $ChatEndpoint "AquaCloud chat endpoint copied."
})

$CopyKeyButton.Add_Click({
    $apiKey = Get-CleanApiKey
    if ([string]::IsNullOrWhiteSpace($apiKey)) {
        Set-Status "Paste your AquaCloud API key first." $true
        $ApiKeyBox.Focus()
        return
    }
    Copy-Text $apiKey "API key copied locally. Paste it only into CC Switch."
})

$VerifyButton.Add_Click({
    $apiKey = Get-CleanApiKey
    $VerifyButton.Enabled = $false
    $VerifyButton.Text = "Checking..."
    $Form.Cursor = [System.Windows.Forms.Cursors]::WaitCursor
    $script:LastConnectionOk = $false

    try {
        [void](Test-AquaCloudConnection $apiKey)
        $script:LastConnectionOk = $true
        Set-Status "AquaCloud connected. The API key and endpoint are reachable."
    } catch {
        Set-Status "AquaCloud connection failed. Check the key, network, or account access to /v1/models." $true
    } finally {
        $VerifyButton.Enabled = $true
        $VerifyButton.Text = "Verify AquaCloud connection"
        $Form.Cursor = [System.Windows.Forms.Cursors]::Default
    }
})

$OpenButton.Add_Click({
    Open-CCSwitch
})

$GeneratePackButton.Add_Click({
    $apiKey = Get-CleanApiKey
    if ([string]::IsNullOrWhiteSpace($apiKey)) {
        Set-Status "Paste your AquaCloud API key first." $true
        $ApiKeyBox.Focus()
        return
    }

    if (-not $script:LastConnectionOk) {
        $choice = [System.Windows.Forms.MessageBox]::Show(
            "AquaCloud connection has not been verified in this session. Continue importing the disabled supplier anyway?",
            "AquaCloud connection not verified",
            [System.Windows.Forms.MessageBoxButtons]::YesNo,
            [System.Windows.Forms.MessageBoxIcon]::Warning
        )
        if ($choice -ne [System.Windows.Forms.DialogResult]::Yes) {
            Set-Status "Import cancelled. Verify AquaCloud connection first."
            return
        }
    }

    try {
        $snapshotDir = New-BackupSnapshot
        $deepLink = New-CCSwitchImportLink $apiKey
        Start-Process $deepLink
        Set-Status "Backup created: $snapshotDir. CC Switch should show an AquaCloud Codex import. Confirm it; it remains disabled until you enable it."
    } catch {
        Set-Status "Could not start CC Switch import. No Codex live configuration was changed." $true
    }
})

$RestoreButton.Add_Click({
    Restore-LatestBackup
})

$LaunchCodexButton.Add_Click({
    try {
        Start-Process "codex"
        Set-Status "Launching Codex. Confirm it uses the AquaCloud provider selected in CC Switch."
    } catch {
        Set-Status "Could not launch Codex from PATH. Launch Codex through CC Switch or your terminal." $true
    }
})

[void]$Form.ShowDialog()
