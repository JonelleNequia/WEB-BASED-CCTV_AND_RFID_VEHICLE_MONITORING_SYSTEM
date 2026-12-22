# Pure decisions shared by the GUI and isolated tests; no OS changes here.
function Read-VmsSetupCandidate([string]$Path) {
    $c = Get-Content -LiteralPath $Path -Raw | ConvertFrom-Json
    if ($c.schema -ne 'philcst.windows-setup.v1' -or $c.product -ne 'philcst-vms' -or $c.channel -ne 'development') { throw 'Unsupported setup metadata. Only explicit testing candidates are supported.' }
    if ($c.filename -notmatch '^PHILCST-VMS-[A-Za-z0-9.-]+-win64\.zip$' -or $c.sha256 -notmatch '^[a-f0-9]{64}$' -or $c.bytes -isnot [ValueType] -or $c.bytes -is [bool] -or $c.bytes -le 0 -or $c.bytes -ne [math]::Floor($c.bytes)) { throw 'Malformed package identity.' }
    if ($c.version -notmatch '^\d+\.\d+\.\d+-[A-Za-z0-9.-]+$' -or $c.source_sha256 -notmatch '^[a-f0-9]{64}$' -or -not $c.build_identity) { throw 'Missing candidate source identity.' }
    return $c
}

function Join-VmsSetupArguments([string[]]$Arguments) {
    # CommandLineToArgvW / CRT quoting; no cmd.exe or PowerShell -Command interpolation.
    return (@($Arguments | ForEach-Object { '"' + [regex]::Replace([regex]::Replace($_, '(\\*)"', '$1$1\"'), '(\\+)$', '$1$1') + '"' }) -join ' ')
}

function Assert-VmsSetupPackage([string]$Path, $Candidate) {
    $file = Get-Item -LiteralPath $Path -ErrorAction Stop
    if ($file.PSIsContainer -or $file.Name -cne $Candidate.filename -or $file.Length -ne $Candidate.bytes) { throw 'Wrong or incomplete ZIP. Select the complete Windows ZIP named in this setup.' }
    if ((Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant() -cne $Candidate.sha256) { throw 'ZIP checksum does not match. No package code was run. Download the correct complete ZIP again.' }
}

function Assert-VmsSetupIdentity($Info, $Candidate) {
    if ($Info.version -cne $Candidate.version -or $Info.build_identity -cne $Candidate.build_identity -or $Info.source.source_sha256 -cne $Candidate.source_sha256 -or $Info.architecture -ne 'win_amd64' -or $Info.channel -ne 'development') { throw 'Package build identity differs from this setup. Installation refused.' }
}

function Get-VmsSetupRootFingerprint($Status) {
    $roots = @($Status.certificates | Where-Object { $_.kind -eq 'root' })
    if ($roots.Count -ne 1 -or $roots[0].sha256 -cnotmatch '^[a-f0-9]{64}$' -or -not $Status.https_ready) { throw 'Installed HTTPS root/readiness could not be verified. No trust was added.' }
    return $roots[0].sha256
}

function Invoke-VmsSetupCompletion([scriptblock]$ReadStatus, [scriptblock]$Consent, [scriptblock]$Trust, [scriptblock]$Shortcuts, [scriptblock]$Open) {
    $fingerprint = Get-VmsSetupRootFingerprint (& $ReadStatus)
    # Declining certificate consent is a recoverable state, never a completed login.
    if (-not (& $Consent $fingerprint)) { return 'certificate-pending' }
    & $Trust $fingerprint
    & $Shortcuts
    & $Open
    return 'ready'
}
