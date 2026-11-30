# Auto-import public and private function scripts
$public = @(Get-ChildItem -Path (Join-Path $PSScriptRoot 'Public') -Filter '*.ps1' -Recurse -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -notmatch '\.Tests\.ps1$' } |
            Sort-Object FullName)

$private = @(Get-ChildItem -Path (Join-Path $PSScriptRoot 'Private') -Filter '*.ps1' -Recurse -ErrorAction SilentlyContinue |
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