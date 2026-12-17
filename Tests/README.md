# Minimal Integration Tests for PSDify

## Running tests

```powershell
# Run all tests in all environments on all powershell versions
.\Tests\Invoke-PSDifyPester.ps1

# Specify environment
.\Tests\Invoke-PSDifyPester.ps1 -Env "cloud-prod"
.\Tests\Invoke-PSDifyPester.ps1 -Env "community-release"

# Specify powershell version
.\Tests\Invoke-PSDifyPester.ps1 -Ps 5
.\Tests\Invoke-PSDifyPester.ps1 -Ps 7

# Specify tests
.\Tests\Invoke-PSDifyPester.ps1 -Tag "init", "auth", "member", "plugin", "model", "systemmodel", "knowledge", "document", "knowledgequery", "app", "chat", "log"

# Run tests for powershell 5 and 7 one after another instead of in parallel
.\Tests\Invoke-PSDifyPester.ps1 -Env "community-release" -Sequential
```

Settings for tests are read from `Tests/.env.ps1`. Copy `Tests/.env.example.ps1` and fill it in.

For the cloud mode, leave `PSDIFY_TEST_ACCESS_TOKEN` and `PSDIFY_TEST_CSRF_TOKEN` empty to paste them when tests start,
instead of saving them in the file. Use a free account of Dify Cloud: all apps and knowledge in the workspace are deleted during testing.

## How tests are run

- In the community mode, tests for PowerShell 5 and 7 run in parallel against their own Dify instances.
  PowerShell 5 uses the instance slot 0, and PowerShell 7 uses the instance slot 1.

  | Slot | Directory | Compose project | Ports                                                       |
  | ---- | --------- | --------------- | ----------------------------------------------------------- |
  | 0    | `Dify-0`  | `psdify-0`      | `80` (Dify), `8025` (Mailpit), `6006` (Phoenix)             |
  | 1    | `Dify-1`  | `psdify-1`      | `10080` (Dify), `18025` (Mailpit), `16006` (Phoenix)        |

  In the cloud mode, or with `-Sequential`, tests run one after another on the slot 0, since the cloud mode shares the same account.
- Tests with the `init` tag build the Dify instance from scratch only once in a test run, by the same steps as a fresh deployment
  (`git clone`, `docker compose pull`, and `docker compose up`), and save a snapshot of it.
  Later resets in the same test run restore the snapshot instead of building the instance again.
  Snapshots are removed at the start and the end of each test run, and are never reused across test runs.
- Tests without the `init` tag reuse the running instance if its version matches. Otherwise, the instance is built from scratch.
- Some cmdlets write files to the current location, so each test process runs in its own working directory, `Tests/Temp/Work-<slot>`.

### Placing Dify instances in WSL (optional)

By default, Dify instances are placed under `Tests/Assets`, and snapshots under `Tests/Temp`.
Windows directories mounted into containers are slow, so placing instances in a WSL distribution makes tests much faster.

```powershell
# in Tests/.env.ps1
$env:PSDIFY_TEST_WSL_DISTRO = "Ubuntu"
$env:PSDIFY_TEST_WSL_ROOT = "/root/psdify-test"  # Optional, this is the default
```

With this setting, instances are placed in `<root>/Dify-0` and `<root>/Dify-1`, and snapshots in `<root>/snapshots`.
`git`, `docker compose`, and `tar` are invoked in the distribution as `root`, so Docker Desktop must be integrated with the distribution.

## Reading results

At the end of a test run, a summary is shown for each environment and each PowerShell version.

```text
Name                    Seconds ExitCode Result                                 LogFile
----                    ------- -------- ------                                 -------
community-release on v5     656        0 Passed=167 Failed=0 Skipped=1 NotRun=0 ...\Tests\Logs\20261213-000002\community-release-ps5.log
community-release on v7     636        0 Passed=167 Failed=0 Skipped=1 NotRun=0 ...\Tests\Logs\20261213-000002\community-release-ps7.log
```

- `ExitCode` is the number of failed tests. `1000` means that Pester itself stopped with an error.
  The script exits with `1` if any test process fails.
- In the community mode, one test is always skipped, since it is only for Dify Cloud.
- Logs are saved in `Tests/Logs/<timestamp>/`.
  - `<environment>-ps<version>.log` is the detailed output of Pester. Search for `[-]` to find failed tests.
    The last line starting with `PSDIFY_TEST_RESULT` is the result of the process.
  - `<environment>-ps<version>.log.stderr` is the standard error output.
- The output of each test process is also shown on the console as it is written, prefixed with `[v5]` or `[v7]`.
- Logs are plain text without escape sequences for colors, even when tests are run in a console that supports them.
