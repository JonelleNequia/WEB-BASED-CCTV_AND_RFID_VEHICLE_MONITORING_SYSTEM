# Windows PowerShell 5.1 / Windows Forms. This helper never downloads or updates code.
$ErrorActionPreference = 'Stop'
if ($env:OS -ne 'Windows_NT') { throw 'Run this setup on a native Windows x64 PC.' }
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()
$title = 'PHILCST Windows Setup - Testing candidate'
try {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        $arguments = '-NoProfile -STA -ExecutionPolicy Bypass -File "' + $PSCommandPath + '"'
        $child = Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -ArgumentList $arguments -Verb RunAs -Wait -PassThru
        exit $child.ExitCode
    }
    $arch = if ($env:PROCESSOR_ARCHITEW6432) { $env:PROCESSOR_ARCHITEW6432 } else { $env:PROCESSOR_ARCHITECTURE }
    if ($arch -ne 'AMD64' -or -not [Environment]::Is64BitProcess -or [Environment]::OSVersion.Version.Major -lt 10) { throw 'Windows 10/11 on Intel/AMD x64 is required. Windows ARM/emulation is unsupported.' }
    . (Join-Path $PSScriptRoot 'policy.ps1')
    $candidate = Read-VmsSetupCandidate (Join-Path $PSScriptRoot 'candidate.json')
    $root = 'C:\PHILCST-VMS'
    $answer = [System.Windows.Forms.MessageBox]::Show(
        "Install PHILCST $($candidate.version) on this main server?`n`nThis is an unsigned TESTING candidate; native Windows acceptance is pending. Use a separate test PC. Existing installations and their data will not be adopted or reset.`n`nSetup checks the complete ZIP, installs to $root, then asks separately before trusting its local HTTPS certificate. No XAMPP, Python or internet dependency installation is needed.",
        $title, 'OKCancel', 'Warning', 'Button2')
    if ($answer -ne 'OK') { exit 0 }
    # Do not infer an upgrade/recovery path from an existing or partially installed root.
    if (Test-Path -LiteralPath $root) { throw "An installation folder already exists at $root. This fresh-setup helper preserves it. Ask your administrator to use its exact status/recovery or same-source workflow; do not delete it." }
    # Complete guided bundles carry the exact server ZIP beside this script.
    # Small standalone companions retain the explicit file-picker fallback.
    $package = Join-Path $PSScriptRoot $candidate.filename
    if (-not (Test-Path -LiteralPath $package -PathType Leaf)) {
        $picker = New-Object System.Windows.Forms.OpenFileDialog
        $picker.Title = 'Select the complete PHILCST Windows ZIP (keep it zipped)'
        $picker.Filter = 'PHILCST Windows package (*.zip)|*.zip'
        $picker.FileName = $candidate.filename
        $picker.InitialDirectory = Split-Path -Parent $PSScriptRoot
        if ($picker.ShowDialog() -ne 'OK') { exit 0 }
        $package = $picker.FileName
        $picker.Dispose()
    }

    # Admin-owned staging, not user-writable TEMP. No incoming code runs before hash checks.
    $work = Join-Path $env:ProgramFiles ('PHILCST-Setup-' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $work | Out-Null
    $acl = New-Object Security.AccessControl.DirectorySecurity
    $acl.SetAccessRuleProtection($true, $false)
    foreach ($sid in 'S-1-5-32-544', 'S-1-5-18') {
        $rule = New-Object Security.AccessControl.FileSystemAccessRule(
            (New-Object Security.Principal.SecurityIdentifier($sid)), 'FullControl', 'ContainerInherit,ObjectInherit', 'None', 'Allow')
        $acl.AddAccessRule($rule)
    }
    Set-Acl -LiteralPath $work -AclObject $acl
    $progress = New-Object System.Windows.Forms.Form
    $progress.Text = $title
    $progress.ClientSize = New-Object Drawing.Size(620, 145)
    $progress.StartPosition = 'CenterScreen'
    $progress.ControlBox = $false
    $stage = New-Object System.Windows.Forms.Label
    $stage.Location = New-Object Drawing.Point(20, 18)
    $stage.Size = New-Object Drawing.Size(580, 55)
    $bar = New-Object System.Windows.Forms.ProgressBar
    $bar.Location = New-Object Drawing.Point(20, 85)
    $bar.Size = New-Object Drawing.Size(580, 24)
    $bar.Style = 'Marquee'
    $progress.Controls.AddRange(@($stage, $bar))
    $progress.Show()
    function Step([string]$Text) { $stage.Text = $Text; $progress.Refresh(); [System.Windows.Forms.Application]::DoEvents(); Write-Host $Text }
    function Run-Checked([string]$Exe, [string[]]$Arguments, [string]$Name) {
        # Windows native argument quoting, including trailing backslashes. No shell/-Command.
        $quoted = Join-VmsSetupArguments $Arguments
        $stdout = Join-Path $work ($Name + '.stdout.txt')
        $stderr = Join-Path $work ($Name + '.stderr.txt')
        $process = Start-Process -FilePath $Exe -ArgumentList $quoted -PassThru -RedirectStandardOutput $stdout -RedirectStandardError $stderr
        while (-not $process.WaitForExit(200)) { [System.Windows.Forms.Application]::DoEvents() }
        $process.WaitForExit()
        if ($process.ExitCode -ne 0) { throw "$Name failed (exit $($process.ExitCode)). No reset or automatic retry was attempted. Administrator logs: $work" }
        return Get-Content -LiteralPath $stdout -Raw
    }
    Step '1 of 5 - Copying and verifying your complete ZIP. This may take a few minutes.'
    $copy = Join-Path $work $candidate.filename
    Copy-Item -LiteralPath $package -Destination $copy
    Assert-VmsSetupPackage $copy $candidate
    Step '2 of 5 - Extracting the verified offline package.'
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $destination = Join-Path $work 'payload'
    # The entire ZIP is pinned above; reject unsafe paths before system extraction as well.
    $zip = [IO.Compression.ZipFile]::OpenRead($copy)
    try {
        $names = New-Object 'Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
        foreach ($entry in $zip.Entries) {
            $name = $entry.FullName.Replace('\', '/')
            if (-not $name.StartsWith('PHILCST-VMS/') -or $name -match '(^|/)\.\.?(/|$)|[:\x00-\x1f]' -or -not $names.Add($name)) { throw 'Unsafe or duplicate ZIP path. Extraction refused.' }
        }
    } finally { $zip.Dispose() }
    [IO.Compression.ZipFile]::ExtractToDirectory($copy, $destination)
    $payload = Join-Path $destination 'PHILCST-VMS'
    Assert-VmsSetupIdentity (Get-Content (Join-Path $payload 'BUILD-INFO.json') -Raw | ConvertFrom-Json) $candidate
    Step '3 of 5 - Installing services and preparing the local system. Please keep this window open.'
    Run-Checked (Join-Path $PSHOME 'powershell.exe') @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $payload 'app\deploy\windows\install-package.ps1'), '-Payload', $payload, '-Root', $root, '-AllowDevelopmentCandidate') 'install' | Out-Null
    Step '4 of 5 - Checking the installed HTTPS identity.'
    $python = Join-Path $root 'runtime\python\python.exe'
    $network = Join-Path $root 'app\deploy\network\server.py'
    $result = Invoke-VmsSetupCompletion -ReadStatus {
        (Run-Checked $python @('-I', '-B', $network, 'status', '--root', $root) 'https-status') | ConvertFrom-Json
    } -Consent {
        param($fingerprint)
        Step '5 of 5 - Waiting for your certificate permission.'
        [System.Windows.Forms.MessageBox]::Show($progress,
            "Allow this installation's local HTTPS certificate on this Windows PC?`n`nThis adds a root certificate to Windows Trusted Root Certification Authorities. It enables https://philcst.vms.internal; a root authority is a system-wide trust decision. It is separate from software publisher signing.`n`nThe installed helper verified the certificate against its saved installation identity. SHA-256:`n$fingerprint`n`nChoose No to leave certificate setup pending. Nothing will bypass browser certificate errors.",
            'PHILCST - HTTPS certificate permission', 'YesNo', 'Question', 'Button2') -eq 'Yes'
    } -Trust {
        param($fingerprint)
        Run-Checked $python @('-I', '-B', $network, 'trust-root', '--root', $root, '--fingerprint', $fingerprint) 'https-trust' | Out-Null
    } -Shortcuts {
        $desktop = [Environment]::GetFolderPath('CommonDesktopDirectory')
        $shortcut = Join-Path $desktop 'Open PHILCST VMS.url'
        $text = "[InternetShortcut]`r`nURL=https://philcst.vms.internal`r`n"
        if ((Test-Path -LiteralPath $shortcut) -and [IO.File]::ReadAllText($shortcut) -ne $text) { throw 'An unrelated desktop shortcut already uses the PHILCST name; it was retained. Open the installed URL directly.' }
        [IO.File]::WriteAllText($shortcut, $text)
    } -Open {
        $progress.Hide()
        [System.Windows.Forms.MessageBox]::Show("Installation and HTTPS enrollment finished. Use Open PHILCST VMS on the desktop.`n`nFor the first account, your installer must privately deliver the expiring setup code from:`n$root\config\setup\first-admin.txt`n`nDo not send that code in screenshots or chat. There is no default password.", $title, 'OK', 'Information') | Out-Null
        # Shell-open from this elevated process would launch the browser as administrator.
        # Use Explorer so the user's normal desktop session opens the page instead.
        Start-Process -FilePath (Join-Path $env:WINDIR 'explorer.exe') -ArgumentList 'https://philcst.vms.internal/setup'
    }
    if ($result -eq 'certificate-pending') {
        $progress.Hide()
        [System.Windows.Forms.MessageBox]::Show("Installation finished; HTTPS permission is still pending. Do not bypass browser warnings. Ask the administrator to complete certificate enrollment using OPERATOR-GUIDE.md.`n`nInstalled files/data are retained. Do not delete the installation or rerun a fresh install.", $title, 'OK', 'Warning') | Out-Null
    }
    $progress.Close()
    Write-Host "Setup result: $result. Private administrator logs: $work"
} catch {
    if ($progress) { $progress.Close() }
    [System.Windows.Forms.MessageBox]::Show($_.Exception.Message, $title, 'OK', 'Error') | Out-Null
    Write-Error $_.Exception.Message
    exit 1
}
