function Connect-Five9Cloud {
    [CmdletBinding(DefaultParameterSetName = 'CloudAuth')]
    param(
        [ValidateSet('us','uk','eu','ca')][string]$Region = 'us',
        [ValidateSet('prod','alpha')][string]$Environment = 'prod',

        [Parameter(ParameterSetName = 'CloudAuth')][string]$Username,
        [Parameter(ParameterSetName = 'CloudAuth')][string]$Password,

        [Parameter(ParameterSetName = 'OAuth', Mandatory)][string]$ClientId,
        [Parameter(ParameterSetName = 'OAuth', Mandatory)][string]$ClientSecret,
        [string]$DomainId,

        [switch]$SkipUpdateCheck
    )

    # ── Auto-update check ──────────────────────────────────────────────────────
    $needsReimport = $false
    $modulePath    = $null
    $remoteVer     = $null

    if (-not $SkipUpdateCheck) {
        $tempDir = $null
        try {
            $mod = $MyInvocation.MyCommand.Module
            if (-not $mod) { $mod = Get-Module PSFive9CloudAPI -ErrorAction SilentlyContinue | Select-Object -First 1 }

            if (-not $mod) {
                Write-Verbose "Update check skipped: module not found."
            }
            elseif (Test-Path (Join-Path $mod.ModuleBase '.git')) {
                Write-Verbose "Update check skipped: module is a git clone."
            }
            else {
                $modulePath = $mod.ModuleBase
                $localVer   = $mod.Version

                # GitHub requires TLS 1.2 (Windows PowerShell 5.1 may default to older)
                [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

                Write-Verbose "Checking for PSFive9CloudAPI updates..."
                $psdUrl  = 'https://raw.githubusercontent.com/Five9DeveloperProgram/PSFive9CloudAPI/main/PSFive9CloudAPI.psd1'
                $rawPsd1 = (Invoke-WebRequest -Uri $psdUrl -TimeoutSec 5 -UseBasicParsing -ErrorAction Stop).Content
                $m       = [regex]::Match($rawPsd1, "ModuleVersion\s*=\s*'([^']+)'")

                if ($m.Success -and ([version]$m.Groups[1].Value -gt $localVer)) {
                    $remoteVer = $m.Groups[1].Value
                    Write-Verbose "Update available: v$localVer -> v$remoteVer. Downloading..."

                    $zipUrl  = 'https://github.com/Five9DeveloperProgram/PSFive9CloudAPI/archive/refs/heads/main.zip'
                    $tempDir = Join-Path ([System.IO.Path]::GetTempPath()) "PSFive9CloudAPI_update_$([guid]::NewGuid().ToString('N'))"
                    $tempZip = Join-Path $tempDir 'update.zip'
                    New-Item -ItemType Directory -Path $tempDir -Force | Out-Null

                    Invoke-WebRequest -Uri $zipUrl -OutFile $tempZip -UseBasicParsing -TimeoutSec 60 -ErrorAction Stop
                    Expand-Archive -Path $tempZip -DestinationPath $tempDir -Force
                    $src = Join-Path $tempDir 'PSFive9CloudAPI-main'
                    if (-not (Test-Path $src)) { throw "Unexpected archive layout." }

                    # Root files (manifest is copied last so a failed copy never advertises a new version)
                    foreach ($f in 'PSFive9CloudAPI.psm1', 'Update-Manifest.ps1') {
                        $p = Join-Path $src $f
                        if (Test-Path $p) { Copy-Item $p -Destination (Join-Path $modulePath $f) -Force }
                    }

                    # public / private: copy with folder structure, then remove files deleted upstream
                    foreach ($sub in 'public', 'private') {
                        $srcSub = Get-ChildItem $src -Directory | Where-Object { $_.Name -ieq $sub } | Select-Object -First 1
                        if (-not $srcSub) { continue }

                        $dstSub = Get-ChildItem $modulePath -Directory -ErrorAction SilentlyContinue |
                                  Where-Object { $_.Name -ieq $sub } | Select-Object -First 1
                        $dstPath = if ($dstSub) { $dstSub.FullName } else { Join-Path $modulePath $sub }
                        New-Item -ItemType Directory -Path $dstPath -Force | Out-Null

                        $keep = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
                        Get-ChildItem $srcSub.FullName -Filter '*.ps1' -Recurse -File | ForEach-Object {
                            $rel  = $_.FullName.Substring($srcSub.FullName.Length).TrimStart('\', '/')
                            $dest = Join-Path $dstPath $rel
                            New-Item -ItemType Directory -Path (Split-Path $dest) -Force | Out-Null
                            Copy-Item $_.FullName -Destination $dest -Force
                            [void]$keep.Add($rel)
                        }

                        Get-ChildItem $dstPath -Filter '*.ps1' -Recurse -File | ForEach-Object {
                            $rel = $_.FullName.Substring($dstPath.Length).TrimStart('\', '/')
                            if (-not $keep.Contains($rel)) {
                                Write-Verbose "Removing stale file: $rel"
                                Remove-Item $_.FullName -Force
                            }
                        }
                    }

                    Copy-Item (Join-Path $src 'PSFive9CloudAPI.psd1') -Destination (Join-Path $modulePath 'PSFive9CloudAPI.psd1') -Force

                    $needsReimport = $true
                    Write-Verbose "Files updated. Will reimport after connecting."
                } else {
                    Write-Verbose "PSFive9CloudAPI is current (v$localVer)."
                }
            }
        } catch {
            Write-Verbose "Update check skipped: $_"
        } finally {
            if ($tempDir -and (Test-Path $tempDir)) { Remove-Item $tempDir -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }
    # ──────────────────────────────────────────────────────────────────────────

    # ── Initialise global state ────────────────────────────────────────────────
    $global:Five9 = @{ AccessToken = $null; ExpiresAt = $null; DomainId = $null; ApiBaseUrl = $null; AuthType = $null; AuthParams = @{} }

    $base = "https://api.$Environment.$Region.five9.net"
    $global:Five9.ApiBaseUrl = $base
    $global:Five9.AuthType   = $PSCmdlet.ParameterSetName
    # ──────────────────────────────────────────────────────────────────────────

    # ── Authenticate ───────────────────────────────────────────────────────────
    if ($PSCmdlet.ParameterSetName -eq 'OAuth') {
        $global:Five9.AuthParams = @{ ClientId = $ClientId; ClientSecret = $ClientSecret; Base = $base }
        $ok = Invoke-Five9CloudOAuth $base $ClientId $ClientSecret
    } else {
        if (-not $Username) { $Username = Read-Host 'Username' }
        if (-not $Password) { $Password = Read-Host 'Password' }
        $global:Five9.AuthParams = @{ Username = $Username; Password = $Password; Base = $base }
        $ok = Invoke-Five9CloudAuth $base $Username $Password
    }
    if ($ok -eq $false) { $global:Five9 = @{}; return }
    # ──────────────────────────────────────────────────────────────────────────

    # ── Reimport if updated ────────────────────────────────────────────────────
    if ($needsReimport) {
        Write-Verbose "Reimporting updated module..."
        Import-Module (Join-Path $modulePath 'PSFive9CloudAPI.psd1') -Force -Global
        Write-Verbose "PSFive9CloudAPI updated to v$remoteVer and active."
    }
    # ──────────────────────────────────────────────────────────────────────────
}
