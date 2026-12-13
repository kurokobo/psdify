function Clear-DifyTestConnection {
    Write-Host "Removing environment variables." -ForegroundColor Magenta
    $script:PSDIFY_CONSOLE_AUTH = $null

    $env:PSDIFY_URL = $null
    $env:PSDIFY_VERSION = $null
    $env:PSDIFY_PLUGIN_SUPPORT = $null

    $env:PSDIFY_AUTH_METHOD = $null
    $env:PSDIFY_EMAIL = $null
    $env:PSDIFY_INIT_PASSWORD = $null
    $env:PSDIFY_PASSWORD = $null
}
