function Reset-DifyInstance {
    param (
        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [String] $Path,

        [String] $Version,
        [String] $EnvFile
    )

    # Bring the Dify instance back to the state just after a fresh deployment, before the setup.
    #
    # The first call in a test run builds the instance from scratch in the same way as New-DifyInstance,
    # and saves the whole "docker" directory, which contains all the bind-mounted data of Dify, as a snapshot.
    # The subsequent calls in the same test run restore the snapshot instead of building the instance again.
    #
    # The snapshot is never reused across test runs, so that every test run still covers a genuine fresh deployment
    # with the images pulled in the run. The test runner sets PSDIFY_TEST_RUN_ID and removes the snapshot at the end.
    # If PSDIFY_TEST_RUN_ID is not set, e.g. when Invoke-Pester is invoked directly, the instance is always built from scratch.

    if ($env:PSDIFY_TEST_MODE -eq "cloud") {
        return
    }

    if (-not $env:PSDIFY_TEST_RUN_ID) {
        Remove-DifyInstance -Path $Path
        New-DifyInstance -Path $Path -Version $Version -EnvFile $EnvFile
        return
    }

    $SnapshotName = "DifySnapshot-$($env:PSDIFY_TEST_RUN_ID)-$($env:PSDIFY_TEST_COMPOSE_PROJECT)-$($Version -replace '[^\w.-]', '-').tar"
    if (Test-DifyInstanceOnWsl) {
        $SnapshotFile = Join-DifyInstancePath -Path $env:PSDIFY_TEST_WSL_ROOT -ChildPath "snapshots/$($SnapshotName)"
    }
    else {
        $SnapshotFile = Join-Path -Path $env:PSDIFY_TEST_ROOT_TEMP -ChildPath $SnapshotName
    }
    if (-not (Test-DifyInstancePath -Path $SnapshotFile)) {
        Remove-DifyInstance -Path $Path
        New-DifyInstance -Path $Path -Version $Version
        Save-DifyInstanceSnapshot -Path $Path -SnapshotFile $SnapshotFile

        # The instance stopped for the snapshot is still in the state of the snapshot, so just start it again
        if (-not $EnvFile) {
            Write-Host "Starting Dify instance." -ForegroundColor Magenta
            Invoke-DifyCompose -Path $Path -Arguments "start"

            Write-Host "Waiting Dify instance to be started." -ForegroundColor Magenta
            Wait-Dify -Server $env:PSDIFY_TEST_INSTANCE_URL -Interval 1
            return
        }
    }
    Restore-DifyInstanceSnapshot -Path $Path -SnapshotFile $SnapshotFile -EnvFile $EnvFile
}
