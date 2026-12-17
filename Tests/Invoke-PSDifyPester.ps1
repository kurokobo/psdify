param (
    [String[]] $Env = @(),
    [Int[]] $Ps = @(),
    [String[]] $Tag = @(),
    [Switch] $Sequential
)

# load environment variables
. (Join-Path -Path (Split-Path -Path $PSScriptRoot) -ChildPath "Tests/.env.ps1")

# define test environments
$Environments = @(
    @{
        Id        = "cloud-prod"
        Mode      = "cloud"
        Server    = $env:PSDIFY_TEST_CLOUD_PROD_SERVER
        ApiServer = $env:PSDIFY_TEST_CLOUD_PROD_API_SERVER
    },
    @{
        Id      = "community-legacy"
        Mode    = "community"
        Version = "0.15.5"
    },
    @{
        Id       = "community-release"
        Mode     = "community"
        Version  = "1.21.0"
        Override = "compose_release.yaml"
        Env      = "env_release.env"
    },
    @{
        Id       = "community-main"
        Mode     = "community"
        Version  = "main"
        Override = "compose_main.yaml"
        Env      = "env_main.env"
    }
)

# define powershell executables
$Executables = @(
    @{
        Version    = 5
        Executable = "powershell.exe"
    }
    @{
        Version    = 7
        Executable = "pwsh.exe"
    }
)

# define available tags in tests
$AvailableTags = @("init", "auth", "member", "workspace", "plugin", "pluginpermission", "model", "systemmodel", "tool", "knowledge", "document", "knowledgequery", "app", "appsite", "trace", "chat", "log")

# apply filters
if ($Env) {
    if ($Env | Where-Object { $Environments.Id -notcontains $_ }) {
        throw "Invalid environment ids: $($Env -join ', ')"
    }
    $Environments = $Environments | Where-Object { $Env -contains $_.Id }
}
if ($Ps) {
    if ($Ps | Where-Object { $Executables.Version -notcontains $_ }) {
        throw "Invalid powershell versions: $($Ps -join ', ')"
    }
    $Executables = $Executables | Where-Object { $Ps -contains $_.Version }
}
if ($Tag) {
    if ($Tag | Where-Object { $AvailableTags -notcontains $_ }) {
        throw "Invalid tags: $($Tag -join ', ')"
    }
    $JoinedTags = $Tag -join ", "
}

# list test patters
Write-Host "Test patterns:" -ForegroundColor Green
foreach ($Environment in $Environments) {
    foreach ($Executable in $Executables) {
        if ($Tag) {
            $TagString = $JoinedTags
        }
        else {
            $TagString = "all tags"
        }
        Write-Host " - $($Environment.Id) on v$($Executable.Version) ($($TagString))" -ForegroundColor Cyan
    }
}

# ask for the tokens for Dify Cloud if they are not set in Tests/.env.ps1,
# so that they can be pasted from the browser without editing the file
$CloudAccessToken = $env:PSDIFY_TEST_ACCESS_TOKEN
$CloudCSRFToken = $env:PSDIFY_TEST_CSRF_TOKEN
if (($Environments | Where-Object { $_.Mode -eq "cloud" }) -and -not ($CloudAccessToken -and $CloudCSRFToken)) {
    function Read-Token {
        param (
            [String] $Name
        )
        $SecureToken = Read-Host -Prompt "Paste $($Name)" -AsSecureString
        $Bstr = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($SecureToken)
        try {
            $Token = [System.Runtime.InteropServices.Marshal]::PtrToStringBSTR($Bstr).Trim()
        }
        finally {
            [System.Runtime.InteropServices.Marshal]::ZeroFreeBSTR($Bstr)
        }
        if (-not $Token) {
            throw "No value was given for $($Name), which is required for the cloud mode"
        }
        return $Token
    }
    Write-Host ""
    Write-Host "!!! USE A FREE ACCOUNT OF DIFY CLOUD. NEVER USE A PAID OR PRODUCTION ACCOUNT. !!!" -ForegroundColor Red
    Write-Host "!!! ALL APPS AND KNOWLEDGE IN THE WORKSPACE WILL BE DELETED DURING TESTING.   !!!" -ForegroundColor Red
    Write-Host "Tests expect the account: $($env:PSDIFY_TEST_EMAIL)" -ForegroundColor Yellow
    if (-not $CloudAccessToken) {
        $CloudAccessToken = Read-Token -Name "the access token"
    }
    if (-not $CloudCSRFToken) {
        $CloudCSRFToken = Read-Token -Name "the CSRF token"
    }
    Write-Host ""
}

