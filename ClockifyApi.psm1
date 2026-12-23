# Interní pomocná funkce pro získání platného API klíče
function Resolve-ClockifyApiKey {
    param (
        [string]$ProvidedKey
    )

    if (-not [string]::IsNullOrWhiteSpace($ProvidedKey)) {
        return $ProvidedKey
    }

    if (-not [string]::IsNullOrWhiteSpace($Global:ClockifyApiKey)) {
        return $Global:ClockifyApiKey
    }

    throw "API klíč není nastaven. Zavolejte nejprve 'Initialize-Clockify -ApiKey `"VAS_KLIC`"' nebo předejte parametr -ApiKey."
}

# Interní pomocná funkce pro sestavení kompletní URL z $Global:ClockifyBaseUri a subpath
function Build-ClockifyUri {
    param (
        [Parameter(Mandatory = $true)]
        [string]$SubPath
    )

    $base = if (-not [string]::IsNullOrWhiteSpace($Global:ClockifyBaseUri)) {
        $Global:ClockifyBaseUri.TrimEnd('/')
    }
    else {
        "https://api.clockify.me/api/v1"
    }

    $cleanSubPath = $SubPath.TrimStart('/')
    return "$base/$cleanSubPath"
}

# Interní pomocná funkce pro stránkované volání Clockify API
function Invoke-ClockifyPagedGet {
    param (
        [Parameter(Mandatory = $true)][string]$ApiKey,
        [Parameter(Mandatory = $true)][string]$SubPath,
        [Parameter(Mandatory = $false)][int]$PageSize = 5000
    )

    $headers = @{
        "X-Api-Key" = $ApiKey
        "Accept"    = "application/json"
    }

    $baseFullUri = Build-ClockifyUri -SubPath $SubPath
    $page = 1
    $allItems = [System.Collections.Generic.List[object]]::new()
    $separator = if ($baseFullUri -match '\?') { '&' } else { '?' }

    while ($true) {
        $pagedUri = "$baseFullUri$($separator)page=$page&page-size=$PageSize"
        $response = Invoke-RestMethod -Uri $pagedUri -Method Get -Headers $headers

        if ($null -eq $response -or $response.Count -eq 0) { break }

        foreach ($item in $response) {
            $allItems.Add($item)
        }

        if ($response.Count -lt $PageSize) { break }
        $page++
    }

    return $allItems
}


<#
.SYNOPSIS
Inicializuje modul uložením API klíče do $Global:ClockifyApiKey a základní URL do $Global:ClockifyBaseUri.
#>
function Initialize-Clockify {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [string]$ApiKey,

        [Parameter(Mandatory = $false)]
        [string]$BaseUri = "https://api.clockify.me/api/v1"
    )

    $ErrorActionPreference = "Stop"

    if ([string]::IsNullOrWhiteSpace($ApiKey)) {
        throw "API klíč nesmí být prázdný."
    }

    if ([string]::IsNullOrWhiteSpace($BaseUri)) {
        throw "BaseUri nesmí být prázdná."
    }

    $Global:ClockifyApiKey  = $ApiKey.Trim()
    $Global:ClockifyBaseUri = $BaseUri.Trim().TrimEnd('/')

    Write-Verbose "Clockify API inicializováno ($Global:ClockifyBaseUri)."
}

<#
.SYNOPSIS
Vrátí seznam všech pracovních prostorů (workspaces).
#>
function Get-ClockifyWorkspaces {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $false)]
        [string]$ApiKey
    )

    $ErrorActionPreference = "Stop"
    $resolvedKey = Resolve-ClockifyApiKey -ProvidedKey $ApiKey

    $headers = @{
        "X-Api-Key" = $resolvedKey
        "Accept"    = "application/json"
    }

    $subPath = "/workspaces"
    $uri = Build-ClockifyUri -SubPath $subPath
    return Invoke-RestMethod -Uri $uri -Method Get -Headers $headers
}

<#
.SYNOPSIS
Vrátí seznam všech uživatelů v daném pracovním prostoru (včetně stránkování).
#>
function Get-ClockifyUsers {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [string]$WorkspaceId,

        [Parameter(Mandatory = $false)]
        [string]$ApiKey
    )

    $ErrorActionPreference = "Stop"
    $resolvedKey = Resolve-ClockifyApiKey -ProvidedKey $ApiKey

    $subPath = "/workspaces/$WorkspaceId/users"
    return Invoke-ClockifyPagedGet -ApiKey $resolvedKey -SubPath $subPath -PageSize 5000
}

<#
.SYNOPSIS
Vrátí seznam všech projektů v daném pracovním prostoru (včetně stránkování).
#>
function Get-ClockifyProjects {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [string]$WorkspaceId,

        [Parameter(Mandatory = $false)]
        [switch]$IncludeArchived,

        [Parameter(Mandatory = $false)]
        [string]$ApiKey
    )

    $ErrorActionPreference = "Stop"
    $resolvedKey = Resolve-ClockifyApiKey -ProvidedKey $ApiKey

    $subPath = "/workspaces/$WorkspaceId/projects"
    if (-not $IncludeArchived) {
        $subPath += "?archived=false"
    }

    return Invoke-ClockifyPagedGet -ApiKey $resolvedKey -SubPath $subPath -PageSize 5000
}

<#
.SYNOPSIS
Vyexportuje časové záznamy uživatele za dané období (jako JSON nebo CSV).
#>
function Export-ClockifyEntries {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [string]$WorkspaceId,

        [Parameter(Mandatory = $true)]
        [string]$UserId,

        [Parameter(Mandatory = $true)]
        [datetime]$From,

        [Parameter(Mandatory = $true)]
        [datetime]$To,

        [Parameter(Mandatory = $false)]
        [string]$Project,

        [Parameter(Mandatory = $false)]
        [switch]$ExportCsv,

        [Parameter(Mandatory = $false)]
        [string]$ApiKey
    )

    $ErrorActionPreference = "Stop"
    $resolvedKey = Resolve-ClockifyApiKey -ProvidedKey $ApiKey

    $startIso = $From.ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
    $endIso   = $To.ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")

    $queryParams = @(
        "start=$([uri]::EscapeDataString($startIso))"
        "end=$([uri]::EscapeDataString($endIso))"
        "hydrated=true"
    )

    if (-not [string]::IsNullOrWhiteSpace($Project)) {
        $queryParams += "project=$([uri]::EscapeDataString($Project))"
    }

    $subPath = "/workspaces/$WorkspaceId/user/$UserId/time-entries?$($queryParams -join '&')"
    $allEntries = Invoke-ClockifyPagedGet -ApiKey $resolvedKey -SubPath $subPath -PageSize 5000

    if ($ExportCsv) {
        $flattenedData = foreach ($entry in $allEntries) {
            $startTime = [datetime]$entry.timeInterval.start
            $endTime   = if ($entry.timeInterval.end) { [datetime]$entry.timeInterval.end } else { $null }
            $duration  = if ($endTime) { [math]::Round(($endTime - $startTime).TotalHours, 4) } else { 0 }

            $startLocal = $startTime.ToLocalTime()
            $endLocal   = if ($endTime) { $endTime.ToLocalTime() } else { $null }

            [PSCustomObject]@{
                Id          = $entry.id
                Description = $entry.description
                Project     = $entry.project.name
                ProjectId   = $entry.projectId
                Client      = $entry.project.clientName
                Task        = $entry.task.name
                Tags        = ($entry.tags.name -join ", ")
                Billable    = $entry.billable
                StartDate   = $startLocal.ToString("yyyy-MM-dd")
                StartTime   = $startLocal.ToString("HH:mm:ss")
                EndDate     = if ($endLocal) { $endLocal.ToString("yyyy-MM-dd") } else { "" }
                EndTime     = if ($endLocal) { $endLocal.ToString("HH:mm:ss") } else { "" }
                DurationIso = $entry.timeInterval.duration
                Hours       = $duration
            }
        }

        return ($flattenedData | ConvertTo-Csv -NoTypeInformation -Delimiter ";")
    }
    else {
        return ($allEntries | ConvertTo-Json -Depth 10)
    }
}

Export-ModuleMember -Function @(
    'Initialize-Clockify',
    'Get-ClockifyWorkspaces',
    'Get-ClockifyUsers',
    'Get-ClockifyProjects',
    'Export-ClockifyEntries'
)