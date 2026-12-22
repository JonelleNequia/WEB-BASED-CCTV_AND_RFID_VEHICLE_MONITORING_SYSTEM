$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '../../deploy/windows/setup/policy.ps1')
$work = Join-Path ([IO.Path]::GetTempPath()) ('vms-setup-fixture-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory $work | Out-Null
$script:count = 0
function Check([bool]$Condition, [string]$Name) {
    if (-not $Condition) { throw "FAIL: $Name" }
    $script:count++; Write-Host "PASS $Name"
}
function Reject([scriptblock]$Body) {
    $failed = $false
    try { & $Body | Out-Null } catch { $failed = $true }
    Check $failed 'invalid input/failed step rejected'
}
try {
    $file = Join-Path $work 'PHILCST-VMS-1.0.0-dev.fixture-win64.zip'
    [IO.File]::WriteAllText($file, 'isolated fake package bytes')
    $candidate = [pscustomobject]@{schema='philcst.windows-setup.v1';product='philcst-vms';channel='development';version='1.0.0-dev.fixture';build_identity='fixture only';source_sha256=('a'*64);filename=(Split-Path $file -Leaf);bytes=(Get-Item $file).Length;sha256=(Get-FileHash $file).Hash.ToLowerInvariant()}
    $meta = Join-Path $work 'candidate.json'
    $candidate | ConvertTo-Json | Set-Content $meta
    $parsed = Read-VmsSetupCandidate $meta
    Assert-VmsSetupPackage $file $parsed
    Check ($parsed.version -eq '1.0.0-dev.fixture') 'exact isolated package accepted'
    Check ((Join-VmsSetupArguments @('C:\Users\Test Person\payload', 'a"b', 'C:\trailing\', 'x&y')) -ceq '"C:\Users\Test Person\payload" "a\"b" "C:\trailing\\" "x&y"') 'spaces, quotes, trailing slash and ampersand remain literal native arguments'
    Reject { Assert-VmsSetupPackage (Join-Path $work 'missing.zip') $parsed }
    [IO.File]::WriteAllText($file, 'tampered package bytes')
    Reject { Assert-VmsSetupPackage $file $parsed }
    $candidate.channel = 'release';$candidate | ConvertTo-Json | Set-Content $meta
    Reject { Read-VmsSetupCandidate $meta };$candidate.channel = 'development'
    $candidate.bytes=$true;$candidate | ConvertTo-Json | Set-Content $meta
    Reject { Read-VmsSetupCandidate $meta }
    $info = [pscustomobject]@{version=$candidate.version;build_identity=$candidate.build_identity;architecture='win_amd64';channel='development';source=@{source_sha256=$candidate.source_sha256}}
    Assert-VmsSetupIdentity $info $candidate
    $info.architecture='arm64';Reject { Assert-VmsSetupIdentity $info $candidate };$info.architecture='win_amd64'
    $info.source.source_sha256='b'*64;Reject { Assert-VmsSetupIdentity $info $candidate }
    $status = [pscustomobject]@{https_ready=$true;certificates=@(@{kind='root';sha256=('c'*64)})}
    $script:effects = @()
    $secret = Join-Path $work 'synthetic-secret.txt';[IO.File]::WriteAllText($secret,'private fixture, not an installation')
    $before=(Get-FileHash $secret).Hash
    $result=Invoke-VmsSetupCompletion {$status} {$false} {$script:effects+='trust'} {$script:effects+='shortcut'} {$script:effects+='open'}
    Check ($result -eq 'certificate-pending' -and $script:effects.Count -eq 0) 'declined certificate never trusts/opens or claims ready'
    $result=Invoke-VmsSetupCompletion {$status} {$true} {param($fp);Check ($fp -eq ('c'*64)) 'verified installation fingerprint passed';$script:effects+='trust'} {$script:effects+='shortcut'} {$script:effects+='open'}
    Check ($result -eq 'ready' -and ($script:effects -join ',') -eq 'trust,shortcut,open') 'completion order: trust before shortcut before browser'
    $script:effects=@()
    Reject { Invoke-VmsSetupCompletion {$status} {$true} {throw 'synthetic trust failure'} {$script:effects+='shortcut'} {$script:effects+='open'} }
    Check ($script:effects.Count -eq 0) 'trust failure cannot open browser'
    $status.https_ready=$false;Reject { Get-VmsSetupRootFingerprint $status };$status.https_ready=$true
    $status.certificates+=@{kind='root';sha256=('d'*64)};Reject { Get-VmsSetupRootFingerprint $status }
    Check ((Get-FileHash $secret).Hash -eq $before) 'synthetic state/secret unchanged'
    Write-Host "$script:count setup checks passed. No installation or trust-store mutation."
} finally { Remove-Item -LiteralPath $work -Recurse -Force }