# snapshots of the Dify instance are saved here during a test run, see Tests/Helper/Reset-DifyInstance.ps1
# or in WSL if PSDIFY_TEST_WSL_DISTRO is set, see Tests/Helper/Invoke-DifyInstanceHost.ps1
$SnapshotPattern = Join-Path -Path $PSScriptRoot -ChildPath "Temp/DifySnapshot-*.tar"
if ($env:PSDIFY_TEST_WSL_DISTRO -and -not $env:PSDIFY_TEST_WSL_ROOT) {
    $env:PSDIFY_TEST_WSL_ROOT = "/root/psdify-test"
}
function Remove-DifySnapshot {
    Remove-Item -Path $SnapshotPattern -Force -ErrorAction SilentlyContinue
    if ($env:PSDIFY_TEST_WSL_DISTRO) {
        wsl -d $env:PSDIFY_TEST_WSL_DISTRO -u root -- bash -c "rm -f '$($env:PSDIFY_TEST_WSL_ROOT.TrimEnd('/'))/snapshots/'DifySnapshot-*.tar"
    }
}

# logs of each test process are saved here
$LogDirectory = Join-Path -Path $PSScriptRoot -ChildPath "Logs/$(Get-Date -Format 'yyyyMMdd-HHmmss')"
New-Item -ItemType Directory -Path $LogDirectory -Force | Out-Null
Write-Host "Logs are saved in $($LogDirectory)" -ForegroundColor Green

