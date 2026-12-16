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

    function Invoke-DifyTestHitTesting {
        # Run a retrieval test of the knowledge in the module scope,
        # so that requests rejected by the rate limit of Dify Cloud are retried
        param (
            [PSCustomObject] $Knowledge,
            [String] $Query
        )
        $Uri = Join-Url -Segments @($env:PSDIFY_URL, "/console/api/datasets", $Knowledge.Id, "/hit-testing")
        $Body = @{ "query" = $Query } | ConvertTo-Json
        & (Get-Module -Name PSDify) {
            param ($Uri, $Body)
            $null = Invoke-DifyRestMethod -Uri $Uri -Method "POST" -Body $Body -SessionOrToken $script:PSDIFY_CONSOLE_AUTH
        } $Uri $Body
    }
}

Describe "Connection" -Tag "knowledgequery" {
    It "should connect correct server" {
        $env:PSDIFY_URL | Should -Be $DefaultServer
    }
}

Describe "Get-DifyKnowledgeQuery" -Tag "knowledgequery" {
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
        $null = Add-DifyDocument -Knowledge $TestKnowledge -Path (Join-Path -Path $env:PSDIFY_TEST_ROOT_ASSETS -ChildPath "document_test1.md") -Wait
        $EmptyKnowledge = New-DifyKnowledge -Name "Empty Knowledge"

        $OldKnowledgeId = "c1410caa-1a19-4a86-b9c8-a4c252d6e930"
        $TestApp = (Get-DifyDSLContent -Path (Join-Path -Path $env:PSDIFY_TEST_ROOT_ASSETS -ChildPath "app_knowledge.yml")) -replace $OldKnowledgeId, $TestKnowledge.Id | Import-DifyApp -Content

        Mock -ModuleName PSDify -CommandName Write-Host { }

        # a query from the app is the oldest
        $AppQuery = "What is the vegetable that is deep ruby red in color ?"
        $env:PSDIFY_APP_TOKEN = ($TestApp | New-DifyAppAPIKey).Token
        Send-DifyChatMessage -NewSession -Message $AppQuery

        # Dify keeps the time in seconds, so wait before the queries whose order is tested
        Start-Sleep -Milliseconds 1500

        # more retrieval tests than a page holds, so that the query from the app is on the second page
        $HitTestingCount = 21
        for ($i = 1; $i -le $HitTestingCount; $i++) {
            Invoke-DifyTestHitTesting -Knowledge $TestKnowledge -Query "Query $i"
        }
    }
    AfterAll {
        Get-DifyKnowledge | Remove-DifyKnowledge -Confirm:$false
        Get-DifyApp | Remove-DifyApp -Confirm:$false
    }

    Context "Get queries" {
        It "should get queries of the knowledge from the newest" {
            $Queries = @($TestKnowledge | Get-DifyKnowledgeQuery -Limit 100)
            $Queries | Should -HaveCount ($HitTestingCount + 1)
            for ($i = 1; $i -lt $Queries.Count; $i++) {
                $Queries[$i - 1].CreatedAt | Should -BeGreaterOrEqual $Queries[$i].CreatedAt
            }
            $Queries[-1].Source | Should -Be "app"
            $Queries[0..($HitTestingCount - 1)].Source | Should -Not -Contain "app"
        }
        It "should get a query of the retrieval test" {
            $Query = $TestKnowledge | Get-DifyKnowledgeQuery -Limit 1
            @($Query) | Should -HaveCount 1
            $Query.KnowledgeId | Should -Be $TestKnowledge.Id
            $Query.KnowledgeName | Should -Be $TestKnowledge.Name
            $Query.Id | Should -Not -BeNullOrEmpty
            $Query.Source | Should -Be "hit_testing"
            $Query.AppId | Should -BeNullOrEmpty
            $Query.AppName | Should -BeNullOrEmpty
            $Query.Content | Should -BeLike "Query *"
            @($Query.Queries) | Should -HaveCount 1
            $Query.Queries[0].ContentType | Should -Be "text_query"
            $Query.Queries[0].Content | Should -Be $Query.Content
            $Query.Queries[0].FileInfo | Should -BeNullOrEmpty
            $Query.UserRole | Should -Be "account"
            $Query.User | Should -Be $DefaultEmail
            $Query.CreatedAt | Should -BeOfType [DateTime]
            $Query.Raw.id | Should -Be $Query.Id
        }
        It "should get a query from the app on the second page" {
            $Query = $TestKnowledge | Get-DifyKnowledgeQuery -Source "app" -Limit 1
            @($Query) | Should -HaveCount 1
            $Query.Source | Should -Be "app"
            $Query.AppId | Should -Be $TestApp.Id
            $Query.AppName | Should -Be $TestApp.Name
            $Query.Content | Should -Be $AppQuery
            $Query.UserRole | Should -Be "end_user"
            $Query.User | Should -Not -BeNullOrEmpty
        }
        It "should limit the number of queries" {
            @($TestKnowledge | Get-DifyKnowledgeQuery) | Should -HaveCount 20
            @($TestKnowledge | Get-DifyKnowledgeQuery -Limit 3) | Should -HaveCount 3
        }
        It "should filter queries by the source" {
            $Queries = @($TestKnowledge | Get-DifyKnowledgeQuery -Source "hit_testing" -Limit 100)
            $Queries | Should -HaveCount $HitTestingCount
            $Queries.Source | Should -Not -Contain "app"
            @($TestKnowledge | Get-DifyKnowledgeQuery -Source "app" -Limit 100) | Should -HaveCount 1
        }
        It "should filter queries by time" {
            $Boundary = ($TestKnowledge | Get-DifyKnowledgeQuery -Source "app").CreatedAt.AddMilliseconds(500)
            $Queries = @($TestKnowledge | Get-DifyKnowledgeQuery -Limit 100 -Since $Boundary)
            $Queries | Should -HaveCount $HitTestingCount
            $Queries.Source | Should -Not -Contain "app"
            $Queries = @($TestKnowledge | Get-DifyKnowledgeQuery -Limit 100 -Until $Boundary)
            $Queries | Should -HaveCount 1
            $Queries[0].Source | Should -Be "app"
            @($TestKnowledge | Get-DifyKnowledgeQuery -Since (Get-Date).AddMinutes(10)) | Should -HaveCount 0
            @($TestKnowledge | Get-DifyKnowledgeQuery -Until (Get-Date).AddDays(-1)) | Should -HaveCount 0
        }
        It "should get no queries of the knowledge without queries" {
            @($EmptyKnowledge | Get-DifyKnowledgeQuery) | Should -HaveCount 0
        }
        It "should get queries of all knowledge" {
            $Queries = @(Get-DifyKnowledgeQuery -Limit 100)
            $Queries | Should -HaveCount ($HitTestingCount + 1)
            $Queries.KnowledgeId | Select-Object -Unique | Should -Be $TestKnowledge.Id
            $Queries = @(Get-DifyKnowledge | Get-DifyKnowledgeQuery -Limit 1)
            $Queries | Should -HaveCount 1
            $Queries[0].KnowledgeId | Should -Be $TestKnowledge.Id
        }
    }
}

