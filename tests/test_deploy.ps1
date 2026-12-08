<#
    test_deploy.ps1 - The first deploy over an install with no deploy record
    (#147). Runs the real Tools/deploy.ps1 against a new, empty AddOns folder
    in the temp directory, never the client's. Local only: the deploy takes
    LibGlass at its pin through References\Tools\Use-LibAt.ps1.

    An install that matches the repo but for its TOC's version line deploys.
    A TOC with a dependency added, or files in another load order, stops the
    deploy before anything is written and says why. -Force overwrites it.

    Usage: pwsh tests/test_deploy.ps1
#>

$ErrorActionPreference = "Stop"
$RepoRoot = Split-Path -Parent $PSScriptRoot
$Deploy   = Join-Path $RepoRoot "Tools\deploy.ps1"
. (Join-Path $RepoRoot "Tools\TocCheck.ps1")

$script:passed = 0; $script:failed = 0
function Check([bool]$ok, [string]$what) {
    if ($ok) { $script:passed++ } else { $script:failed++; Write-Host "  FAIL: $what" }
}

$repoToc = Get-Content (Join-Path $RepoRoot "Apotheca.toc") -Raw

# ---- The comparison itself --------------------------------------------
$crlf = $repoToc -replace "\r?\n", "`r`n"
$lf   = $repoToc -replace "\r?\n", "`n"
Check ((Compare-TocText $lf $crlf).Count -eq 0) "line endings don't count"
Check ((Compare-TocText ([char]0xFEFF + $lf + "`n`n") $lf).Count -eq 0) "a BOM and blank lines at the end don't count"
$released = $lf -replace '## Version: @project-version@', '## Version: v2.14.0'
Check ((Compare-TocText $released $lf).Count -eq 0) "a release's version line doesn't count"
Check ((Compare-TocText ($lf -replace '## Version: @project-version@', '## Version: dev') $lf).Count -eq 0) "nor deploy's 'dev'"
$noVersion = ($lf -split "`n" | Where-Object { $_ -notmatch '^## Version:' }) -join "`n"
Check ((Compare-TocText $noVersion $lf).Count -eq 0) "nor a missing version line"
$withDep = $lf -replace '## OptionalDeps: GlassActionBars', "## OptionalDeps: GlassActionBars`n## Dependencies: SomeLib"
$d = @(Compare-TocText $withDep $lf)
Check ($d.Count -eq 1 -and $d[0] -match 'only in the installed TOC: ## Dependencies: SomeLib') "an added dependency is named: $($d -join ' | ')"
$swapped = $lf -replace "ApothecaUtility.lua`nApothecaWheel.lua", "ApothecaWheel.lua`nApothecaUtility.lua"
Check ($swapped -ne $lf) "the fixture swaps two files"
$d = @(Compare-TocText $swapped $lf)
Check ($d.Count -eq 1 -and $d[0] -match 'order differs' -and $d[0] -match 'ApothecaWheel.lua') "a load-order edit is named: $($d -join ' | ')"
$d = @(Compare-TocText ($lf -replace "ApothecaGlass.lua`n", "") $lf)
Check ($d.Count -eq 1 -and $d[0] -match "only in the repo's TOC:\s+ApothecaGlass.lua") "a removed file is named: $($d -join ' | ')"
$d = @(Compare-TocText ($lf -replace "## Title: Apotheca Forever", "## Title: My Apotheca") $lf)
Check ($d.Count -eq 2) "another directive's value counts: $($d -join ' | ')"

# ---- The deploy, in a temp AddOns folder ------------------------------
$tmp = Join-Path ([System.IO.Path]::GetTempPath()) ("apotheca-deploy-test-" + [guid]::NewGuid().ToString("N"))
$dest = Join-Path $tmp "Apotheca"

# An install that matches the repo, with no deploy record, and `toc` as
# its TOC.
function New-Install([string]$toc) {
    if (Test-Path $tmp) { Remove-Item -Recurse -Force $tmp }
    New-Item -ItemType Directory -Force $dest | Out-Null
    $files = @(Get-Content (Join-Path $RepoRoot "Apotheca.toc") |
        Where-Object { $_ -and -not $_.StartsWith("#") } | ForEach-Object { $_.Trim() } |
        Where-Object { -not $_.StartsWith("Libs\") }) + @("Bindings.xml")
    foreach ($f in $files) { Copy-Item (Join-Path $RepoRoot $f) (Join-Path $dest $f) }
    $snd = Join-Path $RepoRoot "Sounds"
    if (Test-Path $snd) { Copy-Item $snd (Join-Path $dest "Sounds") -Recurse }
    Set-Content -Path (Join-Path $dest "Apotheca.toc") -Value $toc -NoNewline
}
# Every file under the temp AddOns folder, with its hash.
function Get-Tree {
    (Get-ChildItem $tmp -Recurse -File | Sort-Object FullName |
        ForEach-Object { "$($_.FullName.Substring($tmp.Length)) $((Get-FileHash $_.FullName).Hash)" }) -join "`n"
}
# -NoLib: LibGlass can't be found (-SiblingLibs, $env:LIBGLASS nowhere).
function Invoke-Deploy([switch]$Force, [switch]$NoLib) {
    $a = @("-NoProfile", "-File", $Deploy, "-AddOnsPath", $tmp)
    if ($Force) { $a += "-Force" }
    if ($NoLib) { $a += "-SiblingLibs" }
    $saved = $env:LIBGLASS
    if ($NoLib) { $env:LIBGLASS = Join-Path $tmp "no-such-libglass" }
    $out = & pwsh @a 2>&1 | Out-String
    $code = $LASTEXITCODE
    $env:LIBGLASS = $saved
    # One line: Write-Error wraps its message with "|" margins.
    $out = ($out -replace '\s*\r?\n\s*\|?\s*', ' ')
    return @{ code = $code; out = $out }
}
$manifest = Join-Path $dest ".apotheca-deploy.txt"
$libs     = Join-Path $dest "Libs"
$installedToc = Join-Path $dest "Apotheca.toc"

try {
    # A version-only difference (a release's TOC): deploys.
    New-Install $released
    $r = Invoke-Deploy
    Check ($r.code -eq 0) "version-only difference: the deploy runs (exit $($r.code)): $($r.out)"
    Check (Test-Path $manifest) "and records what it wrote"
    Check (Test-Path (Join-Path $libs "LibGlass-1.0")) "LibGlass deployed"
    Check ((Get-Content $installedToc -Raw) -match '## Version: dev') "the TOC now says dev"

    # An added dependency: refused before the first write.
    New-Install $withDep
    $before = Get-Tree
    $r = Invoke-Deploy
    Check ($r.code -ne 0) "an added dependency: the deploy stops"
    Check ($r.out -match 'Apotheca\.toc' -and $r.out -match '## Dependencies: SomeLib') "and names the TOC and the line: $($r.out)"
    Check ($r.out -match 'Nothing was written') "and says nothing was written"
    Check ((Get-Tree) -eq $before) "nothing under AddOns changed"
    Check (-not (Test-Path $libs) -and -not (Test-Path $manifest)) "no LibGlass, no record"
    Check ($r.out -notmatch 'LIBGLASS =') "the LibGlass pin isn't even resolved (no cache written)"

    # Another load order: refused too.
    New-Install $swapped
    $before = Get-Tree
    $r = Invoke-Deploy
    Check ($r.code -ne 0) "a load-order edit: the deploy stops"
    Check ($r.out -match 'order differs') "and says the order differs: $($r.out)"
    Check ((Get-Tree) -eq $before) "nothing under AddOns changed"

    # LibGlass unavailable: the installed files are checked first, so the
    # conflict is still reported, and nothing is written (Codex on #155).
    New-Install $withDep
    $before = Get-Tree
    $r = Invoke-Deploy -NoLib
    Check ($r.code -ne 0) "no LibGlass, an added dependency: the deploy stops"
    Check ($r.out -match '## Dependencies: SomeLib' -and $r.out -match 'Nothing was written') "on the TOC conflict: $($r.out)"
    Check ($r.out -notmatch 'LibGlass checkout not found') "before LibGlass is looked for"
    Check ((Get-Tree) -eq $before) "nothing under AddOns changed"
    # The same setup with a matching install: it really has no LibGlass.
    New-Install $released
    $before = Get-Tree
    $r = Invoke-Deploy -NoLib
    Check ($r.code -ne 0 -and $r.out -match 'LibGlass checkout not found') "a matching install, no LibGlass: stops on LibGlass: $($r.out)"
    Check ((Get-Tree) -eq $before) "nothing under AddOns changed"
    # A first install, no LibGlass: not even the addon folder is made.
    Remove-Item -Recurse -Force $dest
    $r = Invoke-Deploy -NoLib
    Check ($r.code -ne 0 -and -not (Test-Path $dest)) "no install and no LibGlass: no Apotheca folder made"

    # -Force overwrites it.
    New-Install $withDep
    $r = Invoke-Deploy -Force
    Check ($r.code -eq 0) "-Force: the deploy runs (exit $($r.code)): $($r.out)"
    $now = Get-Content $installedToc -Raw
    Check ($now -notmatch 'SomeLib' -and $now -match '## Version: dev') "the repo's TOC replaced the edited one"
    Check (Test-Path $manifest) "and is recorded"

    # Recorded now: a later edit is caught by the record, as before.
    Add-Content -Path $installedToc -Value "`n## Dependencies: SomeLib"
    $r = Invoke-Deploy
    Check ($r.code -ne 0 -and $r.out -match 'Apotheca\.toc') "after a recorded deploy, an edited TOC still stops it"
} finally {
    if (Test-Path $tmp) { Remove-Item -Recurse -Force $tmp }
}

Write-Host "test_deploy: $script:passed passed, $script:failed failed"
if ($script:failed -gt 0) { exit 1 }
