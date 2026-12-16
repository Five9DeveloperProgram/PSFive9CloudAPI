# Auto-import public and private function scripts
# Folder names are matched case-insensitively so the module also loads on Linux (case-sensitive file systems)
$moduleDirs = @(Get-ChildItem -Path $PSScriptRoot -Directory -ErrorAction SilentlyContinue)
$publicDir  = $moduleDirs | Where-Object { $_.Name -ieq 'public' }  | Select-Object -First 1
$privateDir = $moduleDirs | Where-Object { $_.Name -ieq 'private' } | Select-Object -First 1

$public = @($(if ($publicDir) { Get-ChildItem -Path $publicDir.FullName -Filter '*.ps1' -Recurse -ErrorAction SilentlyContinue }) |
            Where-Object { $_.Name -notmatch '\.Tests\.ps1$' } |
            Sort-Object FullName)

$private = @($(if ($privateDir) { Get-ChildItem -Path $privateDir.FullName -Filter '*.ps1' -Recurse -ErrorAction SilentlyContinue }) |
             Where-Object { $_.Name -notmatch '\.Tests\.ps1$' } |
             Sort-Object FullName)

# Dot source all scripts
foreach ($file in @($public + $private)) {
    try {
        . $file.FullName
        Write-Verbose "Imported $($file.FullName)"
    } catch {
        Write-Error -Message "Failed to import '$($file.Name)': $($_.Exception.Message)"
    }
}

# Export public functions (based on filenames)
Export-ModuleMember -Function $public.BaseName