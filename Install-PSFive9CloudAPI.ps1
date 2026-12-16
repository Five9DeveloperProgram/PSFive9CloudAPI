# PSFive9CloudAPI Installation Script
# Installs the module for the current user, for the PowerShell edition running this script
# (Windows PowerShell 5.1 and PowerShell 7 use different module folders; run it in each you use).
$ErrorActionPreference = 'Stop'
Write-Host "Installing PSFive9CloudAPI module..." -ForegroundColor Green

$ModuleName  = 'PSFive9CloudAPI'
$DownloadUrl = 'https://github.com/Five9DeveloperProgram/PSFive9CloudAPI/archive/refs/heads/main.zip'
$TempRoot    = Join-Path ([System.IO.Path]::GetTempPath()) "${ModuleName}_install_$([guid]::NewGuid().ToString('N'))"

try {
    # GitHub requires TLS 1.2 (Windows PowerShell 5.1 may default to older)
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

    # Per-user module folder for this PowerShell edition (handles OneDrive-redirected Documents)
    $onWindows = ($PSVersionTable.PSEdition -ne 'Core') -or $IsWindows
    if (-not $onWindows) {
        # macOS / Linux: PowerShell 7's per-user module folder
        $ModulesPath = Join-Path (Join-Path (Join-Path (Join-Path $HOME '.local') 'share') 'powershell') 'Modules'
    } else {
        $docs = [Environment]::GetFolderPath('MyDocuments')
        if ($PSVersionTable.PSEdition -eq 'Core') {
            $ModulesPath = Join-Path (Join-Path $docs 'PowerShell') 'Modules'
        } else {
            $ModulesPath = Join-Path (Join-Path $docs 'WindowsPowerShell') 'Modules'
        }
    }
    $ModulePath = Join-Path $ModulesPath $ModuleName
    Write-Host "Using module path: $ModulesPath" -ForegroundColor Cyan

    # Never delete a developer's git clone
    if (Test-Path (Join-Path $ModulePath '.git')) {
        Write-Warning "$ModulePath is a git clone. Skipping install so your working copy is not deleted. Use 'git pull' instead."
        return
    }

    New-Item -ItemType Directory -Path $ModulesPath -Force | Out-Null
    New-Item -ItemType Directory -Path $TempRoot -Force | Out-Null

    # Download and extract to a private temp folder
    $TempZip = Join-Path $TempRoot "$ModuleName.zip"
    Write-Host "Downloading module from GitHub..." -ForegroundColor Yellow
    Invoke-WebRequest -Uri $DownloadUrl -OutFile $TempZip -UseBasicParsing

    Write-Host "Extracting module..." -ForegroundColor Yellow
    Expand-Archive -Path $TempZip -DestinationPath $TempRoot -Force
    $Extracted = Join-Path $TempRoot "$ModuleName-main"
    if (-not (Test-Path $Extracted)) { throw "Unexpected archive layout: $Extracted not found." }

    # Remove existing install (after unloading it)
    if (Test-Path $ModulePath) {
        Write-Host "Removing existing module..." -ForegroundColor Yellow
        if (Get-Module $ModuleName -ErrorAction SilentlyContinue) {
            Remove-Module $ModuleName -Force
            Write-Host "Unloaded existing module from memory" -ForegroundColor Yellow
        }
        Remove-Item $ModulePath -Recurse -Force
    }

    # Install
    Write-Host "Installing module..." -ForegroundColor Yellow
    Move-Item -Path $Extracted -Destination $ModulePath -Force
    # Unblock-File is Windows/macOS only; it throws on Linux even with -ErrorAction SilentlyContinue
    try { Get-ChildItem $ModulePath -Recurse -File | Unblock-File -ErrorAction SilentlyContinue } catch { }

    # Safety net: make sure FunctionsToExport lists the public functions so commands auto-load
    $updater = Join-Path $ModulePath 'Update-Manifest.ps1'
    if (Test-Path $updater) {
        try { & $updater } catch { Write-Warning "Could not refresh the manifest export list: $($_.Exception.Message)" }
    }

    # Verify
    Import-Module (Join-Path $ModulePath "$ModuleName.psd1") -Force -Global
    $count = @(Get-Command -Module $ModuleName).Count
    if ($count -eq 0) { Write-Warning "Module imported but no commands were exported. Check the manifest." }

    Write-Host "$ModuleName module installed successfully! ($count commands)" -ForegroundColor Green
    Write-Host "Module location: $ModulePath" -ForegroundColor Cyan
    Write-Host "Commands load automatically in new PowerShell windows. Start with: Connect-Five9Cloud" -ForegroundColor Cyan
}
catch {
    # Write-Error rather than exit: under 'irm ... | iex', exit would close the user's PowerShell window
    Write-Error "Installation failed: $($_.Exception.Message)"
}
finally {
    if (Test-Path $TempRoot) { Remove-Item $TempRoot -Recurse -Force -ErrorAction SilentlyContinue }
}
