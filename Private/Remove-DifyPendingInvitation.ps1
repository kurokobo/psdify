function Remove-DifyPendingInvitation {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [String] $Email
    )

    # The pending invitation endpoints require the current workspace id in the path
    $SummaryEndpoint = Join-Url -Segments @($env:PSDIFY_URL, "/console/api/workspaces/current/summary")
    try {
        $WorkspaceId = (Invoke-DifyRestMethod -Uri $SummaryEndpoint -Method "GET" -SessionOrToken $script:PSDIFY_CONSOLE_AUTH).id
    }
    catch {
        throw "Failed to obtain current workspace: $_"
    }

    $Endpoint = Join-Url -Segments @($env:PSDIFY_URL, "/console/api/workspaces", $WorkspaceId, "/members/pending-invitations/revoke")
    $Method = "POST"
    $Body = @{
        "email" = $Email
    } | ConvertTo-Json
    try {
        $null = Invoke-DifyRestMethod -Uri $Endpoint -Method $Method -Body $Body -SessionOrToken $script:PSDIFY_CONSOLE_AUTH
    }
    catch {
        throw "Failed to revoke pending invitation: $_"
    }
}
