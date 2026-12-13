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

    Assert-DifyInstancePath -Path $Path
    $DockerPath = Join-DifyInstancePath -Path $Path -ChildPath "docker"

    # Remove the containers and the named volumes as well, so that they start from scratch as in a fresh deployment
    if (Test-DifyInstancePath -Path (Join-DifyInstancePath -Path $DockerPath -ChildPath "docker-compose.yaml")) {
        Write-Host "Removing containers and volumes of Dify instance." -ForegroundColor Magenta
        Invoke-DifyCompose -Path $Path -Arguments "kill"
        Invoke-DifyCompose -Path $Path -Arguments "down", "-v"
    }

    Write-Host "Restoring the snapshot of Dify instance from $($SnapshotFile)." -ForegroundColor Magenta
    Remove-DifyInstancePath -Path $DockerPath
    if (Test-DifyInstanceOnWsl) {
        Invoke-DifyWslShell -Script "tar -xpf '$($SnapshotFile)' -C '$($Path)'"
    }
    else {
        $FullPath = [System.IO.Path]::GetFullPath($Path)
        $Tar = Join-Path -Path $env:SystemRoot -ChildPath "System32\tar.exe"
        & $Tar -xf $SnapshotFile -C $FullPath
    }
    if ($LASTEXITCODE -ne 0) {
        throw "Failed to restore the snapshot of Dify instance"
    }

    if ($EnvFile) {
        Add-DifyInstanceEnv -Path $Path -Lines (@("") + @(Get-Content -Path $EnvFile))
    }
    Write-Host "Starting Dify instance." -ForegroundColor Magenta
    Invoke-DifyCompose -Path $Path -Arguments "up", "-d"

    Clear-DifyTestConnection

    Write-Host "Waiting Dify instance to be started." -ForegroundColor Magenta
    Wait-Dify -Server $env:PSDIFY_TEST_INSTANCE_URL -Interval 1
}