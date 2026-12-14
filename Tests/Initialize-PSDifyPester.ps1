# define variables for paths
$env:PSDIFY_TEST_ROOT_MODULE = Split-Path -Path $PSScriptRoot
$env:PSDIFY_TEST_ROOT_TESTS = Join-Path -Path $env:PSDIFY_TEST_ROOT_MODULE -ChildPath "Tests"
$env:PSDIFY_TEST_ROOT_HELPER = Join-Path -Path $env:PSDIFY_TEST_ROOT_TESTS -ChildPath "Helper"
$env:PSDIFY_TEST_ROOT_ASSETS = Join-Path -Path $env:PSDIFY_TEST_ROOT_TESTS -ChildPath "Assets"
$env:PSDIFY_TEST_ROOT_TEMP = Join-Path -Path $env:PSDIFY_TEST_ROOT_TESTS -ChildPath "Temp"

# load environment variables
. (Join-Path -Path $env:PSDIFY_TEST_ROOT_TESTS -ChildPath ".env.ps1")

# define the Dify instance for this test process
# Tests/Invoke-PSDifyPester.ps1 sets PSDIFY_TEST_INSTANCE_SLOT to run multiple instances in parallel.
# Slot 0 is the default instance. Each slot uses its own directory, compose project, and host ports.
$InstanceSlot = 0
if ($env:PSDIFY_TEST_INSTANCE_SLOT) {
    $InstanceSlot = [Int] $env:PSDIFY_TEST_INSTANCE_SLOT
}
$env:PSDIFY_TEST_PORT_OFFSET = 10000 * $InstanceSlot
$env:PSDIFY_TEST_ROOT_DIFY = Join-Path -Path $env:PSDIFY_TEST_ROOT_ASSETS -ChildPath "Dify-$($InstanceSlot)"
$env:PSDIFY_TEST_COMPOSE_PROJECT = "psdify-$($InstanceSlot)"
if ($InstanceSlot -eq 0) {
    $env:PSDIFY_TEST_INSTANCE_URL = "http://host.docker.internal/"
}
else {
    $env:PSDIFY_TEST_INSTANCE_URL = "http://host.docker.internal:$(80 + [Int] $env:PSDIFY_TEST_PORT_OFFSET)/"
}
$env:PSDIFY_TEST_MAIL_URL = "http://host.docker.internal:$(8025 + [Int] $env:PSDIFY_TEST_PORT_OFFSET)/"

# place the Dify instance in WSL instead of Tests/Assets, see Tests/Helper/Invoke-DifyInstanceHost.ps1
if ($env:PSDIFY_TEST_WSL_DISTRO) {
    if (-not $env:PSDIFY_TEST_WSL_ROOT) {
        $env:PSDIFY_TEST_WSL_ROOT = "/root/psdify-test"
    }
    $env:PSDIFY_TEST_ROOT_DIFY = "$($env:PSDIFY_TEST_WSL_ROOT.TrimEnd('/'))/$(Split-Path -Path $env:PSDIFY_TEST_ROOT_DIFY -Leaf)"
}

# handle overrides
if ($env:PSDIFY_TEST_OVERRIDE_MODE) {
    $env:PSDIFY_TEST_MODE = $env:PSDIFY_TEST_OVERRIDE_MODE
}
if ($env:PSDIFY_TEST_OVERRIDE_VERSION) {
    $env:PSDIFY_TEST_VERSION = $env:PSDIFY_TEST_OVERRIDE_VERSION
}
if ($env:PSDIFY_TEST_OVERRIDE_ACCESS_TOKEN) {
    $env:PSDIFY_TEST_ACCESS_TOKEN = $env:PSDIFY_TEST_OVERRIDE_ACCESS_TOKEN
}
if ($env:PSDIFY_TEST_OVERRIDE_CSRF_TOKEN) {
    $env:PSDIFY_TEST_CSRF_TOKEN = $env:PSDIFY_TEST_OVERRIDE_CSRF_TOKEN
}
if ($env:PSDIFY_TEST_OVERRIDE_OVERRIDE_FILE) {
    $env:PSDIFY_TEST_OVERRIDE_FILE = $env:PSDIFY_TEST_OVERRIDE_OVERRIDE_FILE
}
if ($env:PSDIFY_TEST_OVERRIDE_ENV_FILE) {
    $env:PSDIFY_TEST_ENV_FILE = $env:PSDIFY_TEST_OVERRIDE_ENV_FILE
}

