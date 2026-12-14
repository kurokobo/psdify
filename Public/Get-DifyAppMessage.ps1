function Get-DifyAppMessage {
    [CmdletBinding()]
    param(
        [PSCustomObject] $App = $null,
        [Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true)]
        [AllowEmptyString()]
        [String] $ConversationId,
        [Parameter(ValueFromPipelineByPropertyName = $true)]
        [String] $AppId = "",
        [Parameter(ValueFromPipelineByPropertyName = $true)]
        [String] $AppMode = ""
    )

    process {
        # do not overwrite the parameters, since they keep the values for the next input from the pipeline
        $TargetAppId = $AppId
        $TargetAppMode = $AppMode
        if ($App) {
            $TargetAppId = $App.Id
            $TargetAppMode = $App.Mode
        }
        if (-not $TargetAppId) {
            throw "App or AppId is required"
        }
        if (-not $ConversationId) {
            # logs of workflow apps have no conversation
            Write-Verbose "Skipping the input since it has no conversation"
            return
        }
        if (-not $TargetAppMode) {
            $TargetAppMode = (Get-DifyApp -Id $TargetAppId).Mode
        }

        $Messages = @()
        if ($TargetAppMode -eq "completion") {
            # completion apps have one message per conversation, which is only available in the conversation detail
            $Endpoint = Join-Url -Segments @($env:PSDIFY_URL, "/console/api/apps", $TargetAppId, "/completion-conversations", $ConversationId)
            try {
                $Response = Invoke-DifyRestMethod -Uri $Endpoint -Method "GET" -SessionOrToken $script:PSDIFY_CONSOLE_AUTH
            }
            catch {
                throw "Failed to obtain messages: $_"
            }
            if ($Response.message) {
                $Messages += $Response.message
            }
        }
        else {
            $Endpoint = Join-Url -Segments @($env:PSDIFY_URL, "/console/api/apps", $TargetAppId, "/chat-messages")
            $Query = @{
                "conversation_id" = $ConversationId
                "limit"           = 100
            }
            $HasMore = $true
            while ($HasMore) {
                try {
                    $Response = Invoke-DifyRestMethod -Uri $Endpoint -Method "GET" -Query $Query -SessionOrToken $script:PSDIFY_CONSOLE_AUTH
                }
                catch {
                    throw "Failed to obtain messages: $_"
                }
                # each page lists messages from the oldest to the newest, and first_id goes back to older pages
                $Messages = @($Response.data) + $Messages
                $HasMore = $Response.has_more -and @($Response.data).Count -gt 0
                if ($HasMore) {
                    $Query.first_id = @($Response.data)[0].id
                }
            }
        }

        foreach ($Message in $Messages) {
            # older versions of Dify do not keep the usage in the metadata of messages
            $Usage = $Message.metadata.usage
            if ($Usage) {
                $TotalTokens = $Usage.total_tokens
            }
            else {
                $TotalTokens = $Message.message_tokens + $Message.answer_tokens
            }
            [PSCustomObject]@{
                AppId          = $TargetAppId
                ConversationId = $ConversationId
                Id             = $Message.id
                Query          = $Message.query
                Answer         = $Message.answer
                Inputs         = $Message.inputs
                Status         = $Message.status
                Error          = $Message.error
                FromSource     = $Message.from_source
                MessageTokens  = $Message.message_tokens
                AnswerTokens   = $Message.answer_tokens
                TotalTokens    = $TotalTokens
                TotalPrice     = $Usage.total_price
                Currency       = $Usage.currency
                Latency        = $Message.provider_response_latency
                WorkflowRunId  = $Message.workflow_run_id
                AgentThoughts  = $Message.agent_thoughts
                Feedbacks      = $Message.feedbacks
                CreatedAt      = Convert-UnixTimeToLocalDateTime($Message.created_at)
                Raw            = $Message
            }
        }
    }
}
