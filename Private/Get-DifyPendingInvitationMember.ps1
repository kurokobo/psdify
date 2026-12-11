function Get-DifyPendingInvitationMember {
    [CmdletBinding()]
    param()

    # The pending invitation endpoints require the current workspace id in the path
    $SummaryEndpoint = Join-Url -Segments @($env:PSDIFY_URL, "/console/api/workspaces/current/summary")
    try {
        $WorkspaceId = (Invoke-DifyRestMethod -Uri $SummaryEndpoint -Method "GET" -SessionOrToken $script:PSDIFY_CONSOLE_AUTH).id
    }
    catch {
        throw "Failed to obtain current workspace: $_"
    }

    $Endpoint = Join-Url -Segments @($env:PSDIFY_URL, "/console/api/workspaces", $WorkspaceId, "/members/pending-invitations")
    $Method = "GET"
    try {
        $Response = Invoke-DifyRestMethod -Uri $Endpoint -Method $Method -SessionOrToken $script:PSDIFY_CONSOLE_AUTH
    }
    catch {
        # Listing pending invitations requires the permission to manage members.
        # Members without the permission can still list active members, so do not fail here.
        Write-Verbose "Failed to obtain pending invitations, skipping: $_"
        return @()
    }

    $Accounts = @()
    foreach ($Invitation in $Response.invitations) {
        # Pending invitations do not have an account id; Dify names invited accounts after the local part of the email
        $Accounts += [PSCustomObject]@{
            Id           = $null
            Name         = ($Invitation.email -split "@")[0]
            Email        = $Invitation.email
            LastLoginAt  = $null
            LastActiveAt = $null
            CreatedAt    = $null
            Role         = $Invitation.role
            Status       = "pending"
        }
    }

    return $Accounts
}