# script for each test process, which reports the result by the exit code and a result line in the log
if ($Tag) {
    $TagsLiteral = "@(" + (($Tag | ForEach-Object { "'$($_)'" }) -join ", ") + ")"
}
else {
    $TagsLiteral = "@()"
}
$ChildScript = @"
`$ProgressPreference = 'SilentlyContinue'
`$Tags = $($TagsLiteral)
try {
    # some cmdlets write files to the current location, e.g. Find-DifyPlugin -Download and Export-DifyApp,
    # so run each test process in its own working directory not to conflict with each other
    `$WorkDirectory = Join-Path -Path '$($PSScriptRoot)' -ChildPath "Temp/Work-`$(`$env:PSDIFY_TEST_INSTANCE_SLOT)"
    New-Item -ItemType Directory -Path `$WorkDirectory -Force | Out-Null
    Set-Location -Path `$WorkDirectory
    `$Configuration = New-PesterConfiguration
    `$Configuration.Run.Path = '$($PSScriptRoot)'
    `$Configuration.Run.PassThru = `$true
    `$Configuration.Output.Verbosity = 'Detailed'
    # write the log without escape sequences for colors, even if the console supports them
    `$Configuration.Output.RenderMode = 'Plaintext'
    if (`$Tags) {
        `$Configuration.Filter.Tag = `$Tags
    }
    `$Result = Invoke-Pester -Configuration `$Configuration
    Write-Host ("PSDIFY_TEST_RESULT Passed={0} Failed={1} Skipped={2} NotRun={3}" -f `$Result.PassedCount, `$Result.FailedCount, `$Result.SkippedCount, `$Result.NotRunCount)
    exit `$Result.FailedCount
}
catch {
    Write-Host "PSDIFY_TEST_RESULT Error=`$(`$_)"
    exit 1000
}
"@
$EncodedChildScript = [System.Convert]::ToBase64String([System.Text.Encoding]::Unicode.GetBytes($ChildScript))

function Show-TestLog {
    # Show the lines added to the log of a test process since the last call, so that the progress can be seen
    # on the console. A line still being written is kept until its end is written.
    param ($Run)

    if (-not (Test-Path -Path $Run.LogFile)) {
        return
    }
    $Stream = [System.IO.File]::Open($Run.LogFile, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::ReadWrite)
    try {
        $Stream.Position = $Run.LogPosition
        $Buffer = New-Object -TypeName Byte[] -ArgumentList ($Stream.Length - $Run.LogPosition)
        $Read = $Stream.Read($Buffer, 0, $Buffer.Length)
    }
    finally {
        $Stream.Dispose()
    }
    # split at the last line feed, which never appears inside a multibyte character
    $End = [Array]::LastIndexOf($Buffer, [Byte] 10, $Read - 1)
    if ($Read -eq 0 -or $End -lt 0) {
        return
    }
    $Run.LogPosition += $End + 1
    # test processes write to the log in the encoding of the console
    $Text = [System.Console]::OutputEncoding.GetString($Buffer, 0, $End + 1)
    foreach ($Line in ($Text -split "\r?\n" | Select-Object -SkipLast 1)) {
        $Color = $null
        switch -Regex ($Line) {
            "^\s*\[\+\]" { $Color = "Green" }
            "^\s*\[-\]" { $Color = "Red" }
            "^\s*\[!\]" { $Color = "Yellow" }
        }
        if ($Color) {
            Write-Host "$($Run.Prefix)$($Line)" -ForegroundColor $Color
        }
        else {
            Write-Host "$($Run.Prefix)$($Line)"
        }
    }
}

function Wait-TestProcess {
    # Wait for test processes to exit, showing their logs
    param ($Runs)

    $Pending = @($Runs)
    while ($Pending) {
        $Finished = @()
        foreach ($Run in $Pending) {
            $HasExited = $Run.Process.HasExited
            Show-TestLog -Run $Run
            if ($HasExited) {
                Complete-TestProcess -Run $Run
                $Finished += $Run
            }
        }
        $Pending = @($Pending | Where-Object { $Finished -notcontains $_ })
        if ($Pending) {
            Start-Sleep -Seconds 1
        }
    }
}

function Complete-TestProcess {
    param ($Run)

    $Run.Process.WaitForExit()
    $Run.ExitCode = $Run.Process.ExitCode
    $Run.Duration = (Get-Date) - $Run.StartTime
    $ResultLine = Select-String -Path $Run.LogFile -Pattern "^PSDIFY_TEST_RESULT (.+)$" | Select-Object -Last 1
    if ($ResultLine) {
        $Run.Result = $ResultLine.Matches[0].Groups[1].Value
    }
    else {
        $Run.Result = "No result (see the log)"
    }
    if ($Run.ExitCode -eq 0) {
        $Color = "Green"
    }
    else {
        $Color = "Red"
    }
    Write-Host "[$(Get-Date -Format 'HH:mm:ss')] Finished $($Run.Name) in $([Int] $Run.Duration.TotalSeconds)s: $($Run.Result)" -ForegroundColor $Color
}

# invoke tests
# Test processes for PowerShell 5 and 7 run in parallel against their own Dify instances in the community mode.
# In the cloud mode, they run sequentially since they share the same account.
$Runs = @()
foreach ($Environment in $Environments) {
    $RunParallel = (-not $Sequential) -and ($Environment.Mode -eq "community") -and (@($Executables).Count -gt 1)
    try {
        # a snapshot of the Dify instance is shared only within this test run for this environment
        Remove-DifySnapshot
        $env:PSDIFY_TEST_RUN_ID = [System.Guid]::NewGuid().ToString("N")
        $env:PSDIFY_TEST_OVERRIDE_MODE = $Environment.Mode
        $env:PSDIFY_TEST_OVERRIDE_VERSION = $Environment.Version
        $env:PSDIFY_TEST_OVERRIDE_SERVER = $Environment.Server
        $env:PSDIFY_TEST_OVERRIDE_API_SERVER = $Environment.ApiServer
        $env:PSDIFY_TEST_OVERRIDE_EMAIL = $Environment.Email
        if ($Environment.Mode -eq "cloud") {
            # test processes load Tests/.env.ps1 again, so pass the tokens as overrides
            $env:PSDIFY_TEST_OVERRIDE_ACCESS_TOKEN = $CloudAccessToken
            $env:PSDIFY_TEST_OVERRIDE_CSRF_TOKEN = $CloudCSRFToken
        }
        if ($Environment.Override) {
            $env:PSDIFY_TEST_OVERRIDE_OVERRIDE_FILE = $Environment.Override
        }
        else {
            $env:PSDIFY_TEST_OVERRIDE_OVERRIDE_FILE = "none"
        }
        if ($Environment.Env) {
            $env:PSDIFY_TEST_OVERRIDE_ENV_FILE = $Environment.Env
        }
        else {
            $env:PSDIFY_TEST_OVERRIDE_ENV_FILE = "none"
        }

        $EnvironmentRuns = @()
        $Slot = 0
        foreach ($Executable in $Executables) {
            if ($RunParallel) {
                $env:PSDIFY_TEST_INSTANCE_SLOT = $Slot
            }
            else {
                $env:PSDIFY_TEST_INSTANCE_SLOT = 0
            }
            $Run = [PSCustomObject]@{
                Name        = "$($Environment.Id) on v$($Executable.Version)"
                LogFile     = Join-Path -Path $LogDirectory -ChildPath "$($Environment.Id)-ps$($Executable.Version).log"
                LogPosition = 0
                Prefix      = "[v$($Executable.Version)] "
                StartTime   = Get-Date
                Process     = $null
                ExitCode    = $null
                Duration    = $null
                Result      = $null
            }
            # Start-Process passes PSModulePath of the current session as is. When this script runs on PowerShell 7,
            # Windows PowerShell would load the modules for PowerShell 7 and fail, so pass the system default instead.
            # Invoking powershell.exe directly (& powershell.exe) does this automatically, but Start-Process does not.
            $CurrentModulePath = $env:PSModulePath
            if ($Executable.Version -eq 5) {
                $env:PSModulePath = @(
                    [System.Environment]::GetEnvironmentVariable("PSModulePath", "User"),
                    [System.Environment]::GetEnvironmentVariable("PSModulePath", "Machine")
                ) -ne $null -join ";"
            }
            try {
                $Run.Process = Start-Process -FilePath $Executable.Executable -ArgumentList @("-NoProfile", "-ExecutionPolicy", "Bypass", "-EncodedCommand", $EncodedChildScript) -RedirectStandardOutput $Run.LogFile -RedirectStandardError "$($Run.LogFile).stderr" -NoNewWindow -PassThru
            }
            finally {
                $env:PSModulePath = $CurrentModulePath
            }
            # touch the handle to keep the exit code available after the process exits
            $null = $Run.Process.Handle
            Write-Host "[$(Get-Date -Format 'HH:mm:ss')] Started $($Run.Name) on the instance slot $($env:PSDIFY_TEST_INSTANCE_SLOT): $($Run.LogFile)" -ForegroundColor Cyan
            if (-not $RunParallel) {
                Wait-TestProcess -Runs @($Run)
            }
            $EnvironmentRuns += $Run
            $Slot++
        }
        if ($RunParallel) {
            Wait-TestProcess -Runs $EnvironmentRuns
        }
        $Runs += $EnvironmentRuns
    }
    finally {
        $env:PSDIFY_TEST_OVERRIDE_MODE = $null
        $env:PSDIFY_TEST_OVERRIDE_VERSION = $null
        $env:PSDIFY_TEST_OVERRIDE_SERVER = $null
        $env:PSDIFY_TEST_OVERRIDE_API_SERVER = $null
        $env:PSDIFY_TEST_OVERRIDE_EMAIL = $null
        $env:PSDIFY_TEST_OVERRIDE_ACCESS_TOKEN = $null
        $env:PSDIFY_TEST_OVERRIDE_CSRF_TOKEN = $null
        $env:PSDIFY_TEST_OVERRIDE_OVERRIDE_FILE = $null
        $env:PSDIFY_TEST_OVERRIDE_ENV_FILE = $null
        $env:PSDIFY_TEST_INSTANCE_SLOT = $null
        $env:PSDIFY_TEST_RUN_ID = $null
        Remove-DifySnapshot
    }
}

# show the summary
Write-Host "Summary:" -ForegroundColor Green
$Runs | Select-Object Name, @{ Name = "Seconds"; Expression = { [Int] $_.Duration.TotalSeconds } }, ExitCode, Result, LogFile | Format-Table -AutoSize | Out-String -Width 4096 | Write-Host
if ($Runs | Where-Object { $_.ExitCode -ne 0 }) {
    exit 1
}
exit 0