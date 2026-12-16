<#
.SYNOPSIS
    Syncs FunctionsToExport in PSFive9CloudAPI.psd1 with the files in the public folder.

.DESCRIPTION
    PowerShell auto-loads a module in a new session only if the command names are listed
    in the manifest. Run this after adding, renaming or removing a public function.
    Edits the manifest as text, so the rest of the file is left untouched.

.PARAMETER Bump
    Optionally bump ModuleVersion (Patch, Minor or Major). Required for the auto-update
    in Connect-Five9Cloud to pick up a release.

.PARAMETER Check
    Do not write anything. Exit with code 1 if the manifest is out of date (useful for CI).

.EXAMPLE
    .\Update-Manifest.ps1
.EXAMPLE
    .\Update-Manifest.ps1 -Bump Patch
.EXAMPLE
    .\Update-Manifest.ps1 -Check
#>
[CmdletBinding()]
param(
    [ValidateSet('None', 'Patch', 'Minor', 'Major')]
    [string]$Bump = 'None',

    [switch]$Check
)

$ErrorActionPreference = 'Stop'

$manifestPath = Join-Path $PSScriptRoot 'PSFive9CloudAPI.psd1'
if (-not (Test-Path $manifestPath)) { throw "Manifest not found: $manifestPath" }

# Find the public folder regardless of case (Public / public)
$publicDir = Get-ChildItem -Path $PSScriptRoot -Directory |
             Where-Object { $_.Name -ieq 'public' } |
             Select-Object -First 1
if (-not $publicDir) { throw "No 'public' folder found in $PSScriptRoot" }

$files = @(Get-ChildItem -Path $publicDir.FullName -Filter '*.ps1' -Recurse |
           Where-Object { $_.Name -notmatch '\.Tests\.ps1$' })
if ($files.Count -eq 0) { throw "No .ps1 files found in $($publicDir.FullName)" }

$dupes = $files | Group-Object BaseName | Where-Object { $_.Count -gt 1 }
if ($dupes) { throw "Duplicate function file names: $($dupes.Name -join ', ')" }

# Sanity checks: file parses, and defines a function matching its file name
foreach ($f in $files) {
    $tokens = $null; $errors = $null
    $ast = [System.Management.Automation.Language.Parser]::ParseFile($f.FullName, [ref]$tokens, [ref]$errors)
    if ($errors -and $errors.Count -gt 0) {
        throw "Syntax error in $($f.Name): $($errors[0].Message)"
    }
    $defined = @($ast.FindAll({ param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $false) |
                 ForEach-Object { $_.Name })
    if ($defined -notcontains $f.BaseName) {
        Write-Warning "$($f.Name) does not define a function named '$($f.BaseName)'. It will be exported by file name and may not exist."
    }
}

$names = @($files.BaseName | Sort-Object -Unique)

# ── Edit the manifest text ────────────────────────────────────────────────────
$text = [System.IO.File]::ReadAllText($manifestPath)
$nl   = if ($text -match "`r`n") { "`r`n" } else { "`n" }

# Also consumes any comma-separated entries left after the list (e.g. @(...), 'A', 'B'),
# which would otherwise turn the generated list into a single nested element.
$pattern = '(?m)^(?<indent>[ \t]*)FunctionsToExport\s*=\s*(?:@\([^)]*\)|''[^'']*''|"[^"]*")(?:\s*,\s*(?:''[^'']*''|"[^"]*"))*'
if ($text -notmatch $pattern) { throw "Could not find an active FunctionsToExport entry in the manifest." }

$new = [regex]::Replace($text, $pattern, {
    param($m)
    $indent = $m.Groups['indent'].Value
    $items  = ($names | ForEach-Object { "$indent    '$_'" }) -join $nl
    "${indent}FunctionsToExport = @($nl$items$nl$indent)"
})

# Checks what PowerShell will actually export, not just the text of the list
function Test-ExportList ([string]$Path) {
    $listed = @((Import-PowerShellDataFile -Path $Path).FunctionsToExport)
    $nested = @($listed | Where-Object { $_ -isnot [string] })
    if ($nested.Count -gt 0) { return "FunctionsToExport contains a nested list; leftover entries follow the generated list." }
    $diff = @(Compare-Object -ReferenceObject $names -DifferenceObject $listed)
    if ($diff.Count -gt 0) { return "FunctionsToExport differs from the public folder: $(($diff | ForEach-Object { $_.InputObject }) -join ', ')" }
    return $null
}

if ($Check) {
    $problem = Test-ExportList $manifestPath
    if ($problem) {
        Write-Error "PSFive9CloudAPI.psd1: $problem Run .\Update-Manifest.ps1"
        exit 1
    }
    if ($new -ne $text) {
        Write-Error "PSFive9CloudAPI.psd1 FunctionsToExport is out of date. Run .\Update-Manifest.ps1"
        exit 1
    }
    Write-Host "Manifest is up to date ($($names.Count) functions)." -ForegroundColor Green
    exit 0
}

# ── Optional version bump ─────────────────────────────────────────────────────
if ($Bump -ne 'None') {
    $verPattern = '(?m)^(?<pre>[ \t]*ModuleVersion\s*=\s*)''(?<ver>\d+(?:\.\d+){1,3})'''
    $vm = [regex]::Match($new, $verPattern)
    if (-not $vm.Success) { throw "Could not find ModuleVersion in the manifest." }

    $v = [version]$vm.Groups['ver'].Value
    $build = [Math]::Max($v.Build, 0)
    switch ($Bump) {
        'Major' { $nv = [version]::new($v.Major + 1, 0, 0) }
        'Minor' { $nv = [version]::new($v.Major, $v.Minor + 1, 0) }
        'Patch' { $nv = [version]::new($v.Major, $v.Minor, $build + 1) }
    }
    $new = $new.Remove($vm.Index, $vm.Length).Insert($vm.Index, "$($vm.Groups['pre'].Value)'$nv'")
    Write-Host "ModuleVersion: $v -> $nv" -ForegroundColor Cyan
}

# ── Write (only if changed), keeping a UTF-8 BOM for Windows PowerShell 5.1 ──
if ($new -ne $text) {
    [System.IO.File]::WriteAllText($manifestPath, $new, (New-Object System.Text.UTF8Encoding($true)))
    Write-Host "Manifest updated: $($names.Count) functions exported." -ForegroundColor Green
} else {
    Write-Host "Manifest already up to date ($($names.Count) functions)." -ForegroundColor Green
}

try {
    $null = Test-ModuleManifest -Path $manifestPath -ErrorAction Stop -WarningAction SilentlyContinue
} catch {
    throw "Manifest failed validation after update: $($_.Exception.Message)"
}
$problem = Test-ExportList $manifestPath
if ($problem) { throw "Manifest export list is still wrong after update: $problem" }
