function Send-DifyChatMessage {
    [CmdletBinding()]
    param (
        [Switch] $NewSession = $false,
        [String] $Message = "",
        [Hashtable] $Inputs = @{},
        [ValidateSet("Blocking", "Streaming")]
        [String] $ResponseMode = "Blocking"
    )

    if (-not $Message) {
        throw "Message is required"
    }
    if (-not $env:PSDIFY_APP_URL) {
        throw "Specify URL of the api server as `$env:PSDIFY_APP_URL before using this cmdlet, e.g. https://api.dify.ai"
    }
    if (-not $env:PSDIFY_APP_TOKEN) {
        throw "Specify the token as `$env:PSDIFY_APP_TOKEN before using this cmdlet"
    }

    $ConversationId = if ($NewSession -or -not $env:PSDIFY_CONVERSATION_ID) { "" } else { $env:PSDIFY_CONVERSATION_ID }
    $IsNewSession = -not $ConversationId
    $IsStreaming = $ResponseMode -eq "Streaming"

    # display the message from user
    if ($IsNewSession) {
        Write-Host -ForegroundColor DarkGray ("-" * 72)
    }
    Write-Host -BackgroundColor DarkYellow -NoNewline " User "
    Write-Host ""
    Write-Host -ForegroundColor Yellow $Message
    Write-Host ""

    $Endpoint = Join-Url -Segments @($env:PSDIFY_APP_URL, "/v1/chat-messages")
    $Method = "POST"
    $Body = @{
        "inputs"          = $Inputs
        "query"           = $Message
        "response_mode"   = $ResponseMode.ToLower()
        "conversation_id" = $ConversationId
        "user"            = "PSDify"
        "files"           = @()
    } | ConvertTo-Json

    # The response is read as a stream in both modes:
    #   - streaming: Server-Sent Events, the answer is displayed chunk by chunk as it arrives
    #   - blocking: a single JSON object, the answer is displayed at once
    $Answer = New-Object -TypeName "System.Text.StringBuilder"
    $ResponseConversationId = $null
    $WorkflowStatus = $null
    $WorkflowError = $null
    $IsAnswerHeaderShown = $false
    $StartTime = Get-Date
    try {
        Invoke-DifyEventStream -Uri $Endpoint -Method $Method -Body $Body -Token $env:PSDIFY_APP_TOKEN | ForEach-Object {
            $StreamEvent = $_
            $Data = $StreamEvent.Data

            # the response for blocking mode
            if ($null -eq $StreamEvent.Event) {
                $null = $Answer.Clear().Append($Data.answer)
                $ResponseConversationId = $Data.conversation_id
                return
            }

            # the events for streaming mode
            if (-not $IsStreaming) {
                # Dify 1.13.0 returns an event stream for Chatflow apps even in blocking mode, but it only contains pings
                # since the answer is not published to the stream, so stop here instead of waiting forever
                throw "Dify returned an event stream although blocking mode was requested. This happens with Chatflow apps on Dify 1.13.0, where the response never completes. Use -ResponseMode Streaming instead."
            }
            if ($Data -and $Data.PSObject.Properties["conversation_id"] -and $Data.conversation_id) {
                $ResponseConversationId = $Data.conversation_id
            }
            switch ($StreamEvent.Event) {
                { $_ -in @("message", "agent_message") } {
                    # a chunk of the answer
                    if (-not $Data.answer) {
                        break
                    }
                    $null = $Answer.Append($Data.answer)
                    if ($IsStreaming) {
                        if (-not $IsAnswerHeaderShown) {
                            Write-Host -BackgroundColor DarkCyan -NoNewline " Dify "
                            Write-Host ""
                            $IsAnswerHeaderShown = $true
                        }
                        Write-Host -ForegroundColor Cyan -NoNewline $Data.answer
                    }
                }
                "message_replace" {
                    # the whole answer is replaced, e.g. by the output moderation
                    $null = $Answer.Clear().Append($Data.answer)
                    if ($IsStreaming -and $IsAnswerHeaderShown) {
                        Write-Host ""
                        Write-Host -ForegroundColor DarkGray "(The answer above has been replaced with the following)"
                        Write-Host -ForegroundColor Cyan -NoNewline $Data.answer
                    }
                }
                "workflow_paused" {
                    Write-Warning "The workflow has been paused, e.g. by a human input node, which is not supported by this cmdlet."
                }
                "workflow_finished" {
                    $WorkflowStatus = $Data.data.status
                    $WorkflowError = $Data.data.error
                }
                "error" {
                    throw $Data.message
                }
            }
        }
        if ($WorkflowStatus -and $WorkflowStatus -notin @("succeeded", "partial-succeeded", "paused")) {
            throw "The workflow has finished with status '$WorkflowStatus': $WorkflowError"
        }
    }
    catch {
        if ($IsAnswerHeaderShown) {
            Write-Host ""
        }
        throw "Failed to send chat message: $_"
    }
    $EndTime = Get-Date

    $ResponseAnswer = $Answer.ToString()
    $env:PSDIFY_CONVERSATION_ID = $ResponseConversationId

    # display the message from dify
    if ($IsAnswerHeaderShown) {
        # the answer has already been displayed while streaming
        Write-Host ""
    }
    else {
        Write-Host -BackgroundColor DarkCyan -NoNewline " Dify "
        Write-Host ""
        Write-Host -ForegroundColor Cyan $ResponseAnswer
    }
    Write-Host ""

    # display the metadata
    Write-Host -BackgroundColor DarkGray -NoNewline " Meta "
    Write-Host ""
    if ($IsNewSession) {
        Write-Host -ForegroundColor DarkGray "Conversation ID: $($ResponseConversationId) (New)"
    }
    else {
        Write-Host -ForegroundColor DarkGray "Conversation ID: $($ResponseConversationId)"
    }
    Write-Host -ForegroundColor DarkGray "Duration: $([int]($EndTime - $StartTime).TotalMilliseconds) ms ($($StartTime.ToString("HH:mm:ss"))) to ($($EndTime.ToString("HH:mm:ss")))"
    Write-Host ""

    # save the log
    $Log = @{
        "Message"        = $Message
        "Response"       = $ResponseAnswer
        "ConversationId" = $ResponseConversationId
        "IsNewSession"   = (-not $ConversationId)
        "StartTime"      = $StartTime
        "EndTime"        = $EndTime
        "Duration"       = [int]($EndTime - $StartTime).TotalMilliseconds
    }
    if (-not (Test-Path -Path ".\Logs")) {
        $null = New-Item -Path ".\Logs" -ItemType Directory
    }
    $Log | ConvertTo-Json -Compress | Out-File -Append -FilePath ".\Logs\ChatMessages-$(Get-Date -Format 'yyyy-MM-dd').json"

    return
}
