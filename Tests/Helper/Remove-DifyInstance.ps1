function Remove-DifyInstance {
    param (
        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [String] $Path
    )

    if ($env:PSDIFY_TEST_MODE -ne "cloud") {
        $CurrentLocation = Get-Location
        $FullPath = [System.IO.Path]::GetFullPath($Path)
        if (-not $FullPath.StartsWith($env:PSDIFY_TEST_ROOT_MODULE, [System.StringComparison]::OrdinalIgnoreCase)) {
            throw "Specified path is not a child of the repository"
        }
        $DockerPath = Join-Path -Path $Path -ChildPath "docker"

        if ((Test-Path $DockerPath) -and (Test-Path (Join-Path -Path $DockerPath -ChildPath "docker-compose.yaml"))) {
            Set-Location -Path $DockerPath
            Write-Host "Killing Dify instance." -ForegroundColor Magenta
            docker compose kill
            docker compose down -v
            Set-Location -Path $CurrentLocation
        }

        if (Test-Path $Path) {
            Write-Host "Removing $($Path)." -ForegroundColor Magenta
            Remove-Item $Path -Recurse -Force
        }
    }

    Clear-DifyTestConnection
}
