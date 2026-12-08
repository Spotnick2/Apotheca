<#
    TocCheck.ps1 - Compare an installed Apotheca.toc with the repo's (#147).

    Dot-sourced by deploy.ps1. An install with no deploy record (from before
    the record, or a release an addon manager unpacked) has its TOC compared
    with the repo's before anything is written. Only the `## Version:` line
    may differ: the packager writes the release's version there, and deploy
    writes "dev". Line endings, trailing spaces and blank lines at the end
    don't count either. Any other difference (a dependency added, a file
    added, removed or moved in the load order) is a local edit, and the
    deploy refuses to overwrite it without -Force.
#>

# The TOC's lines as compared: no BOM, no line ending or trailing space, no
# `## Version:` line, no blank lines at the end. Order is kept: the load
# order is part of the TOC.
function Get-TocComparableLines([string]$text) {
    $text = $text.TrimStart([char]0xFEFF)
    $lines = [System.Collections.Generic.List[string]]::new()
    foreach ($line in ($text -split "\r?\n")) {
        $line = $line.TrimEnd()
        if ($line -match '^##\s*Version\s*:') { continue }
        $lines.Add($line)
    }
    while ($lines.Count -gt 0 -and $lines[$lines.Count - 1] -eq "") { $lines.RemoveAt($lines.Count - 1) }
    return ,$lines.ToArray()
}

# Nothing when the two TOCs differ by the version line at most; otherwise
# the lines that explain how, for the deploy's refusal.
function Compare-TocText([string]$installedText, [string]$repoText) {
    $have = Get-TocComparableLines $installedText
    $want = Get-TocComparableLines $repoText
    if (($have -join "`n") -ceq ($want -join "`n")) { return @() }

    $out = @()
    $only = @($have | Where-Object { $want -cnotcontains $_ })
    $missing = @($want | Where-Object { $have -cnotcontains $_ })
    foreach ($l in $only)    { $out += "  only in the installed TOC: $l" }
    foreach ($l in $missing) { $out += "  only in the repo's TOC:    $l" }
    if ($out.Count -eq 0) {
        # The same lines in another order: show where they part.
        for ($i = 0; $i -lt [Math]::Max($have.Count, $want.Count); $i++) {
            if ($have[$i] -cne $want[$i]) {
                $out += "  the order differs from line $($i + 1): installed '$($have[$i])', repo '$($want[$i])'"
                break
            }
        }
    }
    return $out
}
