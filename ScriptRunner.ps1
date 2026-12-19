$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Start-Process powershell.exe -ArgumentList "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$PSCommandPath`"" -Verb RunAs
    exit
}

Add-Type -AssemblyName System.Windows.Forms, System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

$appDir = if ($PSCommandPath) { Split-Path -Parent $PSCommandPath } else { [System.AppDomain]::CurrentDomain.BaseDirectory.TrimEnd('\') }
$shortcutsFile = Join-Path $appDir "shortcuts.json"

$script:shortcuts = [ordered]@{}
if (Test-Path $shortcutsFile) {
    try {
        $json = Get-Content $shortcutsFile -Raw | ConvertFrom-Json
        foreach ($prop in $json.PSObject.Properties) { $script:shortcuts[$prop.Name] = $prop.Value }
    } catch {}
}
if ($script:shortcuts.Count -eq 0) {
    $script:shortcuts["Flush DNS"] = @{ Type = "CMD"; Target = "ipconfig /flushdns" }
    $script:shortcuts["System Uptime"] = @{ Type = "PowerShell"; Target = "(Get-Date) - (Get-CimInstance Win32_OperatingSystem).LastBootUpTime | Select-Object Days, Hours, Minutes" }
}

function Save-ShortcutsToDisk { $script:shortcuts | ConvertTo-Json -Depth 3 | Set-Content -Path $shortcutsFile -Encoding UTF8 }

$form = New-Object System.Windows.Forms.Form -Property @{
    Text = "Interactive Script & Command Terminal [Administrator]"
    Size = New-Object System.Drawing.Size(650, 520)
    StartPosition = "CenterScreen"
    FormBorderStyle = "FixedDialog"
    MaximizeBox = $false
}

$script:promptStart = 0
$script:lastCmd = ""

function Write-Prompt {
    $prefix = if ($cmbShell.SelectedItem -eq "PowerShell") { "PS> " } else { "CMD> " }
    if ($txtTerminal.Text.Length -gt 0 -and -not $txtTerminal.Text.EndsWith("`n")) {
        $txtTerminal.AppendText("`r`n")
    }
    $txtTerminal.AppendText($prefix)
    $script:promptStart = $txtTerminal.Text.Length
    $txtTerminal.SelectionStart = $script:promptStart
    $txtTerminal.ScrollToCaret()
}

function Invoke-ProcessOutput {
    param([string]$FileName, [string]$Arguments)
    $psi = New-Object System.Diagnostics.ProcessStartInfo -Property @{
        FileName = $FileName; Arguments = $Arguments; WorkingDirectory = $env:USERPROFILE
        RedirectStandardInput = $true; RedirectStandardOutput = $true; RedirectStandardError = $true
        UseShellExecute = $false; CreateNoWindow = $true
    }
    $proc = [System.Diagnostics.Process]::Start($psi)
    $proc.StandardInput.Close()
    $stdout = $proc.StandardOutput.ReadToEnd()
    $stderr = $proc.StandardError.ReadToEnd()
    $proc.WaitForExit()
    if ($stdout) { $txtTerminal.AppendText("$stdout") }
    if ($stderr) { $txtTerminal.AppendText("ERROR: $stderr") }
}

$lblShort = New-Object System.Windows.Forms.Label -Property @{ Text = "Shortcuts:"; Location = "15,18"; AutoSize = $true }
$cmbShortcuts = New-Object System.Windows.Forms.ComboBox -Property @{ Location = "85,15"; Size = "290,25"; DropDownStyle = "DropDownList" }
$btnRunShort = New-Object System.Windows.Forms.Button -Property @{ Text = "Launch"; Location = "382,14"; Size = "72,26" }
$btnSaveLast = New-Object System.Windows.Forms.Button -Property @{ Text = "+ Save Last"; Location = "460,14"; Size = "88,26" }
$btnDelShort = New-Object System.Windows.Forms.Button -Property @{ Text = "Delete"; Location = "554,14"; Size = "68,26" }

function Refresh-ShortcutDropdown {
    $cmbShortcuts.Items.Clear()
    foreach ($key in $script:shortcuts.Keys) { $cmbShortcuts.Items.Add($key) | Out-Null }
    if ($cmbShortcuts.Items.Count -gt 0) { $cmbShortcuts.SelectedIndex = 0 }
}
Refresh-ShortcutDropdown

$lblFile = New-Object System.Windows.Forms.Label -Property @{ Text = "Script File:"; Location = "15,53"; AutoSize = $true }
$txtFilePath = New-Object System.Windows.Forms.TextBox -Property @{ Location = "85,50"; Size = "290,25" }
$btnBrowse = New-Object System.Windows.Forms.Button -Property @{ Text = "Browse..."; Location = "382,49"; Size = "72,26" }
$btnRunFile = New-Object System.Windows.Forms.Button -Property @{ Text = "Run File"; Location = "460,49"; Size = "88,26" }
$btnSaveFile = New-Object System.Windows.Forms.Button -Property @{ Text = "+ Shortcut"; Location = "554,49"; Size = "68,26" }

$lblShell = New-Object System.Windows.Forms.Label -Property @{ Text = "Active Shell:"; Location = "15,88"; AutoSize = $true }
$cmbShell = New-Object System.Windows.Forms.ComboBox -Property @{ Location = "85,85"; Size = "105,25"; DropDownStyle = "DropDownList" }
$cmbShell.Items.AddRange(@("PowerShell", "CMD"))
$cmbShell.SelectedIndex = 0

$lblHint = New-Object System.Windows.Forms.Label -Property @{ Text = "Type directly below (Enter = Run | Shift+Enter = New Line)"; Location = "200,88"; AutoSize = $true; ForeColor = [System.Drawing.Color]::DimGray }

$btnClear = New-Object System.Windows.Forms.Button -Property @{ Text = "Clear"; Location = "554,84"; Size = "68,26" }

$txtTerminal = New-Object System.Windows.Forms.TextBox -Property @{
    Location = "15,120"; Size = "607,345"; Multiline = $true; AcceptsReturn = $true; AcceptsTab = $true
    ScrollBars = "Vertical"; MaxLength = 0
    BackColor = [System.Drawing.Color]::FromArgb(24, 24, 24); ForeColor = [System.Drawing.Color]::LightGreen
    Font = New-Object System.Drawing.Font("Consolas", 10)
}

function Execute-ShellCommand {
    param([string]$ShellType, [string]$Cmd)
    $script:lastCmd = $Cmd
    if ($Cmd -eq "cls" -or $Cmd -eq "clear") {
        $txtTerminal.Clear()
        Write-Prompt
        return
    }
    if ($Cmd -eq "cmd") {
        $cmbShell.SelectedItem = "CMD"
        Write-Prompt
        return
    }
    if ($Cmd -eq "powershell" -or $Cmd -eq "pwsh") {
        $cmbShell.SelectedItem = "PowerShell"
        Write-Prompt
        return
    }

    $txtTerminal.AppendText("`r`n")
    if ($ShellType -eq "PowerShell") {
        try {
            $sb = [scriptblock]::Create($Cmd)
            $out = & $sb 2>&1 | Out-String
            if ($out) { $txtTerminal.AppendText($out) }
        } catch {
            $txtTerminal.AppendText("ERROR: $($_.Exception.Message)`r`n")
        }
    } else {
        $tempBat = Join-Path $env:TEMP "runner_temp_$([guid]::NewGuid().ToString('N')).bat"
        try {
            Set-Content -Path $tempBat -Value "@echo off`r`n$Cmd" -Encoding ASCII
            Invoke-ProcessOutput -FileName "cmd.exe" -Arguments "/c `"$tempBat`""
        } finally {
            if (Test-Path $tempBat) { Remove-Item $tempBat -Force -ErrorAction SilentlyContinue }
        }
    }
    Write-Prompt
}

function Execute-ScriptFile {
    param([string]$Path)
    if (-not (Test-Path $Path)) { [System.Windows.Forms.MessageBox]::Show("Script file not found:`n$Path", "File Not Found", "OK", "Warning"); return }
    $ext = [System.IO.Path]::GetExtension($Path).ToLower()
    $txtTerminal.AppendText("`r`n> Executing ($ext): $Path`r`n")
    switch ($ext) {
        ".ps1" { Invoke-ProcessOutput -FileName "powershell.exe" -Arguments "-NoProfile -ExecutionPolicy Bypass -File `"$Path`"" }
        { $_ -in ".bat", ".cmd" } { Invoke-ProcessOutput -FileName "cmd.exe" -Arguments "/c `"$Path`"" }
        ".vbs" { Invoke-ProcessOutput -FileName "cscript.exe" -Arguments "//NoLogo `"$Path`"" }
        ".reg" { Invoke-ProcessOutput -FileName "reg.exe" -Arguments "import `"$Path`"" }
        ".py"  { Invoke-ProcessOutput -FileName "python.exe" -Arguments "`"$Path`"" }
        default { Start-Process -FilePath $Path; $txtTerminal.AppendText("Launched with default Windows handler.`r`n") }
    }
    Write-Prompt
}

function Prompt-ShortcutName {
    param([string]$DefaultName = "")
    $p = New-Object System.Windows.Forms.Form -Property @{ Text = "Save Shortcut"; Size = "340,145"; StartPosition = "CenterParent"; FormBorderStyle = "FixedDialog"; MaximizeBox = $false; MinimizeBox = $false }
    $lbl = New-Object System.Windows.Forms.Label -Property @{ Text = "Enter a name for this shortcut:"; Location = "15,15"; AutoSize = $true }
    $tb = New-Object System.Windows.Forms.TextBox -Property @{ Text = $DefaultName; Location = "15,40"; Size = "295,25" }
    $ok = New-Object System.Windows.Forms.Button -Property @{ Text = "Save"; DialogResult = "OK"; Location = "150,75" }
    $cancel = New-Object System.Windows.Forms.Button -Property @{ Text = "Cancel"; DialogResult = "Cancel"; Location = "235,75" }
    $p.AcceptButton = $ok; $p.CancelButton = $cancel
    $p.Controls.AddRange(@($lbl, $tb, $ok, $cancel))
    if ($p.ShowDialog() -eq "OK" -and $tb.Text.Trim()) { return $tb.Text.Trim() }
    return $null
}

$txtTerminal.Add_KeyDown({
    if ($_.KeyCode -eq "Back" -and $txtTerminal.SelectionStart -le $script:promptStart) {
        $_.SuppressKeyPress = $true
        return
    }
    if ($_.KeyCode -eq "Delete" -and $txtTerminal.SelectionStart -lt $script:promptStart) {
        $_.SuppressKeyPress = $true
        return
    }
    if ($_.KeyCode -eq "Home") {
        $_.SuppressKeyPress = $true
        $txtTerminal.SelectionStart = $script:promptStart
        return
    }
    if ($_.KeyCode -eq "Enter" -and -not $_.Shift) {
        $_.SuppressKeyPress = $true
        $cmd = ""
        if ($txtTerminal.Text.Length -ge $script:promptStart) {
            $cmd = $txtTerminal.Text.Substring($script:promptStart).Trim()
        }
        if ($cmd) {
            Execute-ShellCommand -ShellType $cmbShell.SelectedItem -Cmd $cmd
        } else {
            Write-Prompt
        }
    }
})

$txtTerminal.Add_KeyPress({
    if ($txtTerminal.SelectionStart -lt $script:promptStart -and -not [char]::IsControl($_.KeyChar)) {
        $txtTerminal.SelectionStart = $txtTerminal.Text.Length
    }
})

$cmbShell.Add_SelectedIndexChanged({
    if ($txtTerminal.Text.Length -ge $script:promptStart) {
        $currentInput = $txtTerminal.Text.Substring($script:promptStart)
        $lineStart = $txtTerminal.Text.LastIndexOf("`n") + 1
        $txtTerminal.Text = $txtTerminal.Text.Substring(0, $lineStart)
        Write-Prompt
        $txtTerminal.AppendText($currentInput)
    }
})

$btnRunShort.Add_Click({
    $key = $cmbShortcuts.SelectedItem; if (-not $key) { return }
    $item = $script:shortcuts[$key]
    $txtTerminal.AppendText("`r`n=== Shortcut: $key ===")
    if ($item.Type -eq "File") { Execute-ScriptFile -Path $item.Target } else { Execute-ShellCommand -ShellType $item.Type -Cmd $item.Target }
})

$btnSaveLast.Add_Click({
    if (-not $script:lastCmd) { [System.Windows.Forms.MessageBox]::Show("Run a command in the terminal first.", "No Command", "OK", "Information"); return }
    $firstLine = ($script:lastCmd -split "`r?`n")[0]
    $name = Prompt-ShortcutName -DefaultName $firstLine
    if ($name) { $script:shortcuts[$name] = @{ Type = $cmbShell.SelectedItem; Target = $script:lastCmd }; Save-ShortcutsToDisk; Refresh-ShortcutDropdown; $cmbShortcuts.SelectedItem = $name; $txtTerminal.AppendText("`r`nSaved shortcut: $name"); Write-Prompt }
})

$btnDelShort.Add_Click({
    $key = $cmbShortcuts.SelectedItem; if (-not $key) { return }
    $script:shortcuts.Remove($key); Save-ShortcutsToDisk; Refresh-ShortcutDropdown
    $txtTerminal.AppendText("`r`nRemoved shortcut: $key"); Write-Prompt
})

$btnBrowse.Add_Click({
    $d = New-Object System.Windows.Forms.OpenFileDialog -Property @{ Filter = "All Scripts|*.ps1;*.bat;*.cmd;*.vbs;*.reg;*.py|All Files|*.*" }
    if ($d.ShowDialog() -eq "OK") { $txtFilePath.Text = $d.FileName }
})

$btnRunFile.Add_Click({ $path = $txtFilePath.Text.Trim(); if ($path) { Execute-ScriptFile -Path $path } })

$btnSaveFile.Add_Click({
    $path = $txtFilePath.Text.Trim()
    if (-not (Test-Path $path)) { [System.Windows.Forms.MessageBox]::Show("Select a valid file first.", "Invalid File", "OK", "Warning"); return }
    $name = Prompt-ShortcutName -DefaultName ([System.IO.Path]::GetFileNameWithoutExtension($path))
    if ($name) { $script:shortcuts[$name] = @{ Type = "File"; Target = $path }; Save-ShortcutsToDisk; Refresh-ShortcutDropdown; $cmbShortcuts.SelectedItem = $name; $txtTerminal.AppendText("`r`nSaved shortcut: $name"); Write-Prompt }
})

$btnClear.Add_Click({ $txtTerminal.Clear(); Write-Prompt })

$form.Add_Shown({ Write-Prompt; $txtTerminal.Focus() })
$form.Controls.AddRange(@($lblShort, $cmbShortcuts, $btnRunShort, $btnSaveLast, $btnDelShort, $lblFile, $txtFilePath, $btnBrowse, $btnRunFile, $btnSaveFile, $lblShell, $cmbShell, $lblHint, $btnClear, $txtTerminal))
$form.ShowDialog() | Out-Null
$form.Dispose()
