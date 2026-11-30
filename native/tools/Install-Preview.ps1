# Eldervale preview installation is side-by-side, not an in-place patch.
# Run only from a ZIP downloaded from the repository's successful validation run.
[CmdletBinding()]
param(
    [string]$Source = $PSScriptRoot,
    [string]$Destination = (Join-Path $env:LOCALAPPDATA 'EldervaleIRL\Previews'),
    [switch]$VerifyOnly,
    [switch]$DesktopShortcut
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$Source = [IO.Path]::GetFullPath($Source)
$Destination = [IO.Path]::GetFullPath($Destination)
function Assert-RegularFile([string]$Path) {
    $file = Get-Item -LiteralPath $Path -Force
    if ($file.PSIsContainer -or ($file.Attributes -band [IO.FileAttributes]::ReparsePoint)) { throw "Not a regular file: $Path" }
    return $file
}
function Test-Package([string]$Folder) {
    $root = Get-Item -LiteralPath $Folder -Force
    if (!$root.PSIsContainer -or ($root.Attributes -band [IO.FileAttributes]::ReparsePoint)) { throw 'Invalid package directory' }
    $manifestPath = Join-Path $Folder 'PACKAGE.json'
    $manifestFile = Assert-RegularFile $manifestPath
    if ($manifestFile.Length -gt 65536) { throw 'Manifest too large' }
    $m = Get-Content -LiteralPath $manifestPath -Raw | ConvertFrom-Json
    if ($m.channel -cne 'native-preview' -or $m.architecture -cne 'windows-x86_64' -or $m.progression -cne 'read-only' -or $m.source -cnotmatch '^[a-f0-9]{40}$' -or $m.version -cnotmatch '^\d{1,4}\.\d{1,4}\.\d{1,4}$' -or [string]$m.run_id -cnotmatch '^[1-9][0-9]{0,15} { throw 'Invalid preview identity' }
    $required = @('Eldervale.exe','Eldervale.pck','README.md','PBR-ASSET-CREDITS.json','SOURCE_COMMIT.txt','release_info.json','Install-Preview.ps1')
    $allowed = $required + @('Eldervale.console.exe','Eldervale_console.exe','Eldervale-console.exe')
    $seen = @{}
    foreach ($entry in $m.files) {
        if ($entry.name -cnotin $allowed -or $seen.ContainsKey($entry.name) -or $entry.sha256 -cnotmatch '^[a-f0-9]{64}$' -or $entry.bytes -le 0) { throw 'Invalid or duplicate manifest entry' }
        $seen[$entry.name] = $true
        $file = Assert-RegularFile (Join-Path $Folder $entry.name)
        if ($file.Length -ne $entry.bytes -or (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant() -cne $entry.sha256) { throw "Checksum mismatch: $($entry.name)" }
    }
    foreach ($name in $required) { if (!$seen.ContainsKey($name)) { throw "Missing $name" } }
    $sourceCommit = (Get-Content -LiteralPath (Join-Path $Folder 'SOURCE_COMMIT.txt') -Raw).Trim()
    $info = Get-Content -LiteralPath (Join-Path $Folder 'release_info.json') -Raw | ConvertFrom-Json
    if ($sourceCommit -cne $m.source -or $info.source -cne $m.source -or $info.version -cne $m.version -or $info.run_id -ne $m.run_id) { throw 'Build identities disagree' }
    $sums = Assert-RegularFile (Join-Path $Folder 'SHA256SUMS.txt')
    if ($sums.Length -gt 16384) { throw 'Checksum list too large' }
    $checks = @{}
    foreach ($line in Get-Content -LiteralPath $sums.FullName) {
        if ($line -cnotmatch '^([a-f0-9]{64})  ([A-Za-z0-9._-]+)$') { throw 'Invalid checksum line' }
        $digest = $Matches[1]; $name = $Matches[2]
        if ($checks.ContainsKey($name) -or ($name -cne 'PACKAGE.json' -and !$seen.ContainsKey($name))) { throw 'Unexpected checksum entry' }
        if ((Get-FileHash -LiteralPath (Join-Path $Folder $name) -Algorithm SHA256).Hash.ToLowerInvariant() -cne $digest) { throw "Checksum list mismatch: $name" }
        $checks[$name] = $true
    }
    if ($checks.Count -ne ($seen.Count+1) -or !$checks.ContainsKey('PACKAGE.json')) { throw 'Incomplete checksum list' }
    return $m
}
$m = Test-Package $Source
Write-Host "Verified preview $($m.version), commit $($m.source), run $($m.run_id)"
if ($VerifyOnly) { return }
$versionFolder = "$($m.version)-$($m.source.Substring(0,12))-$($m.run_id)"
$target = Join-Path $Destination $versionFolder
if ([IO.Path]::GetFullPath($target) -eq $Source) { throw 'Source and target are identical' }
if (Test-Path -LiteralPath $target) {
    $existing = Test-Package $target
    if ($existing.source -cne $m.source -or $existing.run_id -ne $m.run_id -or (Get-FileHash -LiteralPath (Join-Path $Source 'PACKAGE.json')).Hash -cne (Get-FileHash -LiteralPath (Join-Path $target 'PACKAGE.json')).Hash) { throw 'Existing version differs; no files overwritten' }
} else {
    New-Item -ItemType Directory -Path $Destination -Force | Out-Null
    $stage = Join-Path $Destination ('.staging-'+[guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $stage | Out-Null
    try {
        foreach ($entry in $m.files) { Copy-Item -LiteralPath (Join-Path $Source $entry.name) -Destination (Join-Path $stage $entry.name) }
        foreach ($name in @('PACKAGE.json','SHA256SUMS.txt')) { Copy-Item -LiteralPath (Join-Path $Source $name) -Destination (Join-Path $stage $name) }
        $null = Test-Package $stage
        [IO.Directory]::Move($stage,$target)
    } finally {
        if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }
    }
}
if ($DesktopShortcut) {
    $desktop = [Environment]::GetFolderPath('DesktopDirectory')
    if ([string]::IsNullOrWhiteSpace($desktop)) { throw 'Desktop unavailable; game is installed' }
    $link = Join-Path $desktop "Eldervale Preview $versionFolder.lnk"
    if (Test-Path -LiteralPath $link) { throw 'Shortcut already exists; game is installed' }
    $shell = New-Object -ComObject WScript.Shell
    $shortcut = $shell.CreateShortcut($link)
    $shortcut.TargetPath = Join-Path $target 'Eldervale.exe'
    $shortcut.WorkingDirectory = $target
    $shortcut.Description = 'Eldervale Native read-only preview'
    $shortcut.Save()
}
Write-Host "Installed: $target"
Write-Host 'Launch Eldervale.exe. Older versions and Godot user data were not modified.'
) { throw 'Invalid preview identity' }
    $required = @('Eldervale.exe','Eldervale.pck','README.md','PBR-ASSET-CREDITS.json','SOURCE_COMMIT.txt','release_info.json','Install-Preview.ps1')
    $allowed = $required + @('Eldervale.console.exe','Eldervale_console.exe','Eldervale-console.exe')
    $seen = @{}
    foreach ($entry in $m.files) {
        if ($entry.name -cnotin $allowed -or $seen.ContainsKey($entry.name) -or $entry.sha256 -cnotmatch '^[a-f0-9]{64}$' -or $entry.bytes -le 0) { throw 'Invalid or duplicate manifest entry' }
        $seen[$entry.name] = $true
        $file = Assert-RegularFile (Join-Path $Folder $entry.name)
        if ($file.Length -ne $entry.bytes -or (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant() -cne $entry.sha256) { throw "Checksum mismatch: $($entry.name)" }
    }
    foreach ($name in $required) { if (!$seen.ContainsKey($name)) { throw "Missing $name" } }
    $sourceCommit = (Get-Content -LiteralPath (Join-Path $Folder 'SOURCE_COMMIT.txt') -Raw).Trim()
    $info = Get-Content -LiteralPath (Join-Path $Folder 'release_info.json') -Raw | ConvertFrom-Json
    if ($sourceCommit -cne $m.source -or $info.source -cne $m.source -or $info.version -cne $m.version -or $info.run_id -ne $m.run_id) { throw 'Build identities disagree' }
    $sums = Assert-RegularFile (Join-Path $Folder 'SHA256SUMS.txt')
    if ($sums.Length -gt 16384) { throw 'Checksum list too large' }
    $checks = @{}
    foreach ($line in Get-Content -LiteralPath $sums.FullName) {
        if ($line -cnotmatch '^([a-f0-9]{64})  ([A-Za-z0-9._-]+)$') { throw 'Invalid checksum line' }
        $digest = $Matches[1]; $name = $Matches[2]
        if ($checks.ContainsKey($name) -or ($name -cne 'PACKAGE.json' -and !$seen.ContainsKey($name))) { throw 'Unexpected checksum entry' }
        if ((Get-FileHash -LiteralPath (Join-Path $Folder $name) -Algorithm SHA256).Hash.ToLowerInvariant() -cne $digest) { throw "Checksum list mismatch: $name" }
        $checks[$name] = $true
    }
    if ($checks.Count -ne ($seen.Count+1) -or !$checks.ContainsKey('PACKAGE.json')) { throw 'Incomplete checksum list' }
    return $m
}
$m = Test-Package $Source
Write-Host "Verified preview $($m.version), commit $($m.source), run $($m.run_id)"
if ($VerifyOnly) { return }
$versionFolder = "$($m.version)-$($m.source.Substring(0,12))-$($m.run_id)"
$target = Join-Path $Destination $versionFolder
if ([IO.Path]::GetFullPath($target) -eq $Source) { throw 'Source and target are identical' }
if (Test-Path -LiteralPath $target) {
    $existing = Test-Package $target
    if ($existing.source -cne $m.source -or $existing.run_id -ne $m.run_id -or (Get-FileHash -LiteralPath (Join-Path $Source 'PACKAGE.json')).Hash -cne (Get-FileHash -LiteralPath (Join-Path $target 'PACKAGE.json')).Hash) { throw 'Existing version differs; no files overwritten' }
} else {
    New-Item -ItemType Directory -Path $Destination -Force | Out-Null
    $stage = Join-Path $Destination ('.staging-'+[guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $stage | Out-Null
    try {
        foreach ($entry in $m.files) { Copy-Item -LiteralPath (Join-Path $Source $entry.name) -Destination (Join-Path $stage $entry.name) }
        foreach ($name in @('PACKAGE.json','SHA256SUMS.txt')) { Copy-Item -LiteralPath (Join-Path $Source $name) -Destination (Join-Path $stage $name) }
        $null = Test-Package $stage
        [IO.Directory]::Move($stage,$target)
    } finally {
        if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }
    }
}
if ($DesktopShortcut) {
    $desktop = [Environment]::GetFolderPath('DesktopDirectory')
    if ([string]::IsNullOrWhiteSpace($desktop)) { throw 'Desktop unavailable; game is installed' }
    $link = Join-Path $desktop "Eldervale Preview $versionFolder.lnk"
    if (Test-Path -LiteralPath $link) { throw 'Shortcut already exists; game is installed' }
    $shell = New-Object -ComObject WScript.Shell
    $shortcut = $shell.CreateShortcut($link)
    $shortcut.TargetPath = Join-Path $target 'Eldervale.exe'
    $shortcut.WorkingDirectory = $target
    $shortcut.Description = 'Eldervale Native read-only preview'
    $shortcut.Save()
}
Write-Host "Installed: $target"
Write-Host 'Launch Eldervale.exe. Older versions and Godot user data were not modified.'
