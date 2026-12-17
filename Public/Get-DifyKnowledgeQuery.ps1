function Get-DifyKnowledgeQuery {
    [CmdletBinding()]
    param(
        [Parameter(ValueFromPipeline = $true)]
        [PSCustomObject[]] $Knowledge = @(),
        [ValidateRange(1, [Int]::MaxValue)]
        [Int] $Limit = 20,
        [Nullable[DateTime]] $Since = $null,
        [Nullable[DateTime]] $Until = $null,
        [ValidateSet("app", "hit_testing")]
        [String] $Source = ""
    )

    begin {
        $Knowledges = @()
    }

    process {
        foreach ($KnowledgeObject in $Knowledge) {
            $Knowledges += $KnowledgeObject
        }
    }

    end {
        if (-not $Knowledges) {
            $Knowledges = Get-DifyKnowledge
        }
        $Members = Get-DifyMember
        $Apps = $null

        $PageSize = [Math]::Min([Math]::Max($Limit, 20), 100)
        $AllQueries = @()
        foreach ($KnowledgeObject in $Knowledges) {
            $Endpoint = Join-Url -Segments @($env:PSDIFY_URL, "/console/api/datasets", $KnowledgeObject.Id, "/queries")
            $Query = @{
                "page"  = 1
                "limit" = $PageSize
            }
            $Queries = New-Object System.Collections.Generic.List[PSCustomObject]
            $Ids = New-Object System.Collections.Generic.HashSet[String]
            $Done = $false
            $HasMore = $true

            # Dify returns the queries only from the newest, so reading stops once enough queries are collected
            # or a query older than Since appears
            while ($HasMore -and -not $Done) {
                try {
                    $Response = Invoke-DifyRestMethod -Uri $Endpoint -Method "GET" -Query $Query -SessionOrToken $script:PSDIFY_CONSOLE_AUTH
                }
                catch {
                    throw "Failed to obtain queries of knowledge: $_"
                }
                $Data = @($Response.data)

                foreach ($Item in $Data) {
                    # pages may shift while reading when new queries are recorded, so skip queries that are already read
                    if (-not $Ids.Add([String] $Item.id)) {
                        continue
                    }
                    $CreatedAt = Convert-UnixTimeToLocalDateTime($Item.created_at)
                    if ($Since -and $CreatedAt -lt $Since) {
                        $Done = $true
                        break
                    }
                    if ($Until -and $CreatedAt -gt $Until) {
                        continue
                    }
                    if ($Source -and $Item.source -ne $Source) {
                        continue
                    }

                    if ($Item.PSObject.Properties.Name -contains "queries") {
                        # Dify 1.11.0 or later returns the list of queries, which may contain images
                        $Contents = @($Item.queries | ForEach-Object {
                                [PSCustomObject]@{
                                    ContentType = $_.content_type
                                    Content     = $_.content
                                    FileInfo    = $_.file_info
                                }
                            })
                    }
                    else {
                        # older versions return only the text
                        $Contents = @([PSCustomObject]@{
                                ContentType = "text_query"
                                Content     = $Item.content
                                FileInfo    = $null
                            })
                    }
                    $Text = ($Contents | ForEach-Object {
                            if ($_.ContentType -eq "image_query") {
                                if ($_.FileInfo) {
                                    "[image: $($_.FileInfo.name)]"
                                }
                                else {
                                    "[image]"
                                }
                            }
                            else {
                                $_.Content
                            }
                        }) -join " "

                    $AppName = $null
                    if ($Item.source_app_id) {
                        if ($null -eq $Apps) {
                            # apps are read only when needed, and may not be readable for some roles
                            try {
                                $Apps = @(Get-DifyApp)
                            }
                            catch {
                                Write-Verbose "Failed to obtain apps to resolve app names: $_"
                                $Apps = @()
                            }
                        }
                        $AppName = ($Apps | Where-Object { $_.Id -eq $Item.source_app_id } | Select-Object -First 1).Name
                    }

                    $User = $Item.created_by
                    if ($Item.created_by_role -eq "account") {
                        $Email = ($Members | Where-Object { $_.Id -eq $Item.created_by } | Select-Object -First 1).Email
                        if ($Email) {
                            $User = $Email
                        }
                    }

                    $Queries.Add([PSCustomObject]@{
                            KnowledgeId   = $KnowledgeObject.Id
                            KnowledgeName = $KnowledgeObject.Name
                            Id            = $Item.id
                            Source        = $Item.source
                            AppId         = $Item.source_app_id
                            AppName       = $AppName
                            Content       = $Text
                            Queries       = $Contents
                            UserRole      = $Item.created_by_role
                            User          = $User
                            CreatedAt     = $CreatedAt
                            Raw           = $Item
                        })
                    if ($Queries.Count -ge $Limit) {
                        $Done = $true
                        break
                    }
                }

                $HasMore = $Response.has_more -and $Data.Count -gt 0
                $Query.page++
            }

            $AllQueries += $Queries.ToArray()
        }

        # sort the queries of all knowledge together, so that the order does not depend on the order of the knowledge
        $AllQueries | Sort-Object -Property CreatedAt -Descending
    }
}
