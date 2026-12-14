function ConvertTo-DifyAppLog {
    # Convert an entry from the console log endpoints to the common object of Get-DifyAppLog
    [CmdletBinding()]
    param(
        [PSCustomObject] $App,
        [String] $Kind,
        [PSCustomObject] $Item,
        [PSCustomObject[]] $Members = @()
    )

    $Log = [ordered]@{
        AppId          = $App.Id
        AppName        = $App.Name
        AppMode        = $App.Mode
        Type           = $null
        ConversationId = $null
        WorkflowRunId  = $null
        Source         = $null
        IsPreview      = $null
        User           = $null
        Summary        = $null
        Status         = $null
        MessageCount   = $null
        TotalTokens    = $null
        ElapsedTime    = $null
        CreatedAt      = Convert-UnixTimeToLocalDateTime($Item.created_at)
        UpdatedAt      = $null
        Raw            = $Item
    }

    switch ($Kind) {
        { $_ -in @("chat-conversations", "completion-conversations") } {
            $Log.Type = "Conversation"
            $Log.ConversationId = $Item.id
            $Log.Source = $Item.from_source
            # chat apps list preview conversations together with others and do not tell them apart,
            # while advanced-chat apps list only conversations outside the preview
            if ($App.Mode -eq "advanced-chat") {
                $Log.IsPreview = $false
            }
            if ($Item.from_account_id) {
                $Log.User = ($Members | Where-Object { $_.Id -eq $Item.from_account_id } | Select-Object -First 1).Email
                if (-not $Log.User) {
                    $Log.User = $Item.from_account_name
                }
            }
            else {
                $Log.User = $Item.from_end_user_session_id
            }
            $Log.Status = $Item.status
            $Log.UpdatedAt = Convert-UnixTimeToLocalDateTime($Item.updated_at)
            if ($Kind -eq "chat-conversations") {
                $Log.Summary = $Item.summary
                $Log.MessageCount = $Item.message_count
            }
            else {
                # each conversation of completion apps has only one message
                $Log.Summary = $Item.message.query
                $Log.MessageCount = 1
            }
        }
        "workflow-app-logs" {
            $Run = $Item.workflow_run
            $Log.Type = "WorkflowRun"
            $Log.WorkflowRunId = $Run.id
            $Log.Source = $Item.created_from
            $Log.IsPreview = $false
            if ($Item.created_by_account) {
                $Log.User = $Item.created_by_account.email
            }
            else {
                $Log.User = $Item.created_by_end_user.session_id
            }
            $Log.Status = $Run.status
            $Log.TotalTokens = $Run.total_tokens
            $Log.ElapsedTime = $Run.elapsed_time
            $Log.UpdatedAt = $Log.CreatedAt
        }
        { $_ -in @("workflow-runs", "advanced-chat/workflow-runs") } {
            # preview runs in the studio
            $Log.Type = "WorkflowRun"
            $Log.ConversationId = $Item.conversation_id
            $Log.WorkflowRunId = $Item.id
            $Log.Source = "debugging"
            $Log.IsPreview = $true
            $Log.User = $Item.created_by_account.email
            $Log.Status = $Item.status
            $Log.TotalTokens = $Item.total_tokens
            $Log.ElapsedTime = $Item.elapsed_time
            $Log.UpdatedAt = $Log.CreatedAt
        }
    }
    return [PSCustomObject] $Log
}
