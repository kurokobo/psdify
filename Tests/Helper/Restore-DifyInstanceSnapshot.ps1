function Restore-DifyInstanceSnapshot {
    param (
        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [String] $Path,

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [String] $SnapshotFile,

        [String] $EnvFile
    )

    $CurrentLocation = Get-Location
    $FullPath = [System.IO.Path]::GetFullPath($Path)
    if (-not $FullPath.StartsWith($env:PSDIFY_TEST_ROOT_MODULE, [System.StringComparison]::OrdinalIgnoreCase)) {
        throw "Specified path is not a child of the repository"
    }
    $DockerPath = Join-Path -Path $FullPath -ChildPath "docker"
    $Tar = Join-Path -Path $env:SystemRoot -ChildPath "System32\tar.exe"

    # Remove the containers and the named volumes as well, so that they start from scratch as in a fresh deployment
    if ((Test-Path $DockerPath) -and (Test-Path (Join-Path -Path $DockerPath -ChildPath "docker-compose.yaml"))) {
        Write-Host "Removing containers and volumes of Dify instance." -ForegroundColor Magenta
        Set-Location -Path $DockerPath
        docker compose kill
        docker compose down -v
        Set-Location -Path $CurrentLocation
    }

    Write-Host "Restoring the snapshot of Dify instance from $($SnapshotFile)." -ForegroundColor Magenta
    if (Test-Path $DockerPath) {
        Remove-Item -Path $DockerPath -Recurse -Force
    }
    & $Tar -xf $SnapshotFile -C $FullPath
    if ($LASTEXITCODE -ne 0) {
        throw "Failed to restore the snapshot of Dify instance"
    }

    Set-Location -Path $DockerPath
    if ($EnvFile) {
        Add-Content -Path ".env" -Value ""
        Get-Content $EnvFile | Add-Content -Path ".env"
    }
    Write-Host "Starting Dify instance." -ForegroundColor Magenta
    docker compose up -d
    Set-Location -Path $CurrentLocation

    Clear-DifyTestConnection

    Write-Host "Waiting Dify instance to be started." -ForegroundColor Magenta
    Wait-Dify -Server $env:PSDIFY_TEST_INSTANCE_URL -Interval 1
}
