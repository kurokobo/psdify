function Save-DifyInstanceSnapshot {
    param (
        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [String] $Path,

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [String] $SnapshotFile
    )

    $CurrentLocation = Get-Location
    $FullPath = [System.IO.Path]::GetFullPath($Path)
    $DockerPath = Join-Path -Path $FullPath -ChildPath "docker"
    $Tar = Join-Path -Path $env:SystemRoot -ChildPath "System32\tar.exe"

    Write-Host "Stopping Dify instance to save the snapshot." -ForegroundColor Magenta
    Set-Location -Path $DockerPath

    # Stop PostgreSQL first with a long timeout, so that it is shut down cleanly.
    # With the default timeout, PostgreSQL may be killed while writing the shutdown checkpoint,
    # and crash recovery runs every time the snapshot is restored.
    # Other services are stopped with the default timeout, since some of them do not stop by SIGTERM.
    $Services = (docker compose config --format json | ConvertFrom-Json).services
    $DatabaseServices = @($Services.PSObject.Properties | Where-Object { $_.Value.image -match "postgres" } | ForEach-Object { $_.Name })
    if ($DatabaseServices) {
        docker compose stop --timeout 120 @DatabaseServices
    }
    docker compose stop
    Set-Location -Path $CurrentLocation

    Write-Host "Saving the snapshot of Dify instance to $($SnapshotFile)." -ForegroundColor Magenta
    New-Item -ItemType Directory -Path (Split-Path -Path $SnapshotFile) -Force | Out-Null
    & $Tar -cf $SnapshotFile -C $FullPath "docker"
    if ($LASTEXITCODE -ne 0) {
        Remove-Item -Path $SnapshotFile -Force -ErrorAction SilentlyContinue
        throw "Failed to save the snapshot of Dify instance"
    }
}
