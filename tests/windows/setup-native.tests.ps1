# Explicit hosted-runner fixtures; does NOT install services or enroll any certificate.
param([ValidateSet('all','platform','runtime')][string]$Mode = 'all')
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
if ($env:GITHUB_ACTIONS -ne 'true' -or $env:OS -ne 'Windows_NT' -or $PSVersionTable.PSVersion.Major -ne 5) { throw 'Use the manual disposable Windows/PS5.1 workflow, never a working installation.' }
if (Test-Path 'C:\PHILCST-VMS') { throw 'An active installation is present; fixture refused.' }
$repo = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
$work = Join-Path $env:RUNNER_TEMP 'philcst-guided-fixture'
$evidence = Join-Path $env:RUNNER_TEMP 'philcst-guided-evidence'
New-Item -ItemType Directory -Force -Path $work, $evidence | Out-Null
Start-Transcript -Path (Join-Path $evidence ('native-fixtures-' + $Mode + '.txt'))
try {
    if ($Mode -ne 'runtime') {
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'setup.tests.ps1')
    if ($LASTEXITCODE -ne 0) { throw 'Native setup policy regression failed' }
    Add-Type -AssemblyName System.Windows.Forms
    Add-Type -AssemblyName System.Drawing
    $form = New-Object System.Windows.Forms.Form
    $form.ClientSize = New-Object Drawing.Size(620,145)
    $label = New-Object System.Windows.Forms.Label
    $label.Size = New-Object Drawing.Size(580,55)
    $form.Controls.Add($label)
    $form.CreateControl()
    $form.Dispose()
    Write-Host 'Windows Forms capability check passed; this is not interactive UAC/GUI acceptance.'
    $acl = New-Object Security.AccessControl.DirectorySecurity
    $acl.SetAccessRuleProtection($true,$false)
    foreach ($sid in 'S-1-5-32-544','S-1-5-18') {
        $rule = New-Object Security.AccessControl.FileSystemAccessRule((New-Object Security.Principal.SecurityIdentifier($sid)), 'FullControl','ContainerInherit,ObjectInherit','None','Allow')
        $acl.AddAccessRule($rule)
    }
    $aclFolder=Join-Path $work 'protected staging'
    New-Item -ItemType Directory -Path $aclFolder | Out-Null
    Set-Acl -LiteralPath $aclFolder -AclObject $acl
    if (-not (Get-Acl $aclFolder).AreAccessRulesProtected) { throw 'Staging ACL inheritance not protected' }
    Write-Host 'Native staging ACL constructor/application passed in isolated fixture.'
    . (Join-Path $repo 'deploy/windows/setup/policy.ps1')
    $echo = Join-Path $work 'argument echo.ps1'
    [IO.File]::WriteAllText($echo, 'param([string]$First,[string]$Second) @{first=$First;second=$Second} | ConvertTo-Json -Compress')
    $stdout=Join-Path $work 'argv.stdout';$stderr=Join-Path $work 'argv.stderr'
    $arguments=Join-VmsSetupArguments @('-NoProfile','-File',$echo,'C:\Test Person\trailing\','literal & value')
    $process=Start-Process powershell.exe -ArgumentList $arguments -PassThru -Wait -RedirectStandardOutput $stdout -RedirectStandardError $stderr
    if ($process.ExitCode -ne 0) { throw 'Native argument fixture process failed' }
    $values=Get-Content $stdout -Raw | ConvertFrom-Json
    if ($values.first -cne 'C:\Test Person\trailing\' -or $values.second -cne 'literal & value') { throw 'Native argument round trip differs' }
    Write-Host 'Actual Windows native argument round trip passed.'
    }
    if ($Mode -eq 'platform') { return }

    $name='PHILCST-VMS-0.1.0-d6.4-dev.ecc499bd0d7a-win64.zip'
    $zip=Join-Path $work $name
    $url='https://github.com/JonelleNequia/WEB-BASED-CCTV_AND_RFID_VEHICLE_MONITORING_SYSTEM/releases/download/v0.1.0-d6.4-dev.ecc499bd0d7a/'+$name
    Write-Host 'Downloading exact D6 ZIP with a bounded, retryable HTTPS request.'
    & curl.exe -4 --fail --location --silent --show-error --proto '=https' --proto-redir '=https' --connect-timeout 15 --max-time 600 --retry 2 --output $zip $url
    if ($LASTEXITCODE -ne 0) { throw 'Complete package download failed; no package code was executed.' }
    if ((Get-Item $zip).Length -ne 577378918 -or (Get-FileHash $zip -Algorithm SHA256).Hash.ToLowerInvariant() -ne 'a9bddedc71fd8c1efa47f77342968b171f5b0a202202d9a95be411a6f33d45ef') { throw 'Published D6 package differs; no incoming code was executed.' }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $extracted=Join-Path $work 'extracted'
    Write-Host 'Archive hash matches. Extracting full Windows package.'
    [IO.Compression.ZipFile]::ExtractToDirectory($zip,$extracted)
    $payload=Join-Path $extracted 'PHILCST-VMS'
    Write-Host 'Starting full content verification and actual packaged CPU inference.'
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $payload 'app/deploy/windows/readiness.ps1') -Root $payload -PackageOnly -VerifyContent -Inference -Json | Tee-Object -FilePath (Join-Path $evidence 'packaged-readiness.json')
    if ($LASTEXITCODE -ne 0) { throw 'Published Windows package runtime/recorded inference failed. Do not claim ready.' }
    if (Test-Path 'C:\PHILCST-VMS') { throw 'Unexpected installation root created' }
    Write-Host 'PASS: PS5.1 policy, native platform fixtures and recorded frozen runtime checks.'
    Write-Host 'NOT TESTED: interactive setup/UAC/SmartScreen, actual service installation, certificate enrollment, account setup, clean offline PC, reboot or hardware.'
} finally { Stop-Transcript }
