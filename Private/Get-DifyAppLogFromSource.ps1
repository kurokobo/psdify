function Get-DifyAppLogFromSource {
    # Read logs of an app from one of the console log endpoints and convert them to the objects of Get-DifyAppLog.
    # Entries are read in the requested order, so reading stops once enough entries are collected
    # or an entry beyond Since or Until appears.
    [CmdletBinding()]
    param(
        [PSCustomObject] $App,
        [String] $Kind,
        [Int] $Limit,
        [String] $SortBy = "UpdatedAt",
        [String] $Order = "Desc",
        [Nullable[DateTime]] $Since = $null,
        [Nullable[DateTime]] $Until = $null,
        [String] $Keyword = "",
        [PSCustomObject[]] $Members = @()
    )

    $Endpoint = Join-Url -Segments @($env:PSDIFY_URL, "/console/api/apps", $App.Id, $Kind)
    $PageSize = [Math]::Min([Math]::Max($Limit, 20), 100)
    $Query = @{
        "limit" = $PageSize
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
        $SortField = "updated_at"
        if ($SortBy -eq "CreatedAt") {
            $SortField = "created_at"
        }
        if ($Order -eq "Desc") {
            $SortField = "-" + $SortField
        }
        $Query.sort_by = $SortField
    }
    if ($Keyword -and $UsesPage) {
        $Query.keyword = [Uri]::EscapeDataString($Keyword)
    }

    $State = @{
        Logs = New-Object System.Collections.Generic.List[PSCustomObject]
        Ids  = New-Object System.Collections.Generic.HashSet[String]
        Done = $false
    }

    function Read-Page {
        try {
            return Invoke-DifyRestMethod -Uri $Endpoint -Method "GET" -Query $Query -SessionOrToken $script:PSDIFY_CONSOLE_AUTH
        }
        catch {
            throw "Failed to obtain app logs: $_"
        }
    }

    function Add-Entry {
        param(
            [PSCustomObject[]] $Items
        )
        foreach ($Item in $Items) {
            # pages may shift while reading when new entries are added, so skip entries that are already read
            if (-not $State.Ids.Add([String] $Item.id)) {
                continue
            }
            $Log = ConvertTo-DifyAppLog -App $App -Kind $Kind -Item $Item -Members $Members
            $Time = $Log.$SortBy
            if ($Order -eq "Desc") {
                if ($Since -and $Time -lt $Since) {
                    $State.Done = $true
                    return
                }
                if ($Until -and $Time -gt $Until) {
                    continue
                }
            }
            else {
                if ($Until -and $Time -gt $Until) {
                    $State.Done = $true
                    return
                }
                if ($Since -and $Time -lt $Since) {
                    continue
                }
            }
            $State.Logs.Add($Log)
            if ($State.Logs.Count -ge $Limit) {
                $State.Done = $true
                return
            }
        }
    }

    if ($Order -eq "Desc" -or $Kind -eq "chat-conversations") {
        # the endpoint returns entries in the requested order
        $HasMore = $true
        while ($HasMore -and -not $State.Done) {
            $Response = Read-Page
            $Data = @($Response.data)
            Add-Entry -Items $Data
            $HasMore = $Response.has_more -and $Data.Count -gt 0
            if ($UsesPage) {
                $Query.page++
            }
            else {
                $Query.last_id = $Data[-1].id
            }
        }
        return $State.Logs.ToArray()
    }

    # the other endpoints return only the newest entries first
    $Response = Read-Page
    if ($UsesPage -and $null -ne $Response.total) {
        # read pages from the last one, so that the oldest entries are reached without reading all pages
        # the first page, which was read to know the total, is reused
        $FirstResponse = $Response
        $LastPage = [Math]::Max([Math]::Ceiling($Response.total / $PageSize), 1)
        for ($Page = $LastPage; $Page -ge 1 -and -not $State.Done; $Page--) {
            if ($Page -eq 1) {
                $Response = $FirstResponse
            }
            else {
                $Query.page = $Page
                $Response = Read-Page
            }
            $Data = @($Response.data)
            [Array]::Reverse($Data)
            Add-Entry -Items $Data
        }
        return $State.Logs.ToArray()
    }

    # read all entries, since there is no way to reach the oldest entries directly
    $Data = @()
    while ($true) {
        $Data += @($Response.data)
        if (-not $Response.has_more -or @($Response.data).Count -eq 0) {
            break
        }
        if ($UsesPage) {
            $Query.page++
        }
        else {
            $Query.last_id = @($Response.data)[-1].id
        }
        $Response = Read-Page
    }
    [Array]::Reverse($Data)
    Add-Entry -Items $Data
    return $State.Logs.ToArray()
}
