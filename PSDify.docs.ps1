# Generate the help in English regardless of the language of the system,
# since the help of PowerShell itself, such as the position of parameters, is localized
$OriginalUICulture = [System.Globalization.CultureInfo]::CurrentUICulture
[System.Globalization.CultureInfo]::CurrentUICulture = "en-US"
try {
    # Remove the external help before loading the module, so that platyPS reads the parameters from the code.
    # Otherwise Get-Help returns them from the external help generated last time, and changes in the code,
    # such as positions and accepted values, are never reflected. The descriptions are kept in the markdown files,
    # and the external help is generated again from them below.
    Remove-Item -Path .\PSDify-help.xml -ErrorAction SilentlyContinue
    Import-Module -Name .\PSDify.psd1 -Force
    $OutputFolder = "Docs/docs/cmdlets"

    function Remove-Notes {
        param(
            [Parameter(Mandatory)]
            [string]
            $Path
        )
        $Content = Get-Content -Path $Path -Raw

        $Content = $Content -replace '!!! warning\r\n\r\n    This help was primarily created by a generative AI. It may contain partially inaccurate expressions.\r\n\r\n', ''
        $Content | Out-File -Encoding utf8 -FilePath $Path
    }
    Get-ChildItem -Path $OutputFolder -Filter "*.md" | ForEach-Object {
        Remove-Notes -Path $_.FullName
    }

    # Create new markdown help files
    # $parameters = @{
    #     Module                = "PSDify"
    #     OutputFolder          = $OutputFolder
    #     AlphabeticParamsOrder = $true
    #     ExcludeDontShow       = $true
    #     Encoding              = [System.Text.Encoding]::UTF8
    # }
    # New-MarkdownHelp @parameters

    # Update markdown help files
    $Parameters = @{
        Path                  = $OutputFolder
        AlphabeticParamsOrder = $true
        UpdateInputOutput     = $true
        ExcludeDontShow       = $true
        Encoding              = [System.Text.Encoding]::UTF8
        Force                 = $true
    }
    Update-MarkdownHelpModule @Parameters

    # Remove "-ProgressAction": https://github.com/PowerShell/platyPS/issues/595#issuecomment-1850775410
    function Remove-CommonParameterFromMarkdown {
        param(
            [Parameter(Mandatory)]
            [string[]]
            $Path,

            [Parameter(Mandatory = $false)]
            [string[]]
            $ParameterName = @('ProgressAction')
        )
        $ErrorActionPreference = 'Stop'
        foreach ($p in $Path) {
            $content = (Get-Content -Path $p -Raw).TrimEnd()
            $updateFile = $false
            foreach ($param in $ParameterName) {
                if (-not ($Param.StartsWith('-'))) {
                    $param = "-$($param)"
                }
                # Remove the parameter block
                $pattern = "(?m)^### $param\r?\n[\S\s]*?(?=#{2,3}?)"
                $newContent = $content -replace $pattern, ''
                # Remove the parameter from the syntax block
                $pattern = " \[$param\s?.*?]"
                $newContent = $newContent -replace $pattern, ''
                if ($null -ne (Compare-Object -ReferenceObject $content -DifferenceObject $newContent)) {
                    Write-Verbose "Added $param to $p"
                    # Update file content
                    $content = $newContent
                    $updateFile = $true
                }
            }
            # Save file if content has changed
            if ($updateFile) {
                $newContent | Out-File -Encoding utf8 -FilePath $p
                Write-Verbose "Updated file: $p"
            }
        }
        return
    }
    function Add-MissingCommonParameterToMarkdown {
        param(
            [Parameter(Mandatory)]
            [string[]]
            $Path,

            [Parameter(Mandatory = $false)]
            [string[]]
            $ParameterName = @('ProgressAction')
        )
        $ErrorActionPreference = 'Stop'
        foreach ($p in $Path) {
            $content = (Get-Content -Path $p -Raw).TrimEnd()
            $updateFile = $false
            foreach ($NewParameter in $ParameterName) {
                if (-not ($NewParameter.StartsWith('-'))) {
                    $NewParameter = "-$($NewParameter)"
                }
                $pattern = '(?m)^This cmdlet supports the common parameters:(.+?)\.'
                $replacement = {
                    $Params = $_.Groups[1].Captures[0].ToString() -split ' '
                    $CommonParameters = @()
                    foreach ($CommonParameter in $Params) {
                        if ($CommonParameter.StartsWith('-')) {
                            if ($CommonParameter.EndsWith(',')) {
                                $CleanParam = $CommonParameter.Substring(0, $CommonParameter.Length -1)
                            } elseif ($p.EndsWith('.')) {
                                $CleanParam = $CommonParameter.Substring(0, $CommonParameter.Length -1)
                            } else{
                                $CleanParam = $CommonParameter
                            }
                            $CommonParameters += $CleanParam
                        }
                    }
                    if ($NewParameter -notin $CommonParameters) {
                        $CommonParameters += $NewParameter
                    }
                    $CommonParameters = ($CommonParameters | Sort-Object)
                    $CommonParameters[-1] = "and $($CommonParameters[-1])."
                    return "This cmdlet supports the common parameters: " + (($CommonParameters) -join ', ')
                }
                $newContent = $content -replace $pattern, $replacement
                if ($null -ne (Compare-Object -ReferenceObject $content -DifferenceObject $newContent)) {
                    Write-Verbose "Added $NewParameter to $p"
                    $updateFile = $true
                    $content = $newContent
                }
            }
            # Save file if content has changed
            if ($updateFile) {
                $newContent | Out-File -Encoding utf8 -FilePath $p
                Write-Verbose "Updated file: $p"
            }
        }
        return
    }
    function Repair-PlatyPSMarkdown {
        param(
            [Parameter(Mandatory)]
            [string[]]
            $Path,

            [Parameter()]
            [string[]]
            $ParameterName = @('ProgressAction')
        )
        $ErrorActionPreference = 'Stop'
        $Parameters = @{
            Path = $Path
            ParameterName = $ParameterName
        }
        $null = Remove-CommonParameterFromMarkdown @Parameters
        $null = Add-MissingCommonParameterToMarkdown @Parameters
        return
    }
    Get-ChildItem -Path $OutputFolder -Filter "*.md" | ForEach-Object {
        Repair-PlatyPSMarkdown -Path $_.FullName
    }

    # Create new external help file
    New-ExternalHelp -Path $OutputFolder -OutputPath . -Force

    # Repair lint errors
    function Repair-MinorImprovements {
        param(
            [Parameter(Mandatory)]
            [string]
            $Path
        )
        $Content = Get-Content -Path $Path -Raw

        # Correct lint errors
        $Content = $Content -replace '(## SYNTAX\r\n\r\n```)', '$1powershell'
        $Content = $Content -replace '### (.+)\r\n```', ('### $1' + "`r`n`r`n" + '```powershell')
        $LineBreaksBefore = @('## OUTPUTS', '## NOTES')
        foreach ($Before in $LineBreaksBefore) {
            $Content = $Content -replace "$($Before)", "`r`n$($Before)"
            # types without descriptions already have a blank line after them
            $Content = $Content -replace "(\r\n){3,}$($Before)", "`r`n`r`n$($Before)"
        }
        $LineBreaksAfter = @('### CommonParameters')
        foreach ($After in $LineBreaksAfter) {
            $Content = $Content -replace "$($After)", "$($After)`r`n"
        }
        $Content = $Content -replace '## RELATED LINKS([\r\n])+', "## RELATED LINKS"

        # Add notes
        $Content = $Content -replace '## SYNOPSIS', "!!! warning`r`n`r`n    This help was primarily created by a generative AI. It may contain partially inaccurate expressions.`r`n`r`n## SYNOPSIS"
        $Content | Out-File -Encoding utf8 -FilePath $Path
    }
    Get-ChildItem -Path $OutputFolder -Filter "*.md" | ForEach-Object {
        Repair-MinorImprovements -Path $_.FullName
    }

    # Update index.md for MkDocs
    $IndexFile = "Docs/docs/index.md"
    $ReadmeFile = "README.md"
    $Content = Get-Content -Path $ReadmeFile
    # Remove the documentation badge, which would link to the documentation site itself
    $Content = $Content | Where-Object { $_ -notmatch '^\[!\[Documentation\]' }
    $Content = $Content -replace '> \[!WARNING\]', '!!! warning'
    $Content = $Content -replace '> \[!NOTE\]', '!!! note'
    $Content = $Content -replace '> \[!TIP\]', '!!! tip'
    $Content = $Content -replace '> \[!IMPORTANT\]', '!!! info'
    $Content = $Content -replace '> \[!CAUTION\]', '!!! danger'
    $Content = $Content -replace '^>$', ''
    $Content = $Content -replace '^> ', '    '
    # Convert absolute links to the documentation site into relative links, e.g.
    # https://kurokobo.github.io/psdify/extension/helper/ -> extension/helper.md
    $Content = $Content -replace '\]\(https://kurokobo\.github\.io/psdify/?\)', '](index.md)'
    $Content = $Content -replace '\]\(https://kurokobo\.github\.io/psdify/([^)#]+?)/?(#[^)]*)?\)', '](${1}.md${2})'
    $Content | Out-File -Encoding utf8 -FilePath $IndexFile
}
finally {
    [System.Globalization.CultureInfo]::CurrentUICulture = $OriginalUICulture
}
