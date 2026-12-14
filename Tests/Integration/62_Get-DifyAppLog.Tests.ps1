#Requires -Modules @{ ModuleName="Pester"; ModuleVersion="5.6" }

BeforeDiscovery {
    $PesterPhase = "BeforeDiscovery"
    . (Join-Path -Path (Split-Path -Path $PSScriptRoot) -ChildPath "Initialize-PSDifyPester.ps1")
}

BeforeAll {
    . (Join-Path -Path (Split-Path -Path $PSScriptRoot) -ChildPath "Initialize-PSDifyPester.ps1")

    Start-DifyInstance -Path $env:PSDIFY_TEST_ROOT_DIFY -Version $env:PSDIFY_TEST_VERSION
    Show-DifyConnectionStatus (Connect-DifyTest)

    $env:PSDIFY_APP_URL = $DefaultAPIServer

    function Invoke-DifyTestConsoleApi {
        param (
            [String] $Path,
            [Hashtable] $Body
        )
        $Uri = Join-Url -Segments @($env:PSDIFY_URL, "/console/api", $Path)
        Invoke-DifyRestMethod -Uri $Uri -Method "POST" -Body ($Body | ConvertTo-Json -Depth 10) -SessionOrToken (Get-PSDifyConsoleAuth)
    }
    function Invoke-DifyTestServiceApi {
        # Run an app through the service api in the streaming mode, since some versions of Dify do not return
        # the result in the blocking mode, and return the ids and the answer collected from the events
        param (
            [String] $Path,
            [String] $Token,
            [Hashtable] $Body
        )
        $Uri = Join-Url -Segments @($DefaultAPIServer, "/v1", $Path)
        $Body.response_mode = "streaming"
        $Stream = Invoke-DifyRestMethod -Uri $Uri -Method "POST" -Body ($Body | ConvertTo-Json -Depth 10) -Token $Token
        return ConvertFrom-DifyTestStream -Stream $Stream
    }
    function ConvertFrom-DifyTestStream {
        # Collect the ids and the answer from the events of a streaming response
        param (
            [String] $Stream
        )
        $Result = @{
            "conversation_id" = $null
            "message_id"      = $null
            "workflow_run_id" = $null
            "answer"          = ""
        }
        foreach ($Line in ($Stream -split "\r?\n")) {
            if ($Line -notmatch "^data: (\{.+\})$") {
                continue
            }
            $Data = $Matches[1] | ConvertFrom-Json
            foreach ($Key in @("conversation_id", "message_id", "workflow_run_id")) {
                if ($Data.$Key -and -not $Result[$Key]) {
                    $Result[$Key] = $Data.$Key
                }
            }
            if ($Data.event -eq "message") {
                $Result.answer += $Data.answer
            }
        }
        return [PSCustomObject] $Result
    }
}

Describe "Connection" -Tag "log" {
    It "should connect correct server" {
        $env:PSDIFY_URL | Should -Be $DefaultServer
    }
}

