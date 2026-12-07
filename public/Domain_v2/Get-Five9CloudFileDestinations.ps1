function Get-Five9CloudFileDestinations {
    param([string]$Name)


    $root = "uploader/v1/domains/$($global:Five9.DomainId)"


    # withInUse=true is what makes the API populate the inUse flag (matches the admin console call)
    $items = @(Invoke-Five9CloudPagedApi -Uri (Set-Five9CloudQueryUri "$root/destinations" @{ sort = 'name'; pageLimit = 100; withInUse = 'true' }) -ResultProperty 'items')
    if (-not $items) { return }


    # "Default For" isn't on the destination object - the console derives it by matching each
    # destination ID against the three domain-level upload-settings endpoints.
    $defaultSources = [ordered]@{
        'Recordings'        = 'recordings-upload-settings'
        'Scheduled Reports' = 'scheduled-reports-upload-settings'
        'Transcripts'       = 'transcripts-upload-settings'
    }
    $defaults = @{}
    foreach ($label in $defaultSources.Keys) {
        $settings = Invoke-Five9CloudApi (Set-Five9CloudQueryUri "$root/$($defaultSources[$label])")
        if ($settings -and $settings.destination.destinationId) { $defaults[$label] = $settings.destination.destinationId }
    }


    # Console display names for non-FTP types; FTP/SFTP show as-is
    $protocolNames = @{ AmazonS3 = 'Amazon S3'; GoogleDrive = 'Google Drive'; GCS = 'Google Cloud Storage' }


    $items | Where-Object { -not $Name -or $_.name -like $Name } | ForEach-Object {
        $d = $_
        $protocol = if ($protocolNames.ContainsKey($d.type)) { $protocolNames[$d.type] } else { $d.type }
        $defaultFor = @($defaults.Keys | Where-Object { $defaults[$_] -eq $d.destinationId }) -join ', '


        [PSCustomObject]@{
            'File Destination' = $d.name
            'Protocol'         = $protocol
            'Default For'      = $defaultFor
            'Hostname'         = $d.hostname
            'Username'         = $d.username
            'In Use'           = [bool]$d.inUse
            'DestinationId'    = $d.destinationId
        }
    }
}