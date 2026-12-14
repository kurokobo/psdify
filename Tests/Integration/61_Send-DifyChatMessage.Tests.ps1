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
}

Describe "Connection" -Tag "chat" {
    It "should connect correct server" {
        $env:PSDIFY_URL | Should -Be $DefaultServer
    }
}

Describe "Send-DifyChatMessage" -Tag "chat" { 
    BeforeAll {
        Get-DifyKnowledge | Remove-DifyKnowledge -Confirm:$false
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
        $null = Set-DifySystemModel -Type "text-embedding" -Provider "openai" -Name "text-embedding-3-small"

        $TestKnowledge = New-DifyKnowledge -Name "Test Knowledge"
        # Add documents one by one since the Sandbox plan of Dify Cloud does not support batch upload
        Get-ChildItem -Path (Join-Path -Path $env:PSDIFY_TEST_ROOT_ASSETS -ChildPath "document_test*.md") | ForEach-Object {
            $null = Add-DifyDocument -Knowledge $TestKnowledge -Path $_.FullName -Wait
        }

        $OldKnowledgeId = "c1410caa-1a19-4a86-b9c8-a4c252d6e930"
        $TestAppWithoutKnowledge = Import-DifyApp -Path (Join-Path -Path $env:PSDIFY_TEST_ROOT_ASSETS -ChildPath "app_chat.yml")
        $TestAppWithKnowledge = (Get-DifyDSLContent -Path (Join-Path -Path $env:PSDIFY_TEST_ROOT_ASSETS -ChildPath "app_knowledge.yml")) -replace $OldKnowledgeId, $TestKnowledge.Id | Import-DifyApp -Content
        $TestAppWithoutKnowledgeAPIKey = $TestAppWithoutKnowledge | New-DifyAppAPIKey
        $TestAppWithKnowledgeAPIKey = $TestAppWithKnowledge | New-DifyAppAPIKey

        $TestAgentApp = Import-DifyApp -Path (Join-Path -Path $env:PSDIFY_TEST_ROOT_ASSETS -ChildPath "app_agent.yml")
        $TestAgentAppAPIKey = $TestAgentApp | New-DifyAppAPIKey

        # Chatflow apps have to be published before they can be used through the Service API
        $TestChatflowApp = Import-DifyApp -Path (Join-Path -Path $env:PSDIFY_TEST_ROOT_ASSETS -ChildPath "app_chatflow.yml")
        $PublishEndpoint = Join-Url -Segments @($env:PSDIFY_URL, "/console/api/apps", $TestChatflowApp.Id, "/workflows/publish")
        & (Get-Module -Name PSDify) {
            param ($Uri)
            $null = Invoke-DifyRestMethod -Uri $Uri -Method "POST" -Body "{}" -SessionOrToken $script:PSDIFY_CONSOLE_AUTH
        } $PublishEndpoint
        $TestChatflowAppAPIKey = $TestChatflowApp | New-DifyAppAPIKey

        # record the output to the console to inspect how the answer is displayed
        $global:PSDifyTestHostOutput = New-Object -TypeName "System.Collections.Generic.List[PSObject]"
        Mock -ModuleName PSDify -CommandName Write-Host {
            $global:PSDifyTestHostOutput.Add([PSCustomObject]@{
                    Object          = "$Object"
                    NoNewline       = [Bool] $NoNewline
                    ForegroundColor = "$ForegroundColor"
                })
        }

        # the answer is written in cyan, in one piece in blocking mode or chunk by chunk in streaming mode
        function Get-AnswerOutput {
            $global:PSDifyTestHostOutput | Where-Object { $_.ForegroundColor -eq "Cyan" }
        }
        function Get-AnswerText {
            (Get-AnswerOutput | ForEach-Object { $_.Object }) -join ""
        }
    }
    BeforeEach {
        $global:PSDifyTestHostOutput.Clear()
    }
    AfterAll {
        Remove-Variable -Name "PSDifyTestHostOutput" -Scope Global -ErrorAction SilentlyContinue
        Get-DifyKnowledge | Remove-DifyKnowledge -Confirm:$false
        Get-DifyApp | Remove-DifyApp -Confirm:$false
    }

    Context "Send messages" {
        It "should send messages without knowledge" {
            $env:PSDIFY_APP_TOKEN = $TestAppWithoutKnowledgeAPIKey.Token
            Send-DifyChatMessage -NewSession -Message "If I say ping, please respond with pong."
            Send-DifyChatMessage -Message "Ping"

            Assert-MockCalled -ModuleName PSDify -CommandName Write-Host -ParameterFilter { $Object -like "*Pong*" }
        }
        It "should send messages without knowledge with multibyte characters" {
            $env:PSDIFY_APP_TOKEN = $TestAppWithoutKnowledgeAPIKey.Token
            Send-DifyChatMessage -NewSession -Message "日本語で朝の挨拶は？ ひらがなで。"

            Assert-MockCalled -ModuleName PSDify -CommandName Write-Host -ParameterFilter { $Object -like "*おはよ*" }
        }
        It "should send messages with knowledge" {
            $env:PSDIFY_APP_TOKEN = $TestAppWithKnowledgeAPIKey.Token
            Send-DifyChatMessage -NewSession -Message "What is the vegetable that is deep ruby red in color ?"

            Assert-MockCalled -ModuleName PSDify -CommandName Write-Host -ParameterFilter { $Object -like "*Rubyroot*" }
        }
    }

    Context "Send messages in streaming mode" {
        It "should send messages in streaming mode" {
            $env:PSDIFY_APP_TOKEN = $TestAppWithoutKnowledgeAPIKey.Token
            Send-DifyChatMessage -NewSession -Message "If I say ping, please respond with pong." -ResponseMode "Streaming"
            $ConversationId = $env:PSDIFY_CONVERSATION_ID
            $ConversationId | Should -Not -BeNullOrEmpty

            $global:PSDifyTestHostOutput.Clear()
            Send-DifyChatMessage -Message "Ping" -ResponseMode "Streaming"

            $env:PSDIFY_CONVERSATION_ID | Should -Be $ConversationId
            Get-AnswerText | Should -BeLike "*Pong*"
            Assert-MockCalled -ModuleName PSDify -CommandName Write-Host -ParameterFilter { $Object -eq "Conversation ID: $ConversationId" }
        }
        It "should send messages in streaming mode with multibyte characters" {
            $env:PSDIFY_APP_TOKEN = $TestAppWithoutKnowledgeAPIKey.Token
            Send-DifyChatMessage -NewSession -Message "日本語で朝の挨拶は？ ひらがなで。" -ResponseMode "Streaming"

            Get-AnswerText | Should -BeLike "*おはよ*"
        }
        It "should send messages in streaming mode with knowledge" {
            $env:PSDIFY_APP_TOKEN = $TestAppWithKnowledgeAPIKey.Token
            Send-DifyChatMessage -NewSession -Message "What is the vegetable that is deep ruby red in color ?" -ResponseMode "Streaming"

            Get-AnswerText | Should -BeLike "*Rubyroot*"
        }
        It "should display the answer chunk by chunk in streaming mode" {
            $env:PSDIFY_APP_TOKEN = $TestAppWithoutKnowledgeAPIKey.Token
            Send-DifyChatMessage -NewSession -Message "Count from 1 to 30, separated by commas." -ResponseMode "Streaming"

            $Output = @(Get-AnswerOutput)
            $Output.Count | Should -BeGreaterThan 1
            $Output | ForEach-Object { $_.NoNewline | Should -BeTrue }
            Get-AnswerText | Should -BeLike "*29*30*"
        }
        It "should display the answer at once in blocking mode" {
            $env:PSDIFY_APP_TOKEN = $TestAppWithoutKnowledgeAPIKey.Token
            Send-DifyChatMessage -NewSession -Message "Count from 1 to 30, separated by commas." -ResponseMode "Blocking"

            $Output = @(Get-AnswerOutput)
            $Output.Count | Should -Be 1
            $Output[0].NoNewline | Should -BeFalse
            Get-AnswerText | Should -BeLike "*29*30*"
        }
    }

    Context "Handle errors" {
        It "should throw an error for a conversation that does not exist in <ResponseMode> mode" -ForEach @(
            @{ ResponseMode = "Blocking" }
            @{ ResponseMode = "Streaming" }
        ) {
            $env:PSDIFY_APP_TOKEN = $TestAppWithoutKnowledgeAPIKey.Token
            $env:PSDIFY_CONVERSATION_ID = [Guid]::NewGuid().ToString()
            { Send-DifyChatMessage -Message "Ping" -ResponseMode $ResponseMode } | Should -Throw "*Failed to send chat message*Conversation Not Exists*"
        }
        It "should throw an error for an invalid token in <ResponseMode> mode" -ForEach @(
            @{ ResponseMode = "Blocking" }
            @{ ResponseMode = "Streaming" }
        ) {
            $env:PSDIFY_APP_TOKEN = "app-invalid"
            { Send-DifyChatMessage -NewSession -Message "Ping" -ResponseMode $ResponseMode } | Should -Throw "*Failed to send chat message*"
        }
    }

    Context "Send messages to Agent apps" {
        It "should send messages in streaming mode" {
            $env:PSDIFY_APP_TOKEN = $TestAgentAppAPIKey.Token
            Send-DifyChatMessage -NewSession -Message "If I say ping, please respond with pong." -ResponseMode "Streaming"
            $ConversationId = $env:PSDIFY_CONVERSATION_ID

            $global:PSDifyTestHostOutput.Clear()
            Send-DifyChatMessage -Message "Ping" -ResponseMode "Streaming"

            $env:PSDIFY_CONVERSATION_ID | Should -Be $ConversationId
            Get-AnswerText | Should -BeLike "*Pong*"
        }
        It "should throw an error in blocking mode" {
            # Agent apps do not support blocking mode
            $env:PSDIFY_APP_TOKEN = $TestAgentAppAPIKey.Token
            { Send-DifyChatMessage -NewSession -Message "Ping" -ResponseMode "Blocking" } | Should -Throw "*Failed to send chat message*blocking mode*"
        }
    }

    Context "Send messages to Chatflow apps" {
        It "should send messages in streaming mode" {
            $env:PSDIFY_APP_TOKEN = $TestChatflowAppAPIKey.Token
            Send-DifyChatMessage -NewSession -Message "If I say ping, please respond with pong." -ResponseMode "Streaming"
            $ConversationId = $env:PSDIFY_CONVERSATION_ID

            $global:PSDifyTestHostOutput.Clear()
            Send-DifyChatMessage -Message "Ping" -ResponseMode "Streaming"

            $env:PSDIFY_CONVERSATION_ID | Should -Be $ConversationId
            Get-AnswerText | Should -BeLike "Chatflow: *Pong*"
            @(Get-AnswerOutput).Count | Should -BeGreaterThan 1
        }
        It "should send messages in blocking mode" {
            $env:PSDIFY_APP_TOKEN = $TestChatflowAppAPIKey.Token
            if (Compare-SimpleVersion -Version $env:PSDIFY_VERSION -Eq "1.13.0") {
                # Dify 1.13.0 returns an event stream that never completes for Chatflow apps in blocking mode
                { Send-DifyChatMessage -NewSession -Message "Ping" -ResponseMode "Blocking" } | Should -Throw "*Use -ResponseMode Streaming instead*"
                return
            }
            Send-DifyChatMessage -NewSession -Message "If I say ping, please respond with pong." -ResponseMode "Blocking"
            $ConversationId = $env:PSDIFY_CONVERSATION_ID

            $global:PSDifyTestHostOutput.Clear()
            Send-DifyChatMessage -Message "Ping" -ResponseMode "Blocking"

            $env:PSDIFY_CONVERSATION_ID | Should -Be $ConversationId
            Get-AnswerText | Should -BeLike "Chatflow: *Pong*"
            @(Get-AnswerOutput).Count | Should -Be 1
        }
    }
}