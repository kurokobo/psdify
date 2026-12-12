# Helpers to handle the files and the containers of the Dify instance for tests.
#
# By default, the instance is placed under Tests/Assets on Windows.
# If PSDIFY_TEST_WSL_DISTRO is set, the instance is placed under PSDIFY_TEST_WSL_ROOT in the WSL distribution instead,
# and the commands for the instance (git, docker compose, tar, rm, ...) are invoked in the distribution.
# The file system of WSL is much faster than Windows directories mounted into containers,
# e.g. building and restoring the instance take less time.
#
# NOTE: Scripts passed to bash must not contain double quotes,
#       since Windows PowerShell does not pass them to native commands correctly.

function Test-DifyInstanceOnWsl {
    return [Bool] $env:PSDIFY_TEST_WSL_DISTRO
}

function ConvertTo-DifyWslPath {
    param (
        [Parameter(Mandatory = $true)]
        [String] $Path
    )

    $FullPath = [System.IO.Path]::GetFullPath($Path)
    return "/mnt/$($FullPath.Substring(0, 1).ToLower())$($FullPath.Substring(2) -replace '\\', '/')"
}

function Invoke-DifyWslShell {
    param (
        [Parameter(Mandatory = $true)]
        [String] $Script,

        [Switch] $Check
    )

    wsl -d $env:PSDIFY_TEST_WSL_DISTRO -u root -- bash -c $Script
    if ($Check -and $LASTEXITCODE -ne 0) {
        throw "Failed to run the command in WSL (exit code $($LASTEXITCODE)): $($Script)"
    }
}

function Assert-DifyInstancePath {
    param (
        [Parameter(Mandatory = $true)]
        [String] $Path
    )

    # Make sure that the path to be created or removed is under the dedicated directory
    if (Test-DifyInstanceOnWsl) {
        $Root = $env:PSDIFY_TEST_WSL_ROOT.TrimEnd("/") + "/"
        if (-not $Path.StartsWith($Root) -or $Path.Length -le $Root.Length -or $Path -match "\.\.|'") {
            throw "Specified path is not a child of $($Root): $($Path)"
        }
    }
    else {
        $FullPath = [System.IO.Path]::GetFullPath($Path)
        if (-not $FullPath.StartsWith($env:PSDIFY_TEST_ROOT_MODULE, [System.StringComparison]::OrdinalIgnoreCase)) {
            throw "Specified path is not a child of the repository: $($Path)"
        }
    }
}

function Join-DifyInstancePath {
    param (
        [Parameter(Mandatory = $true)]
        [String] $Path,

        [Parameter(Mandatory = $true)]
        [String] $ChildPath
    )

    if (Test-DifyInstanceOnWsl) {
        return "$($Path.TrimEnd('/'))/$($ChildPath -replace '\\', '/')"
    }
    return Join-Path -Path $Path -ChildPath $ChildPath
}

function Test-DifyInstancePath {
    param (
        [Parameter(Mandatory = $true)]
        [String] $Path
    )

    if (Test-DifyInstanceOnWsl) {
        Invoke-DifyWslShell -Script "test -e '$($Path)'" | Out-Null
        return $LASTEXITCODE -eq 0
    }
    return Test-Path -Path $Path
}

function Remove-DifyInstancePath {
    param (
        [Parameter(Mandatory = $true)]
        [String] $Path
    )

    Assert-DifyInstancePath -Path $Path
    if (-not (Test-DifyInstancePath -Path $Path)) {
        return
    }
    Write-Host "Removing $($Path)." -ForegroundColor Magenta
    if (Test-DifyInstanceOnWsl) {
        Invoke-DifyWslShell -Script "rm -rf '$($Path)'" -Check
    }
    else {
        Remove-Item -Path $Path -Recurse -Force
    }
}

function Invoke-DifyCompose {
    param (
        [Parameter(Mandatory = $true)]
        [String] $Path,

        [Parameter(Mandatory = $true)]
        [String[]] $Arguments
    )

    $DockerPath = Join-DifyInstancePath -Path $Path -ChildPath "docker"
    if (Test-DifyInstanceOnWsl) {
        Invoke-DifyWslShell -Script "cd '$($DockerPath)' && docker compose $($Arguments -join ' ')"
    }
    else {
        $CurrentLocation = Get-Location
        Set-Location -Path $DockerPath
        try {
            docker compose @Arguments
        }
        finally {
            Set-Location -Path $CurrentLocation
        }
    }
}

function Add-DifyInstanceEnv {
    param (
        [Parameter(Mandatory = $true)]
        [String] $Path,

        [String[]] $Lines
    )

    # Append lines to docker/.env of the instance. The later definitions in .env take precedence over the earlier ones.
    $EnvPath = Join-DifyInstancePath -Path $Path -ChildPath "docker/.env"
    if (Test-DifyInstanceOnWsl) {
        $TemporaryFile = Join-Path -Path $env:PSDIFY_TEST_ROOT_TEMP -ChildPath "env-$([System.Guid]::NewGuid().ToString('N')).txt"
        New-Item -ItemType Directory -Path $env:PSDIFY_TEST_ROOT_TEMP -Force | Out-Null
        try {
            [System.IO.File]::WriteAllText($TemporaryFile, (($Lines -join "`n") + "`n"))
            Invoke-DifyWslShell -Script "tr -d '\r' < '$(ConvertTo-DifyWslPath -Path $TemporaryFile)' >> '$($EnvPath)'" -Check
        }
        finally {
            Remove-Item -Path $TemporaryFile -Force -ErrorAction SilentlyContinue
        }
    }
    else {
        $Lines | Add-Content -Path $EnvPath
    }
}
