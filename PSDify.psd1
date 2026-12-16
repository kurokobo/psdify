@{
    RootModule           = 'PSDify.psm1'
    ModuleVersion        = '0.15.0'
    CompatiblePSEditions = @('Core', 'Desktop')
    GUID                 = 'b791c4c0-ed46-4561-8713-5d4242e6bac7'
    Author               = 'kurokobo'
    CompanyName          = ''
    Copyright            = '(c) 2025 kurokobo.'

    Description          = 'PowerShell module for Dify.'
    PowerShellVersion    = '5.1'

    FunctionsToExport    = @(  
        'Wait-Dify',
        'Initialize-Dify',

        'Connect-Dify',
        'Disconnect-Dify',
        'Request-DifyEmailLoginCode',

        'Get-DifyMember',
        'New-DifyMember',
        'Set-DifyMemberRole',
        'Remove-DifyMember',

        'Get-DifyWorkspace',
        'Get-DifyCurrentWorkspace',
        'Set-DifyCurrentWorkspace',

        'Find-DifyPlugin',
        'Find-DifyPluginVersionHistory',
        'Get-DifyPlugin',
        'Install-DifyPlugin',
        'Uninstall-DifyPlugin',
        'Get-DifyPluginInstallationStatus',

        'Set-DifyPluginPermission',
        'Get-DifyPluginPermission',

        'Get-DifyModelProviderCredential',

        'Get-DifyModel',
        'New-DifyModel',
        'Remove-DifyModel',

        'Get-DifySystemModel',
        'Set-DifySystemModel',

        'Get-DifyToolProviderCredential',
        'New-DifyToolProviderCredential',
        'Remove-DifyToolProviderCredential',

        'Get-DifyKnowledge',
        'New-DifyKnowledge',
        'Remove-DifyKnowledge',
        'Get-DifyKnowledgeQuery',

        'Get-DifyDocument',
        'Add-DifyDocument',
        'Remove-DifyDocument',
        'Get-DifyDocumentIndexingStatus',

        'Get-DifyApp',
        'Remove-DifyApp',
        'Import-DifyApp',
        'Export-DifyApp',
        'Get-DifyDSLContent',
        'Set-DifyDSLContent',
        'Get-DifyAppAPIKey',
        'New-DifyAppAPIKey',
        'Remove-DifyAppAPIKey',

        'Set-DifyAppSite',        'Set-DifyAppAPI',
        'Set-DifyApp',

        'Get-DifyAppTrace',
        'Get-DifyAppTraceConfig',
        'Set-DifyAppTrace',
        'New-DifyAppTraceConfig',
        'Set-DifyAppTraceConfig',
        'Remove-DifyAppTraceConfig',

        'Get-DifyAppLog',
        'Get-DifyAppMessage',
        'Get-DifyAppWorkflowRun',

        'Send-DifyChatMessage',

        'Get-DifyTag',
        'Get-DifyAppTag',
        'Get-DifyKnowledgeTag',

        'Get-DifyVersion',
        'Get-DifyProfile',

        'New-TemporaryFileForBinaryUpload',
        'Join-Url',
        'Add-DifyFile',
        'Invoke-DifyRestMethod',

        'Get-PSDifyConsoleAuth',
        'Set-PSDifyConfiguration'
    )
    CmdletsToExport      = @()
    AliasesToExport      = @()

    PrivateData          = @{
        PSData = @{
            Tags         = @('Dify')
            LicenseUri   = 'https://github.com/kurokobo/psdify/blob/main/LICENSE'
            ProjectUri   = 'https://github.com/kurokobo/psdify'
            ReleaseNotes = 'https://github.com/kurokobo/psdify/releases'
        }
    }
}
