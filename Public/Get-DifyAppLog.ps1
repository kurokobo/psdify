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
                $Logs += Get-DifyAppLogFromSource -App $AppObject -Kind $Kind -Limit $Limit -Since $Since -Until $Until -Keyword $Keyword -Members $Members
            }

            $Logs | Sort-Object -Property UpdatedAt -Descending | Select-Object -First $Limit
        }
    }
}