Describe "Get-DifyKnowledgeQuery with responses of other versions" -Tag "knowledgequery" {
    # The shape of the response differs between versions of Dify, so test the conversion with mocked responses
    BeforeAll {
        $Knowledge = [PSCustomObject]@{
            Id   = "11111111-1111-1111-1111-111111111111"
            Name = "Mocked Knowledge"
        }
        Mock -ModuleName PSDify -CommandName Get-DifyMember {
            @([PSCustomObject]@{ Id = "22222222-2222-2222-2222-222222222222"; Email = "member@example.com" })
        }
        Mock -ModuleName PSDify -CommandName Get-DifyApp {
            @([PSCustomObject]@{ Id = "33333333-3333-3333-3333-333333333333"; Name = "Mocked App" })
        }
    }

    It "should convert queries of Dify 1.10.x or earlier" {
        Mock -ModuleName PSDify -CommandName Invoke-DifyRestMethod {
            [PSCustomObject]@{
                data     = @(
                    [PSCustomObject]@{
                        id              = "44444444-4444-4444-4444-444444444444"
                        content         = "Old query from app"
                        source          = "app"
                        source_app_id   = "33333333-3333-3333-3333-333333333333"
                        created_by_role = "end_user"
                        created_by      = "55555555-5555-5555-5555-555555555555"
                        created_at      = 1700000100
                    }
                    [PSCustomObject]@{
                        id              = "66666666-6666-6666-6666-666666666666"
                        content         = "Old query from retrieval test"
                        source          = "hit_testing"
                        source_app_id   = $null
                        created_by_role = "account"
                        created_by      = "22222222-2222-2222-2222-222222222222"
                        created_at      = 1700000000
                    }
                )
                has_more = $false
                limit    = 20
                total    = 2
                page     = 1
            }
        }
        $Queries = @($Knowledge | Get-DifyKnowledgeQuery)
        $Queries | Should -HaveCount 2

        $Queries[0].Content | Should -Be "Old query from app"
        @($Queries[0].Queries) | Should -HaveCount 1
        $Queries[0].Queries[0].ContentType | Should -Be "text_query"
        $Queries[0].Queries[0].Content | Should -Be "Old query from app"
        $Queries[0].AppName | Should -Be "Mocked App"
        $Queries[0].User | Should -Be "55555555-5555-5555-5555-555555555555"

        $Queries[1].Content | Should -Be "Old query from retrieval test"
        $Queries[1].AppId | Should -BeNullOrEmpty
        $Queries[1].User | Should -Be "member@example.com"

        Should -Invoke -ModuleName PSDify -CommandName Get-DifyApp -Times 1 -Exactly
    }

    It "should convert queries with an image of Dify 1.11.0 or later" {
        Mock -ModuleName PSDify -CommandName Invoke-DifyRestMethod {
            [PSCustomObject]@{
                data     = @(
                    [PSCustomObject]@{
                        id              = "77777777-7777-7777-7777-777777777777"
                        queries         = @(
                            [PSCustomObject]@{ content_type = "text_query"; content = "What is this?"; file_info = $null }
                            [PSCustomObject]@{
                                content_type = "image_query"
                                content      = "88888888-8888-8888-8888-888888888888"
                                file_info    = [PSCustomObject]@{ id = "88888888-8888-8888-8888-888888888888"; name = "photo.png" }
                            }
                            [PSCustomObject]@{ content_type = "image_query"; content = "99999999-9999-9999-9999-999999999999"; file_info = $null }
                        )
                        source          = "hit_testing"
                        source_app_id   = $null
                        created_by_role = "account"
                        created_by      = "22222222-2222-2222-2222-222222222222"
                        created_at      = 1700000000
                    }
                )
                has_more = $false
                limit    = 20
                total    = 1
                page     = 1
            }
        }
        $Query = $Knowledge | Get-DifyKnowledgeQuery
        $Query.Content | Should -Be "What is this? [image: photo.png] [image]"
        @($Query.Queries) | Should -HaveCount 3
        $Query.Queries.ContentType | Should -Be @("text_query", "image_query", "image_query")
        $Query.Queries[1].FileInfo.name | Should -Be "photo.png"

        # apps are not read when no query is from apps
        Should -Invoke -ModuleName PSDify -CommandName Get-DifyApp -Times 0 -Exactly
    }

    It "should stop reading pages once enough queries are collected" {
        # an endless list of queries, one second older one by one
        Mock -ModuleName PSDify -CommandName Invoke-DifyRestMethod {
            $Page = $Query.page
            $PageSize = $Query.limit
            [PSCustomObject]@{
                data     = @(1..$PageSize | ForEach-Object {
                        $Index = ($Page - 1) * $PageSize + $_
                        [PSCustomObject]@{
                            id              = "query-$Index"
                            queries         = @([PSCustomObject]@{ content_type = "text_query"; content = "Query $Index"; file_info = $null })
                            source          = "hit_testing"
                            source_app_id   = $null
                            created_by_role = "account"
                            created_by      = "22222222-2222-2222-2222-222222222222"
                            created_at      = 1700000000 - $Index
                        }
                    })
                has_more = $true
                limit    = $PageSize
                total    = 100000
                page     = $Page
            }
        }

        # the page size follows the limit
        $Queries = @($Knowledge | Get-DifyKnowledgeQuery -Limit 30)
        $Queries | Should -HaveCount 30
        $Queries[-1].Id | Should -Be "query-30"
        Should -Invoke -ModuleName PSDify -CommandName Invoke-DifyRestMethod -Times 1 -Exactly -Scope It

        # the page size is up to 100, and reading stops at the first query older than Since
        $Since = Convert-UnixTimeToLocalDateTime -UnixTime (1700000000 - 250)
        $Queries = @($Knowledge | Get-DifyKnowledgeQuery -Limit 1000 -Since $Since)
        $Queries | Should -HaveCount 250
        $Queries[-1].Id | Should -Be "query-250"
        Should -Invoke -ModuleName PSDify -CommandName Invoke-DifyRestMethod -Times 4 -Exactly -Scope It
    }
}
