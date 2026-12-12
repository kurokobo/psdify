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

    $CurrentLocation = Get-Location
    $FullPath = [System.IO.Path]::GetFullPath($Path)
    if (-not $FullPath.StartsWith($env:PSDIFY_TEST_ROOT_MODULE, [System.StringComparison]::OrdinalIgnoreCase)) {
        throw "Specified path is not a child of the repository"
    }
    $DockerPath = Join-Path -Path $Path -ChildPath "docker"

    Write-Host "Cloning Dify repository to $($Path)." -ForegroundColor Magenta
    git clone --quiet --depth=1 -b $Version https://github.com/langgenius/dify.git $Path

    if ($env:PSDIFY_TEST_OVERRIDE_FILE -and $env:PSDIFY_TEST_OVERRIDE_FILE -ne "none") {
        Copy-Item (Join-Path -Path $env:PSDIFY_TEST_ROOT_ASSETS -ChildPath $env:PSDIFY_TEST_OVERRIDE_FILE) -Destination (Join-Path -Path $DockerPath -ChildPath "docker-compose.override.yaml") -Force
    }

    Set-Location -Path $DockerPath
    Copy-Item -Path ".env.example" -Destination ".env" -Force
    if ($EnvFile) {
        Add-Content -Path ".env" -Value ""
        Get-Content $EnvFile | Add-Content -Path ".env"
    }
    if ($env:PSDIFY_TEST_ENV_FILE -and $env:PSDIFY_TEST_ENV_FILE -ne "none") {
        Add-Content -Path ".env" -Value ""
        Get-Content (Join-Path -Path $env:PSDIFY_TEST_ROOT_ASSETS -ChildPath $env:PSDIFY_TEST_ENV_FILE) | Add-Content -Path ".env"
    }

    # Settings to run multiple instances in parallel, see Tests/Initialize-PSDifyPester.ps1
    # The later definitions in .env take precedence over the earlier ones.
    $PortOffset = [Int] $env:PSDIFY_TEST_PORT_OFFSET
    $InstanceSettings = @(
        "",
        "COMPOSE_PROJECT_NAME=$($env:PSDIFY_TEST_COMPOSE_PROJECT)",
        "EXPOSE_NGINX_PORT=$(80 + $PortOffset)",
        "EXPOSE_NGINX_SSL_PORT=$(443 + $PortOffset)",
        "EXPOSE_PLUGIN_DEBUGGING_PORT=$(5003 + $PortOffset)",
        "PSDIFY_TEST_MAILPIT_PORT=$(8025 + $PortOffset)",
        "PSDIFY_TEST_PHOENIX_PORT=$(6006 + $PortOffset)"
    )
    if ($PortOffset -ne 0 -and (Select-String -Path ".env" -Pattern "^FILES_URL=.+" -Quiet)) {
        $InstanceSettings += "FILES_URL=$($env:PSDIFY_TEST_INSTANCE_URL.TrimEnd('/'))"
    }
    $InstanceSettings | Add-Content -Path ".env"

    Write-Host "Pulling container images." -ForegroundColor Magenta
    docker compose pull
    Write-Host "Starting Dify instance." -ForegroundColor Magenta
    docker compose up -d
    Set-Location -Path $CurrentLocation

    Write-Host "Waiting Dify instance to be started." -ForegroundColor Magenta
    Wait-Dify -Server $env:PSDIFY_TEST_INSTANCE_URL
}
