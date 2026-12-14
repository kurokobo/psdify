function Get-DifyAppWorkflowRun {
    [CmdletBinding()]
    param(
        [PSCustomObject] $App = $null,
        [Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true)]
        [AllowEmptyString()]
        [String] $WorkflowRunId,
        [Parameter(ValueFromPipelineByPropertyName = $true)]
        [String] $AppId = "",
        [Switch] $IncludeNodes
    )

    process {
        # do not overwrite the parameters, since they keep the values for the next input from the pipeline
        $TargetAppId = $AppId
        if ($App) {
            $TargetAppId = $App.Id
        }
        if (-not $TargetAppId) {
            throw "App or AppId is required"
        }
        if (-not $WorkflowRunId) {
            # logs and messages of chat and completion apps have no workflow run
            Write-Verbose "Skipping the input since it has no workflow run"
            return
        }

        $Endpoint = Join-Url -Segments @($env:PSDIFY_URL, "/console/api/apps", $TargetAppId, "/workflow-runs", $WorkflowRunId)
        try {
            $Response = Invoke-DifyRestMethod -Uri $Endpoint -Method "GET" -SessionOrToken $script:PSDIFY_CONSOLE_AUTH
        }
        catch {
            throw "Failed to obtain workflow run: $_"
        }

        $CreatedBy = $Response.created_by_account.email
        if (-not $CreatedBy) {
            $CreatedBy = $Response.created_by_end_user.session_id
        }
        $Run = [PSCustomObject]@{
            AppId       = $TargetAppId
            Id          = $Response.id
            Status      = $Response.status
            Inputs      = $Response.inputs
            Outputs     = $Response.outputs
            Error       = $Response.error
            ElapsedTime = $Response.elapsed_time
            TotalTokens = $Response.total_tokens
            TotalSteps  = $Response.total_steps
            CreatedBy   = $CreatedBy
            CreatedAt   = Convert-UnixTimeToLocalDateTime($Response.created_at)
            FinishedAt  = Convert-UnixTimeToLocalDateTime($Response.finished_at)
            Raw         = $Response
        }

        if ($IncludeNodes) {
            $NodeEndpoint = Join-Url -Segments @($Endpoint, "/node-executions")
            try {
                $NodeResponse = Invoke-DifyRestMethod -Uri $NodeEndpoint -Method "GET" -SessionOrToken $script:PSDIFY_CONSOLE_AUTH
            }
            catch {
                throw "Failed to obtain node executions: $_"
            }
            $Nodes = @()
            foreach ($Node in ($NodeResponse.data | Sort-Object -Property index)) {
                $Nodes += [PSCustomObject]@{
                    Id          = $Node.id
                    Index       = $Node.index
                    NodeId      = $Node.node_id
                    NodeType    = $Node.node_type
                    Title       = $Node.title
                    Status      = $Node.status
                    Inputs      = $Node.inputs
                    ProcessData = $Node.process_data
                    Outputs     = $Node.outputs
                    Error       = $Node.error
                    ElapsedTime = $Node.elapsed_time
                    CreatedAt   = Convert-UnixTimeToLocalDateTime($Node.created_at)
                    FinishedAt  = Convert-UnixTimeToLocalDateTime($Node.finished_at)
                }
            }
            Add-Member -InputObject $Run -NotePropertyName "Nodes" -NotePropertyValue $Nodes
        }

        return $Run
    }
}
