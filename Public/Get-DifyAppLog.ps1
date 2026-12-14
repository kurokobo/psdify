function Get-DifyAppLog {
    [CmdletBinding()]
    param(
        [Parameter(ValueFromPipeline = $true)]
        [PSCustomObject[]] $App = @(),
        [ValidateRange(1, [Int]::MaxValue)]
        [Int] $Limit = 20,
        [Nullable[DateTime]] $Since = $null,
        [Nullable[DateTime]] $Until = $null,
        [String] $Keyword = "",
        [ValidateSet("UpdatedAt", "CreatedAt")]
        [String] $SortBy = "UpdatedAt",
        [ValidateSet("Desc", "Asc")]
        [String] $Order = "Desc",
        [Switch] $IncludePreview
    )

    begin {
        $Apps = @()
    }

    process {
        foreach ($AppObject in $App) {
            $Apps += $AppObject
        }
    }

    end {
        if (-not $Apps) {
            $Apps = Get-DifyApp
        }
        $Members = Get-DifyMember

        $KeywordWarned = $false
        $AllLogs = @()
        foreach ($AppObject in $Apps) {
            $Kinds = @()
            switch ($AppObject.Mode) {
                { $_ -in @("chat", "agent-chat") } {
                    # preview conversations are listed together with others
                    $Kinds += "chat-conversations"
                }
                "advanced-chat" {
                    $Kinds += "chat-conversations"
                    if ($IncludePreview) {
                        $Kinds += "advanced-chat/workflow-runs"
                    }
                }
                "completion" {
                    $Kinds += "completion-conversations"
                }
                "workflow" {
                    $Kinds += "workflow-app-logs"
                    if ($IncludePreview) {
                        $Kinds += "workflow-runs"
                    }
                }
                default {
                    Write-Verbose "Skipping the app $($AppObject.Name) since logs of the mode $($AppObject.Mode) are not supported"
                }
            }

            $Logs = @()
            foreach ($Kind in $Kinds) {
                if ($Keyword -and $Kind -like "*workflow-runs" -and -not $KeywordWarned) {
                    Write-Warning "Keyword is not applied to preview runs of workflow and advanced-chat apps."
                    $KeywordWarned = $true
                }
                $Logs += Get-DifyAppLogFromSource -App $AppObject -Kind $Kind -Limit $Limit -SortBy $SortBy -Order $Order -Since $Since -Until $Until -Keyword $Keyword -Members $Members
            }

            # the limit applies to each app, after merging the logs from all endpoints of the app
            $AllLogs += $Logs | Sort-Object -Property $SortBy -Descending:($Order -eq "Desc") | Select-Object -First $Limit
        }

        # sort the logs of all apps together, so that the order does not depend on the order of the apps
        $AllLogs | Sort-Object -Property $SortBy -Descending:($Order -eq "Desc")
    }
}
