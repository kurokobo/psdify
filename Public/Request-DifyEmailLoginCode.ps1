function Request-DifyEmailLoginCode {
    [CmdletBinding()]
    param (
        [String] $Server = "",
        [String] $Email = ""
    )

    # Validate parameter: Server
    if (-not $Server -and $env:PSDIFY_URL) {
        $Server = $env:PSDIFY_URL
    }
    if (-not $Server) {
        $Server = "https://cloud.dify.ai"
    }

    # Validate parameter: Email
    if (-not $Email -and $env:PSDIFY_EMAIL) {
        $Email = $env:PSDIFY_EMAIL
    }
    if (-not $Email) {
        throw "Email is required for code authentication"
    }

    # Request the code to Dify
    $Endpoint = Join-Url -Segments @($Server, "/console/api/email-code-login")
    $Method = "POST"
    $Body = @{
        "email"    = $Email
        "language" = "en-US"
    } | ConvertTo-Json
    try {
        $Response = Invoke-DifyRestMethod -Uri $Endpoint -Method $Method -Body $Body
    }
    catch {
        if ($_ -match "turnstile_verification_failed") {
            throw "Email code login is not supported on $($Server) because Cloudflare Turnstile verification is required. Use -AuthMethod AccessToken instead."
        }
        throw "Failed to request the code to Dify on $($Server): $_"
    }

    if (-not $Response.result -or $Response.result -ne "success" -or -not $Response.data) {
        throw "Unexpected response while requesting the code: $($Response | ConvertTo-Json -Depth 100 -Compress)"
    }

    return [PSCustomObject]@{
        "Server" = $Server
        "Email"  = $Email
        "Token"  = $Response.data
    }
}