# validate and configure test mode
switch ($env:PSDIFY_TEST_MODE) {
    "community" {
        if (-not $env:PSDIFY_TEST_VERSION) {
            throw "PSDIFY_TEST_VERSION is required for community mode"
        }
        if (@("main") -contains $env:PSDIFY_TEST_VERSION) {
            $env:PSDIFY_TEST_ALLOW_VERSION_TEST = $null
        }
        else {
            $env:PSDIFY_TEST_ALLOW_VERSION_TEST = "true"
        }
    }
    "cloud" {
        if (-not $env:PSDIFY_TEST_EMAIL -and -not $env:PSDIFY_TEST_OVERRIDE_EMAIL) {
            throw "PSDIFY_TEST_EMAIL is required for cloud mode"
        }
        if (-not $env:PSDIFY_TEST_ACCESS_TOKEN) {
            throw "PSDIFY_TEST_ACCESS_TOKEN is required for cloud mode"
        }
        if (-not $env:PSDIFY_TEST_CSRF_TOKEN) {
            throw "PSDIFY_TEST_CSRF_TOKEN is required for cloud mode"
        }
    }
    default {
        throw "PSDIFY_TEST_MODE must be either community or cloud"
    }
}
if (-not $env:PSDIFY_TEST_OPENAI_KEY) {
    throw "PSDIFY_TEST_OPENAI_KEY is required"
}

# exit if this script is called before discovery
if ($PesterPhase -eq "BeforeDiscovery") {
    return
}

# define variables for testing
if ($env:PSDIFY_TEST_MODE -eq "community") {
    $DefaultServer = $env:PSDIFY_TEST_INSTANCE_URL
    $DefaultAPIServer = $env:PSDIFY_TEST_INSTANCE_URL
    $DefaultAuthMethod = "Password"
    $DefaultEmail = "dify@example.com"
    $DefaultName = "Dify"
    $DefaultPlainPassword = "difyai123456"
    $DefaultPassword = $DefaultPlainPassword | ConvertTo-SecureString -AsPlainText -Force
    $DefaultPlainInitPassword = "difyai123456"
    $DefaultInitPassword = $DefaultPlainInitPassword | ConvertTo-SecureString -AsPlainText -Force
    $DefaultMailServer = $env:PSDIFY_TEST_MAIL_URL
}
else {
    $DefaultServer = "https://cloud.dify.ai/"
    $DefaultAPIServer = "https://api.dify.ai/"
    $DefaultAuthMethod = "AccessToken"
    $DefaultEmail = $env:PSDIFY_TEST_EMAIL
    $DefaultAccessToken = $env:PSDIFY_TEST_ACCESS_TOKEN | ConvertTo-SecureString -AsPlainText -Force
    $DefaultCSRFToken = $env:PSDIFY_TEST_CSRF_TOKEN | ConvertTo-SecureString -AsPlainText -Force
}

# handle overrides
if ($env:PSDIFY_TEST_OVERRIDE_SERVER) {
    $DefaultServer = $env:PSDIFY_TEST_OVERRIDE_SERVER
}
if ($env:PSDIFY_TEST_OVERRIDE_API_SERVER) {
    $DefaultAPIServer = $env:PSDIFY_TEST_OVERRIDE_API_SERVER
}
if ($env:PSDIFY_TEST_OVERRIDE_EMAIL) {
    $DefaultEmail = $env:PSDIFY_TEST_OVERRIDE_EMAIL
}

# import modules and helper scripts
Get-Module -Name PSDify -ListAvailable | Uninstall-Module -Force -Confirm:$false
Import-Module (Join-Path -Path $env:PSDIFY_TEST_ROOT_MODULE -ChildPath "PSDify.psd1") -Force
Get-ChildItem -Path (Join-Path -Path $env:PSDIFY_TEST_ROOT_MODULE -ChildPath "Private") -Filter "*.ps1" | ForEach-Object {
    . $_.FullName
}
Get-ChildItem -Path $env:PSDIFY_TEST_ROOT_HELPER -Filter "*.ps1" | ForEach-Object {
    . $_.FullName
}

# retry requests rejected by the knowledge base rate limit of Dify Cloud
if ($env:PSDIFY_TEST_MODE -eq "cloud") {
    Enable-DifyRateLimitRetry
}

# if the environment seems to be already connected to different server, disconnect
if ($env:PSDIFY_URL -and $script:PSDIFY_CONSOLE_AUTH -and ($env:PSDIFY_URL -ne $DefaultServer)) {
    Disconnect-Dify -Force
}

# show configuration for tests
Write-Host "Running tests for:" -ForegroundColor Green
Write-Host " PowerShell : $($PSVersionTable.PSVersion)" -ForegroundColor Cyan
Write-Host " Mode       : $env:PSDIFY_TEST_MODE" -ForegroundColor Cyan
Write-Host " Server     : $DefaultServer" -ForegroundColor Cyan
if ($env:PSDIFY_TEST_MODE -eq "community") {
    Write-Host " Version    : $env:PSDIFY_TEST_VERSION" -ForegroundColor Cyan
}

function Connect-DifyTest {
    if ($env:PSDIFY_TEST_MODE -eq "cloud") {
        Connect-Dify -Server $DefaultServer -AuthMethod "AccessToken" -AccessToken $DefaultAccessToken -CSRFToken $DefaultCSRFToken
    }
    else {
        Connect-Dify -Server $DefaultServer -Email $DefaultEmail -Password $DefaultPassword -AuthMethod $DefaultAuthMethod
    }
}
