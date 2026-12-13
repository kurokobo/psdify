function New-DifyInstance {
    param (
        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [String] $Path,

        [String] $Version,
        [String] $EnvFile
    )

    if ($env:PSDIFY_TEST_MODE -eq "cloud") {
        return
    }

    # The instance is placed in WSL if PSDIFY_TEST_WSL_DISTRO is set, see Tests/Helper/Invoke-DifyInstanceHost.ps1
    Assert-DifyInstancePath -Path $Path
    $DockerPath = Join-DifyInstancePath -Path $Path -ChildPath "docker"

    Write-Host "Cloning Dify repository to $($Path)." -ForegroundColor Magenta
    if (Test-DifyInstanceOnWsl) {
        Invoke-DifyWslShell -Script "git clone --quiet --depth=1 -b '$($Version)' https://github.com/langgenius/dify.git '$($Path)'" -Check
    }
    else {
        git clone --quiet --depth=1 -b $Version https://github.com/langgenius/dify.git $Path
    }

    if ($env:PSDIFY_TEST_OVERRIDE_FILE -and $env:PSDIFY_TEST_OVERRIDE_FILE -ne "none") {
        $OverrideFile = Join-Path -Path $env:PSDIFY_TEST_ROOT_ASSETS -ChildPath $env:PSDIFY_TEST_OVERRIDE_FILE
        $OverrideDestination = Join-DifyInstancePath -Path $DockerPath -ChildPath "docker-compose.override.yaml"
        if (Test-DifyInstanceOnWsl) {
            Invoke-DifyWslShell -Script "cp '$(ConvertTo-DifyWslPath -Path $OverrideFile)' '$($OverrideDestination)'" -Check
        }
        else {
            Copy-Item -Path $OverrideFile -Destination $OverrideDestination -Force
        }
    }

    $EnvExample = Join-DifyInstancePath -Path $DockerPath -ChildPath ".env.example"
    $EnvPath = Join-DifyInstancePath -Path $DockerPath -ChildPath ".env"
    if (Test-DifyInstanceOnWsl) {
        Invoke-DifyWslShell -Script "cp '$($EnvExample)' '$($EnvPath)'" -Check
    }
    else {
        Copy-Item -Path $EnvExample -Destination $EnvPath -Force
    }

    # The later definitions in .env take precedence over the earlier ones.
    $EnvLines = @()
    if ($EnvFile) {
        $EnvLines += ""
        $EnvLines += Get-Content -Path $EnvFile
    }
    if ($env:PSDIFY_TEST_ENV_FILE -and $env:PSDIFY_TEST_ENV_FILE -ne "none") {
        $EnvLines += ""
        $EnvLines += Get-Content -Path (Join-Path -Path $env:PSDIFY_TEST_ROOT_ASSETS -ChildPath $env:PSDIFY_TEST_ENV_FILE)
    }

    # Settings to run multiple instances in parallel, see Tests/Initialize-PSDifyPester.ps1
    $PortOffset = [Int] $env:PSDIFY_TEST_PORT_OFFSET
    $EnvLines += @(
        "",
        "COMPOSE_PROJECT_NAME=$($env:PSDIFY_TEST_COMPOSE_PROJECT)",
        "EXPOSE_NGINX_PORT=$(80 + $PortOffset)",
        "EXPOSE_NGINX_SSL_PORT=$(443 + $PortOffset)",
        "EXPOSE_PLUGIN_DEBUGGING_PORT=$(5003 + $PortOffset)",
        "PSDIFY_TEST_MAILPIT_PORT=$(8025 + $PortOffset)",
        "PSDIFY_TEST_PHOENIX_PORT=$(6006 + $PortOffset)"
    )
    if ($PortOffset -ne 0 -and ($EnvLines -match "^FILES_URL=.+")) {
        $EnvLines += "FILES_URL=$($env:PSDIFY_TEST_INSTANCE_URL.TrimEnd('/'))"
    }
    Add-DifyInstanceEnv -Path $Path -Lines $EnvLines

    Write-Host "Pulling container images." -ForegroundColor Magenta
    Invoke-DifyCompose -Path $Path -Arguments "pull"
    Write-Host "Starting Dify instance." -ForegroundColor Magenta
    Invoke-DifyCompose -Path $Path -Arguments "up", "-d"

    Write-Host "Waiting Dify instance to be started." -ForegroundColor Magenta
    Wait-Dify -Server $env:PSDIFY_TEST_INSTANCE_URL
}