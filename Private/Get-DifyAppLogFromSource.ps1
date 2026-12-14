function Get-DifyAppLogFromSource {
    # Read logs of an app from one of the console log endpoints and convert them to the objects of Get-DifyAppLog.
    # Every endpoint returns the newest entries first, so paging stops once enough entries are collected
    # or an entry older than Since appears.
    [CmdletBinding()]
    param(
        [PSCustomObject] $App,
        [String] $Kind,
        [Int] $Limit,
        [Nullable[DateTime]] $Since = $null,
        [Nullable[DateTime]] $Until = $null,
        [String] $Keyword = "",
        [PSCustomObject[]] $Members = @()
    )

    $Endpoint = Join-Url -Segments @($env:PSDIFY_URL, "/console/api/apps", $App.Id, $Kind)
    $Query = @{
        "limit" = [Math]::Min([Math]::Max($Limit, 20), 100)
    }
    $UsesPage = $Kind -in @("chat-conversations", "completion-conversations", "workflow-app-logs")
    if ($UsesPage) {
        $Query.page = 1
    }
    else {
        # workflow-runs pages by last_id, and lists only preview runs with triggered_from=debugging
        $Query.triggered_from = "debugging"
    }
    if ($Kind -eq "chat-conversations") {
        $Query.sort_by = "-updated_at"
    }
    if ($Keyword -and $UsesPage) {
        $Query.keyword = [Uri]::EscapeDataString($Keyword)
    }

    $Logs = @()
    $HasMore = $true
    while ($HasMore -and $Logs.Count -lt $Limit) {
        try {
            $Response = Invoke-DifyRestMethod -Uri $Endpoint -Method "GET" -Query $Query -SessionOrToken $script:PSDIFY_CONSOLE_AUTH
        }
        catch {
            throw "Failed to obtain app logs: $_"
        }

        $ReachedSince = $false
        foreach ($Item in $Response.data) {
            $Log = ConvertTo-DifyAppLog -App $App -Kind $Kind -Item $Item -Members $Members
            if ($Since -and $Log.UpdatedAt -lt $Since) {
                $ReachedSince = $true
                break
            }
            if ($Until -and $Log.UpdatedAt -gt $Until) {
                continue
            }
            $Logs += $Log
            if ($Logs.Count -ge $Limit) {
                break
            }
        }

        $HasMore = $Response.has_more -and (-not $ReachedSince) -and (@($Response.data).Count -gt 0)
        if ($UsesPage) {
            $Query.page++
        }
        else {
            $Query.last_id = @($Response.data)[-1].id
        }
    }
    return $Logs
}
