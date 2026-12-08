<#
    deploy.ps1 - Deploy Apotheca into the WoW: Forever AddOns folder.

    The repo keeps `## Version: @project-version@` because the CurseForge
    packager substitutes it at release time. The client would show that
    literal token, so the deployed copy gets `## Version: dev`. The repo
    copy is never modified.

    The file list comes from the TOC, so a new file is deployed the day it
    is added there, plus Bindings.xml, which the client loads without a TOC
    line (#42).

    Local edits have been made directly in the AddOns folder before and
    existed nowhere in git. So every deploy records a hash of each file it
    wrote (.apotheca-deploy.txt in the install), and the next deploy refuses
    to overwrite a file whose content no longer matches that record. An
    install with no record, from before this script, is compared against the
    repo instead: its TOC too, where only the `## Version:` line may differ
    (#147, Tools/TocCheck.ps1). -Force overwrites anyway.

    -Probe also installs the development-only probe (Tools/ApothecaProbe, a
    ForeverProbe module: /fp apo) as its own AddOns folder, through the deploy
    of its host, ForeverProbe ($env:FOREVERPROBE or ..\ForeverProbe), with
    -Module (#122; ForeverProbe's docs/GUIDE.md, section 6). That deploy checks
    the module before copying anything, the host included, stamps the copy's
    TOC with the commit and lints the module's globals (a copy that fails
    after the checks may leave either partly deployed). -ProbeOnly deploys the
    host and the probe, not Apotheca. Neither is ever packaged for players.

    The glass material is the embedded LibGlass-1.0 (the wheel's look, #94).
    The packager fetches it into Libs\LibGlass-1.0 (.pkgmeta externals); here
    the library's own deploy.ps1 copies it, first, so a refusal leaves
    Apotheca as it was.

    Which LibGlass (#124): by default the .pkgmeta pin, as a clean cached
    copy from References\Tools\Use-LibAt.ps1 (-Pin -KeepSet -PassThru), so a
    plain deploy never ships another session's work in the sibling
    checkout. An $env:LIBGLASS set on purpose (Use-LibAt.ps1 -Lib LibGlass
    -PR <n> -Deploy sets it) is kept. If the pin can't be resolved the
    deploy stops; it never falls back to the sibling. -SiblingLibs skips
    all that and takes $env:LIBGLASS, else ..\LibGlass, as before: for
    trying local library work, with a warning when it is off the pin.

    A file this script installed earlier that the TOC no longer lists (the
    probe used to live inside Apotheca) is removed, but only if it is
    unchanged since it was deployed.

    Usage:
        pwsh Tools/deploy.ps1
        pwsh Tools/deploy.ps1 -Probe
        pwsh Tools/deploy.ps1 -ProbeOnly
        pwsh Tools/deploy.ps1 -Force
        pwsh Tools/deploy.ps1 -SiblingLibs
        pwsh Tools/deploy.ps1 -AddOnsPath "D:\...\_forever_\Interface\AddOns"
#>

param(
    [string]$AddOnsPath = "C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns",
    [switch]$Force,
    [switch]$Probe,
    [switch]$ProbeOnly,
    [switch]$SiblingLibs
)

$ErrorActionPreference = "Stop"
$RepoRoot = Split-Path -Parent $PSScriptRoot
$TocPath  = Join-Path $RepoRoot "Apotheca.toc"

if (-not (Test-Path $AddOnsPath)) {
    Write-Error "AddOns path not found: $AddOnsPath"
    exit 1
}

. (Join-Path $PSScriptRoot "LibGlassPin.ps1")
. (Join-Path $PSScriptRoot "TocCheck.ps1")
$ForeverProbe = if ($env:FOREVERPROBE) { $env:FOREVERPROBE } else { Join-Path (Split-Path -Parent $RepoRoot) "ForeverProbe" }

# The probe and its host, through ForeverProbe's own deploy -Module (#122):
# it checks the module (TOC dependency, listed files, luac -p) before
# copying anything, the host included, then deploys the host, then the
# module, stamps its TOC and lints its globals.
function Deploy-Probe {
    if (-not (Test-Path -LiteralPath (Join-Path $ForeverProbe "Tools\deploy.ps1"))) {
        Write-Error "ForeverProbe checkout not found at $ForeverProbe (or set `$env:FOREVERPROBE)"; exit 1
    }
    & pwsh -NoProfile -File (Join-Path $ForeverProbe "Tools\deploy.ps1") -AddOnsPath $AddOnsPath `
        -Module (Join-Path $RepoRoot "Tools\ApothecaProbe")
    # Its checks refuse before copying anything, but a copy that fails
    # (an unwritable folder) exits the same way after the host, or part of
    # the module, was written: this script can't tell which (Codex on #129).
    if ($LASTEXITCODE -ne 0) {
        Write-Error ("ForeverProbe's deploy failed (exit $LASTEXITCODE). A refusal from its checks copied " +
            "nothing; a failure while copying may have left ForeverProbe or ApothecaProbe partly deployed. " +
            "Its output above says which.")
        exit 1
    }
}

if ($ProbeOnly) { Deploy-Probe; exit 0 }

# Lua files, in TOC order: every non-comment, non-blank line but the
# library's, which LibGlass's deploy installs.
$luaFiles = @(Get-Content $TocPath |
    Where-Object { $_ -and -not $_.StartsWith("#") } |
    ForEach-Object { $_.Trim() } |
    Where-Object { -not $_.StartsWith("Libs\") })

foreach ($f in $luaFiles) {
    if (-not (Test-Path (Join-Path $RepoRoot $f))) {
        Write-Error "The TOC lists $f, which does not exist in the repo."
        exit 1
    }
}

$dest     = Join-Path $AddOnsPath "Apotheca"
$manifest = Join-Path $dest ".apotheca-deploy.txt"

function Get-Hash([string]$path) { (Get-FileHash -Algorithm SHA256 $path).Hash }

# What the last deploy wrote: name -> hash.
$recorded = @{}
if (Test-Path $manifest) {
    foreach ($line in Get-Content $manifest) {
        $name, $hash = $line -split "\s+", 2
        if ($name -and $hash) { $recorded[$name] = $hash }
    }
}

$tocText = (Get-Content $TocPath -Raw) -replace '@project-version@', 'dev'
# Bindings.xml loads from the addon folder by name, never from the TOC, and
# the sounds by path (the wheel's, #94).
$extraFiles = @("Bindings.xml") + @(Get-ChildItem (Join-Path $RepoRoot "Sounds") -File -ErrorAction SilentlyContinue |
    ForEach-Object { "Sounds/$($_.Name)" })
$copied  = $luaFiles + $extraFiles
$shipped = @("Apotheca.toc") + $copied

# Refuse to clobber anything edited in place since the last deploy.
$changed = @()
$tocDiff = @()
foreach ($name in $shipped) {
    $installed = Join-Path $dest $name
    if (-not (Test-Path $installed)) { continue }
    $now = Get-Hash $installed
    if ($recorded.ContainsKey($name)) {
        if ($now -ne $recorded[$name]) { $changed += $name }
    } elseif ($name -eq "Apotheca.toc") {
        # No record yet: the TOC may differ from the repo's by its version
        # line only (a release's, or "dev"). Anything else is a local edit
        # (#147).
        $tocDiff = @(Compare-TocText (Get-Content $installed -Raw) (Get-Content $TocPath -Raw))
        if ($tocDiff.Count -gt 0) { $changed += $name }
    } else {
        # No record yet: an install from before this script. Compare with the repo.
        if ($now -ne (Get-Hash (Join-Path $RepoRoot $name))) { $changed += $name }
    }
}
if ($changed.Count -gt 0 -and -not $Force) {
    # Printed first, a line each: Write-Error wraps its message.
    if ($tocDiff.Count -gt 0) {
        Write-Host "The installed Apotheca.toc differs from the repo's beyond its version line:"
        $tocDiff | ForEach-Object { Write-Host $_ }
    }
    Write-Error ("These installed files were changed since the last deploy and would be " +
        "overwritten: $($changed -join ', '). Diff them against the repo and bring any " +
        "local edits into git, or rerun with -Force. Nothing was written.")
    exit 1
}

# Everything above only read: the installed files are checked before the
# library is resolved, which may write its cache or fail (Codex on #155),
# so a conflict is reported, with nothing written, whatever LibGlass does.

# LibGlass at its .pkgmeta pin, unless -SiblingLibs (#124). $libs is never
# copied into $env:, so a second deploy in this shell gets its own pins.
if ($SiblingLibs) {
    $LibGlass = if ($env:LIBGLASS) { $env:LIBGLASS } else { Join-Path (Split-Path -Parent $RepoRoot) "LibGlass" }
    Write-Host "LibGlass from $LibGlass (-SiblingLibs)"
} else {
    $useLibAt = "C:\Projects\WoW\References\Tools\Use-LibAt.ps1"
    $libs = $null
    $global:LASTEXITCODE = 0
    try {
        $libs = & $useLibAt -Repo $RepoRoot -Pin -KeepSet -PassThru
    } catch {
        Write-Error "Use-LibAt.ps1 could not resolve the .pkgmeta pins: $_ (-SiblingLibs deploys the sibling checkout instead)"; exit 1
    }
    if ($LASTEXITCODE -ne 0 -or -not $libs -or -not $libs.LIBGLASS) {
        Write-Error "Use-LibAt.ps1 gave no LibGlass at the pin (exit $LASTEXITCODE); nothing was deployed. -SiblingLibs deploys the sibling checkout instead."; exit 1
    }
    $LibGlass = $libs.LIBGLASS
}

if (-not (Test-Path -LiteralPath (Join-Path $LibGlass "Tools\deploy.ps1"))) {
    Write-Error "LibGlass checkout not found at $LibGlass (clone github.com/Spotnick2/LibGlass there, or set `$env:LIBGLASS)"
    exit 1
}

New-Item -ItemType Directory -Force $dest | Out-Null

# The library first: its deploy checks the checkout and may refuse, and a
# refusal must leave the deployed addon as it was.
Write-LibGlassPinStatus $RepoRoot $LibGlass "this deploy tests a library the release won't ship"
& pwsh -NoProfile -File (Join-Path $LibGlass "Tools\deploy.ps1") -Addon Apotheca -AddOnsPath $AddOnsPath
if ($LASTEXITCODE -ne 0) { Write-Error "LibGlass deploy refused; Apotheca was not touched"; exit 1 }

Get-ChildItem $dest -File | Where-Object {
    $shipped -notcontains $_.Name -and $_.Name -ne ".apotheca-deploy.txt"
} | ForEach-Object {
    # Ours and untouched: a file an earlier deploy wrote that is no longer shipped.
    if ($recorded.ContainsKey($_.Name) -and (Get-Hash $_.FullName) -eq $recorded[$_.Name]) {
        Remove-Item $_.FullName
        Write-Host "Removed $($_.Name): no longer in the TOC, unchanged since it was deployed"
    } else {
        Write-Warning "Installed file not in the repo's TOC: $($_.Name) (left in place)"
    }
}

foreach ($f in $copied) {
    $dir = Split-Path (Join-Path $dest $f) -Parent
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir | Out-Null }
    Copy-Item (Join-Path $RepoRoot $f) (Join-Path $dest $f) -Force
}
Set-Content -Path (Join-Path $dest "Apotheca.toc") -Value $tocText -NoNewline

$shipped | ForEach-Object { "$_ $(Get-Hash (Join-Path $dest $_))" } | Set-Content $manifest

Write-Host "Deployed Apotheca ($($luaFiles.Count) Lua files, $($extraFiles.Count) other files) to $dest"

if ($Probe) { Deploy-Probe }
