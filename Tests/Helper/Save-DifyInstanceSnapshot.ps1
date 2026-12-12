function Save-DifyInstanceSnapshot {
    param (
        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [String] $Path,

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [String] $SnapshotFile
    )

    Write-Host "Stopping Dify instance to save the snapshot." -ForegroundColor Magenta

    # Stop PostgreSQL first with a long timeout, so that it is shut down cleanly.
    # With the default timeout, PostgreSQL may be killed while writing the shutdown checkpoint,
    # and crash recovery runs every time the snapshot is restored.
    # Other services are stopped with the default timeout, since some of them do not stop by SIGTERM.
    $Services = ((Invoke-DifyCompose -Path $Path -Arguments "config", "--format", "json") -join "`n" | ConvertFrom-Json).services
    $DatabaseServices = @($Services.PSObject.Properties | Where-Object { $_.Value.image -match "postgres" } | ForEach-Object { $_.Name })
    if ($DatabaseServices) {
        Invoke-DifyCompose -Path $Path -Arguments (@("stop", "--timeout", "120") + $DatabaseServices)
    }
    Invoke-DifyCompose -Path $Path -Arguments "stop"

    Write-Host "Saving the snapshot of Dify instance to $($SnapshotFile)." -ForegroundColor Magenta
    if (Test-DifyInstanceOnWsl) {
        # GNU tar in WSL keeps the owners and the permissions of the files, which the containers rely on
        Assert-DifyInstancePath -Path $SnapshotFile
        $SnapshotDirectory = $SnapshotFile.Substring(0, $SnapshotFile.LastIndexOf("/"))
        Invoke-DifyWslShell -Script "mkdir -p '$($SnapshotDirectory)' && tar -cpf '$($SnapshotFile)' -C '$($Path)' docker"
    }
    else {
        $FullPath = [System.IO.Path]::GetFullPath($Path)
        $Tar = Join-Path -Path $env:SystemRoot -ChildPath "System32\tar.exe"
        New-Item -ItemType Directory -Path (Split-Path -Path $SnapshotFile) -Force | Out-Null
        & $Tar -cf $SnapshotFile -C $FullPath "docker"
    }
    if ($LASTEXITCODE -ne 0) {
        Remove-DifyInstancePath -Path $SnapshotFile
        throw "Failed to save the snapshot of Dify instance"
    }
}