Describe "Get-DifyAppLog" -Tag "log" {
    BeforeAll {
        Get-DifyApp | Remove-DifyApp -Confirm:$false

        if ($env:PSDIFY_PLUGIN_SUPPORT) {
            if (-not (Get-DifyPlugin -Id "langgenius/openai")) {
                Find-DifyPlugin -Id "langgenius/openai" | Install-DifyPlugin -Wait
            }
        }
        $null = New-DifyModel -Provider "openai" -From "predefined" -Credential @{
            "openai_api_key" = $env:PSDIFY_TEST_OPENAI_KEY
        }
        $null = Set-DifySystemModel -Type "llm" -Provider "openai" -Name "gpt-5.6-luna"

        $ChatApp = Import-DifyApp -Path (Join-Path -Path $env:PSDIFY_TEST_ROOT_ASSETS -ChildPath "app_chat.yml")
        $CompletionApp = Import-DifyApp -Path (Join-Path -Path $env:PSDIFY_TEST_ROOT_ASSETS -ChildPath "app_completion.yml")
        $ChatflowApp = Import-DifyApp -Path (Join-Path -Path $env:PSDIFY_TEST_ROOT_ASSETS -ChildPath "app_advanced_chat.yml")
        $WorkflowApp = Import-DifyApp -Path (Join-Path -Path $env:PSDIFY_TEST_ROOT_ASSETS -ChildPath "app_workflow.yml")
        foreach ($App in @($ChatflowApp, $WorkflowApp)) {
            $null = Invoke-DifyTestConsoleApi -Path "/apps/$($App.Id)/workflows/publish" -Body @{}
        }

        Mock -ModuleName PSDify -CommandName Write-Host { }

        # two messages in a conversation of the chat app
        $env:PSDIFY_APP_TOKEN = ($ChatApp | New-DifyAppAPIKey).Token
        Send-DifyChatMessage -NewSession -Message "If I say ping, please respond with pong."
        Send-DifyChatMessage -Message "Ping"
        $ChatConversationId = $env:PSDIFY_CONVERSATION_ID

        # a completion
        $CompletionToken = ($CompletionApp | New-DifyAppAPIKey).Token
        $CompletionResponse = Invoke-DifyTestServiceApi -Path "/completion-messages" -Token $CompletionToken -Body @{
            "inputs"        = @{ "text" = "Hello completion" }
            "user"          = "psdify-test"
        }

        # a run through the service api and a preview run of the advanced-chat app
        $ChatflowToken = ($ChatflowApp | New-DifyAppAPIKey).Token
        $ChatflowResponse = Invoke-DifyTestServiceApi -Path "/chat-messages" -Token $ChatflowToken -Body @{
            "inputs"        = @{}
            "query"         = "Hello chatflow"
            "user"          = "psdify-test"
        }
        $null = Invoke-DifyTestConsoleApi -Path "/apps/$($ChatflowApp.Id)/advanced-chat/workflows/draft/run" -Body @{
            "inputs"          = @{}
            "query"           = "Preview chatflow"
            "conversation_id" = ""
        }

        # a run through the service api and a preview run of the workflow app
        $WorkflowToken = ($WorkflowApp | New-DifyAppAPIKey).Token
        $WorkflowResponse = Invoke-DifyTestServiceApi -Path "/workflows/run" -Token $WorkflowToken -Body @{
            "inputs"        = @{ "text" = "Hello workflow" }
            "user"          = "psdify-test"
        }
        $null = Invoke-DifyTestConsoleApi -Path "/apps/$($WorkflowApp.Id)/workflows/draft/run" -Body @{
            "inputs" = @{ "text" = "Preview workflow" }
        }
    }
    AfterAll {
        Get-DifyApp | Remove-DifyApp -Confirm:$false
    }

    Context "Get logs" {
        It "should get logs of the chat app" {
            $Logs = @($ChatApp | Get-DifyAppLog)
            $Logs | Should -HaveCount 1
            $Logs[0].AppId | Should -Be $ChatApp.Id
            $Logs[0].AppName | Should -Be $ChatApp.Name
            $Logs[0].AppMode | Should -Be "chat"
            $Logs[0].Type | Should -Be "Conversation"
            $Logs[0].ConversationId | Should -Be $ChatConversationId
            $Logs[0].WorkflowRunId | Should -BeNullOrEmpty
            $Logs[0].Source | Should -Be "api"
            $Logs[0].IsPreview | Should -BeNullOrEmpty
            $Logs[0].User | Should -Be "PSDify"
            $Logs[0].Summary | Should -Be "If I say ping, please respond with pong."
            $Logs[0].MessageCount | Should -Be 2
            $Logs[0].CreatedAt | Should -BeOfType [DateTime]
            $Logs[0].UpdatedAt | Should -BeOfType [DateTime]
            $Logs[0].UpdatedAt | Should -BeGreaterOrEqual $Logs[0].CreatedAt
            $Logs[0].Raw.id | Should -Be $ChatConversationId
        }
        It "should get logs of the completion app" {
            $Logs = @($CompletionApp | Get-DifyAppLog)
            $Logs | Should -HaveCount 1
            $Logs[0].AppMode | Should -Be "completion"
            $Logs[0].Type | Should -Be "Conversation"
            $Logs[0].ConversationId | Should -Not -BeNullOrEmpty
            $Logs[0].Source | Should -Be "api"
            $Logs[0].User | Should -Be "psdify-test"
            $Logs[0].MessageCount | Should -Be 1
        }
        It "should get logs of the advanced-chat app without preview" {
            $Logs = @($ChatflowApp | Get-DifyAppLog)
            $Logs | Should -HaveCount 1
            $Logs[0].Type | Should -Be "Conversation"
            $Logs[0].ConversationId | Should -Be $ChatflowResponse.conversation_id
            $Logs[0].Source | Should -Be "api"
            $Logs[0].IsPreview | Should -BeFalse
            $Logs[0].User | Should -Be "psdify-test"
            $Logs[0].Summary | Should -Be "Hello chatflow"
            $Logs[0].MessageCount | Should -Be 1
        }
        It "should get logs of the advanced-chat app with preview" {
            $Logs = @($ChatflowApp | Get-DifyAppLog -IncludePreview)
            $Logs | Should -HaveCount 2
            $Preview = $Logs | Where-Object { $_.IsPreview }
            $Preview.Type | Should -Be "WorkflowRun"
            $Preview.ConversationId | Should -Not -BeNullOrEmpty
            $Preview.ConversationId | Should -Not -Be $ChatflowResponse.conversation_id
            $Preview.WorkflowRunId | Should -Not -BeNullOrEmpty
            $Preview.Source | Should -Be "debugging"
            $Preview.User | Should -Be $DefaultEmail
            $Preview.Status | Should -Be "succeeded"
        }
        It "should get logs of the workflow app without preview" {
            $Logs = @($WorkflowApp | Get-DifyAppLog)
            $Logs | Should -HaveCount 1
            $Logs[0].Type | Should -Be "WorkflowRun"
            $Logs[0].ConversationId | Should -BeNullOrEmpty
            $Logs[0].WorkflowRunId | Should -Be $WorkflowResponse.workflow_run_id
            $Logs[0].Source | Should -Be "service-api"
            $Logs[0].IsPreview | Should -BeFalse
            $Logs[0].User | Should -Be "psdify-test"
            $Logs[0].Status | Should -Be "succeeded"
            $Logs[0].ElapsedTime | Should -BeGreaterThan 0
        }
        It "should get logs of the workflow app with preview" {
            $Logs = @($WorkflowApp | Get-DifyAppLog -IncludePreview)
            $Logs | Should -HaveCount 2
            $Preview = $Logs | Where-Object { $_.IsPreview }
            $Preview.Type | Should -Be "WorkflowRun"
            $Preview.WorkflowRunId | Should -Not -Be $WorkflowResponse.workflow_run_id
            $Preview.Source | Should -Be "debugging"
            $Preview.User | Should -Be $DefaultEmail
        }
        It "should get logs of all apps" {
            $Logs = @(Get-DifyAppLog -IncludePreview)
            $Logs | Should -HaveCount 6
            $Logs = @(Get-DifyApp | Get-DifyAppLog -Limit 1 -IncludePreview)
            $Logs | Should -HaveCount 4
            ($Logs.AppId | Sort-Object) | Should -Be (@($ChatApp.Id, $CompletionApp.Id, $ChatflowApp.Id, $WorkflowApp.Id) | Sort-Object)
        }
        It "should sort logs of an app from the newest" {
            $Logs = @($WorkflowApp | Get-DifyAppLog -IncludePreview)
            $Logs[0].UpdatedAt | Should -BeGreaterOrEqual $Logs[1].UpdatedAt
            $Logs = @($WorkflowApp | Get-DifyAppLog -IncludePreview -Limit 1)
            $Logs | Should -HaveCount 1
        }
        It "should sort logs of all apps together" {
            $Logs = @(Get-DifyApp | Get-DifyAppLog -IncludePreview)
            $Logs | Should -HaveCount 6
            for ($i = 1; $i -lt $Logs.Count; $i++) {
                $Logs[$i - 1].UpdatedAt | Should -BeGreaterOrEqual $Logs[$i].UpdatedAt
            }
            $Logs = @(Get-DifyApp | Get-DifyAppLog -IncludePreview -SortBy CreatedAt -Order Asc)
            $Logs | Should -HaveCount 6
            for ($i = 1; $i -lt $Logs.Count; $i++) {
                $Logs[$i - 1].CreatedAt | Should -BeLessOrEqual $Logs[$i].CreatedAt
            }
        }
        It "should get the oldest log of the completion app" {
            $Logs = @($CompletionApp | Get-DifyAppLog -Order Asc)
            $Logs | Should -HaveCount 1
            $Logs[0].MessageCount | Should -Be 1
        }
        It "should filter logs by time" {
            @(Get-DifyAppLog -IncludePreview -Since (Get-Date).AddMinutes(10)) | Should -HaveCount 0
            @(Get-DifyAppLog -IncludePreview -Until (Get-Date).AddDays(-1)) | Should -HaveCount 0
            @(Get-DifyAppLog -IncludePreview -Since (Get-Date).AddDays(-1) -Until (Get-Date).AddMinutes(10)) | Should -HaveCount 6
        }
        It "should filter logs by keyword" {
            $Logs = @($ChatApp, $ChatflowApp | Get-DifyAppLog -Keyword "chatflow")
            $Logs | Should -HaveCount 1
            $Logs[0].AppId | Should -Be $ChatflowApp.Id
            @($ChatApp | Get-DifyAppLog -Keyword "no such keyword") | Should -HaveCount 0
        }
    }

    Context "Get messages" {
        It "should get messages of the chat app" {
            $Messages = @($ChatApp | Get-DifyAppLog | Get-DifyAppMessage)
            $Messages | Should -HaveCount 2
            $Messages[0].AppId | Should -Be $ChatApp.Id
            $Messages[0].ConversationId | Should -Be $ChatConversationId
            $Messages[0].Query | Should -Be "If I say ping, please respond with pong."
            $Messages[1].Query | Should -Be "Ping"
            $Messages[1].Answer | Should -BeLike "*pong*"
            $Messages[1].Status | Should -Be "normal"
            $Messages[1].FromSource | Should -Be "api"
            $Messages[1].MessageTokens | Should -BeGreaterThan 0
            $Messages[1].AnswerTokens | Should -BeGreaterThan 0
            $Messages[1].TotalTokens | Should -BeGreaterThan 0
            $Messages[1].WorkflowRunId | Should -BeNullOrEmpty
            $Messages[1].CreatedAt | Should -BeGreaterOrEqual $Messages[0].CreatedAt
        }
        It "should get messages by the conversation id" {
            $Messages = @(Get-DifyAppMessage -App $ChatApp -ConversationId $ChatConversationId)
            $Messages | Should -HaveCount 2
            $Messages = @(Get-DifyAppMessage -AppId $ChatApp.Id -ConversationId $ChatConversationId)
            $Messages | Should -HaveCount 2
            $Messages = @(Get-DifyAppMessage $ChatApp $ChatConversationId)
            $Messages | Should -HaveCount 2
        }
        It "should get a message of the completion app" {
            $Messages = @($CompletionApp | Get-DifyAppLog | Get-DifyAppMessage)
            $Messages | Should -HaveCount 1
            $Messages[0].Id | Should -Be $CompletionResponse.message_id
            $Messages[0].Inputs.text | Should -Be "Hello completion"
            $Messages[0].Answer | Should -Be $CompletionResponse.answer
        }
        It "should get messages of the advanced-chat app including preview" {
            $Messages = @($ChatflowApp | Get-DifyAppLog -IncludePreview | Get-DifyAppMessage)
            $Messages | Should -HaveCount 2
            ($Messages | Where-Object { $_.Query -eq "Hello chatflow" }).Answer | Should -Be "Echo: Hello chatflow"
            ($Messages | Where-Object { $_.Query -eq "Hello chatflow" }).FromSource | Should -Be "api"
            ($Messages | Where-Object { $_.Query -eq "Preview chatflow" }).Answer | Should -Be "Echo: Preview chatflow"
            ($Messages | Where-Object { $_.Query -eq "Preview chatflow" }).FromSource | Should -Be "console"
            $Messages.WorkflowRunId | Should -Not -BeNullOrEmpty
        }
        It "should get nothing from logs of the workflow app" {
            @($WorkflowApp | Get-DifyAppLog | Get-DifyAppMessage) | Should -HaveCount 0
        }
    }

    Context "Get workflow runs" {
        It "should get a workflow run of the workflow app" {
            $Runs = @($WorkflowApp | Get-DifyAppLog | Get-DifyAppWorkflowRun)
            $Runs | Should -HaveCount 1
            $Runs[0].AppId | Should -Be $WorkflowApp.Id
            $Runs[0].Id | Should -Be $WorkflowResponse.workflow_run_id
            $Runs[0].Status | Should -Be "succeeded"
            $Runs[0].Inputs.text | Should -Be "Hello workflow"
            $Runs[0].Outputs.result | Should -Be "Echo: Hello workflow"
            $Runs[0].Error | Should -BeNullOrEmpty
            $Runs[0].TotalSteps | Should -Be 3
            $Runs[0].CreatedBy | Should -Be "psdify-test"
            $Runs[0].CreatedAt | Should -BeOfType [DateTime]
            $Runs[0].FinishedAt | Should -BeOfType [DateTime]
            $Runs[0].PSObject.Properties.Name | Should -Not -Contain "Nodes"
        }
        It "should get a workflow run with nodes" {
            $Runs = @($WorkflowApp | Get-DifyAppLog -IncludePreview | Where-Object { $_.IsPreview } | Get-DifyAppWorkflowRun -IncludeNodes)
            $Runs | Should -HaveCount 1
            $Runs[0].Outputs.result | Should -Be "Echo: Preview workflow"
            $Runs[0].CreatedBy | Should -Be $DefaultEmail
            $Runs[0].Nodes | Should -HaveCount 3
            $Runs[0].Nodes.NodeType | Should -Be @("start", "template-transform", "end")
            $Runs[0].Nodes[1].Title | Should -Be "Template"
            $Runs[0].Nodes[1].Status | Should -Be "succeeded"
            $Runs[0].Nodes[1].Inputs.text | Should -Be "Preview workflow"
            $Runs[0].Nodes[1].Outputs.output | Should -Be "Echo: Preview workflow"
        }
        It "should get workflow runs from messages of the advanced-chat app" {
            $Runs = @($ChatflowApp | Get-DifyAppLog | Get-DifyAppMessage | Get-DifyAppWorkflowRun -IncludeNodes)
            $Runs | Should -HaveCount 1
            $Runs[0].Status | Should -Be "succeeded"
            $Runs[0].Outputs.answer | Should -Be "Echo: Hello chatflow"
            $Runs[0].Nodes.NodeType | Should -Be @("start", "answer")
        }
        It "should get a workflow run by the id" {
            $Run = Get-DifyAppWorkflowRun -App $WorkflowApp -WorkflowRunId $WorkflowResponse.workflow_run_id
            $Run.Id | Should -Be $WorkflowResponse.workflow_run_id
            $Run = Get-DifyAppWorkflowRun -AppId $WorkflowApp.Id -WorkflowRunId $WorkflowResponse.workflow_run_id
            $Run.Id | Should -Be $WorkflowResponse.workflow_run_id
            $Run = Get-DifyAppWorkflowRun $WorkflowApp $WorkflowResponse.workflow_run_id
            $Run.Id | Should -Be $WorkflowResponse.workflow_run_id
        }
        It "should get nothing from logs of the chat app" {
            @($ChatApp | Get-DifyAppLog | Get-DifyAppWorkflowRun) | Should -HaveCount 0
        }
    }
}

