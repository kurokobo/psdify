function Remove-DifyInstance {
    param (
        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [String] $Path
    )

    if ($env:PSDIFY_TEST_MODE -ne "cloud") {
        Assert-DifyInstancePath -Path $Path

        if (Test-DifyInstancePath -Path (Join-DifyInstancePath -Path $Path -ChildPath "docker/docker-compose.yaml")) {
            Write-Host "Killing Dify instance." -ForegroundColor Magenta
            Invoke-DifyCompose -Path $Path -Arguments "kill"
            Invoke-DifyCompose -Path $Path -Arguments "down", "-v"
        }

        Remove-DifyInstancePath -Path $Path
    }

    Clear-DifyTestConnection
}