Describe "Get-DifyAppLog with sorting" -Tag "log" {
    BeforeAll {
        Get-DifyApp | Remove-DifyApp -Confirm:$false

        $ChatflowApp = Import-DifyApp -Path (Join-Path -Path $env:PSDIFY_TEST_ROOT_ASSETS -ChildPath "app_advanced_chat.yml")
        $WorkflowApp = Import-DifyApp -Path (Join-Path -Path $env:PSDIFY_TEST_ROOT_ASSETS -ChildPath "app_workflow.yml")
        foreach ($App in @($ChatflowApp, $WorkflowApp)) {
            $null = Invoke-DifyTestConsoleApi -Path "/apps/$($App.Id)/workflows/publish" -Body @{}
        }

        # Dify keeps the time in seconds, so wait between the entries whose order is tested
        $Interval = 1500

        # conversation A starts first, conversation B starts next, and then A is continued,
        # so that the order by the creation time and the order by the update time differ
        $ChatflowToken = ($ChatflowApp | New-DifyAppAPIKey).Token
        $ConversationA = Invoke-DifyTestServiceApi -Path "/chat-messages" -Token $ChatflowToken -Body @{
            "inputs" = @{}
            "query"  = "Conversation A"
            "user"   = "psdify-test"
        }
        Start-Sleep -Milliseconds $Interval
        $ConversationB = Invoke-DifyTestServiceApi -Path "/chat-messages" -Token $ChatflowToken -Body @{
            "inputs" = @{}
            "query"  = "Conversation B"
            "user"   = "psdify-test"
        }
        Start-Sleep -Milliseconds $Interval
        $null = Invoke-DifyTestServiceApi -Path "/chat-messages" -Token $ChatflowToken -Body @{
            "inputs"          = @{}
            "query"           = "Continue A"
            "user"            = "psdify-test"
            "conversation_id" = $ConversationA.conversation_id
        }

        # more runs than a page holds, with the first one older than the others,
        # both through the service api and in the preview
        $RunCount = 25
        $WorkflowToken = ($WorkflowApp | New-DifyAppAPIKey).Token
        $FirstRun = Invoke-DifyTestServiceApi -Path "/workflows/run" -Token $WorkflowToken -Body @{
            "inputs" = @{ "text" = "Run 1" }
            "user"   = "psdify-test"
        }
        $FirstPreviewRun = ConvertFrom-DifyTestStream -Stream (Invoke-DifyTestConsoleApi -Path "/apps/$($WorkflowApp.Id)/workflows/draft/run" -Body @{
                "inputs" = @{ "text" = "Preview 1" }
            })
        Start-Sleep -Milliseconds $Interval
        for ($i = 2; $i -le $RunCount; $i++) {
            $null = Invoke-DifyTestServiceApi -Path "/workflows/run" -Token $WorkflowToken -Body @{
                "inputs" = @{ "text" = "Run $i" }
                "user"   = "psdify-test"
            }
            $null = Invoke-DifyTestConsoleApi -Path "/apps/$($WorkflowApp.Id)/workflows/draft/run" -Body @{
                "inputs" = @{ "text" = "Preview $i" }
            }
        }
    }
    AfterAll {
        Get-DifyApp | Remove-DifyApp -Confirm:$false
    }

    Context "Sort conversations" {
        It "should sort conversations by the update time" {
            $Logs = @($ChatflowApp | Get-DifyAppLog)
            $Logs.ConversationId | Should -Be @($ConversationA.conversation_id, $ConversationB.conversation_id)
            $Logs = @($ChatflowApp | Get-DifyAppLog -SortBy UpdatedAt -Order Asc)
            $Logs.ConversationId | Should -Be @($ConversationB.conversation_id, $ConversationA.conversation_id)
        }
        It "should sort conversations by the creation time" {
            $Logs = @($ChatflowApp | Get-DifyAppLog -SortBy CreatedAt)
            $Logs.ConversationId | Should -Be @($ConversationB.conversation_id, $ConversationA.conversation_id)
            $Logs = @($ChatflowApp | Get-DifyAppLog -SortBy CreatedAt -Order Asc)
            $Logs.ConversationId | Should -Be @($ConversationA.conversation_id, $ConversationB.conversation_id)
        }
        It "should get the oldest conversation" {
            $Logs = @($ChatflowApp | Get-DifyAppLog -SortBy CreatedAt -Order Asc -Limit 1)
            $Logs | Should -HaveCount 1
            $Logs[0].ConversationId | Should -Be $ConversationA.conversation_id
        }
    }

    Context "Sort workflow runs" {
        It "should get all runs in both orders" {
            $Desc = @($WorkflowApp | Get-DifyAppLog -Limit 100)
            $Asc = @($WorkflowApp | Get-DifyAppLog -Limit 100 -Order Asc)
            $Desc | Should -HaveCount $RunCount
            $Asc | Should -HaveCount $RunCount
            ($Asc.WorkflowRunId | Sort-Object) | Should -Be ($Desc.WorkflowRunId | Sort-Object)
            for ($i = 1; $i -lt $RunCount; $i++) {
                $Desc[$i - 1].CreatedAt | Should -BeGreaterOrEqual $Desc[$i].CreatedAt
                $Asc[$i - 1].CreatedAt | Should -BeLessOrEqual $Asc[$i].CreatedAt
            }
            $Desc[-1].WorkflowRunId | Should -Be $FirstRun.workflow_run_id
            $Asc[0].WorkflowRunId | Should -Be $FirstRun.workflow_run_id
        }
        It "should get the oldest run across pages" {
            $Logs = @($WorkflowApp | Get-DifyAppLog -Order Asc -Limit 1)
            $Logs | Should -HaveCount 1
            $Logs[0].WorkflowRunId | Should -Be $FirstRun.workflow_run_id
            $Logs = @($WorkflowApp | Get-DifyAppLog -Order Asc -Limit 3)
            $Logs | Should -HaveCount 3
            $Logs[0].WorkflowRunId | Should -Be $FirstRun.workflow_run_id
        }
        It "should get the oldest preview run across pages" {
            $Logs = @($WorkflowApp | Get-DifyAppLog -IncludePreview -Limit 100)
            $Logs | Should -HaveCount ($RunCount * 2)
            $Logs = @($WorkflowApp | Get-DifyAppLog -IncludePreview -Order Asc -Limit 2)
            $Logs | Should -HaveCount 2
            ($Logs.WorkflowRunId | Sort-Object) | Should -Be (@($FirstRun.workflow_run_id, $FirstPreviewRun.workflow_run_id) | Sort-Object)
        }
        It "should filter runs by time in the ascending order" {
            $Boundary = ($WorkflowApp | Get-DifyAppLog -Order Asc -Limit 1).CreatedAt.AddMilliseconds(500)
            $Logs = @($WorkflowApp | Get-DifyAppLog -Order Asc -Limit 100 -Until $Boundary)
            $Logs | Should -HaveCount 1
            $Logs[0].WorkflowRunId | Should -Be $FirstRun.workflow_run_id
            $Logs = @($WorkflowApp | Get-DifyAppLog -Order Asc -Limit 100 -Since $Boundary)
            $Logs | Should -HaveCount ($RunCount - 1)
            $Logs.WorkflowRunId | Should -Not -Contain $FirstRun.workflow_run_id
        }
    }
}
