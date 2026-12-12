# Installation

## Requirements

- **PowerShell**: Windows PowerShell 5.1 or PowerShell 7. The automated tests run with Windows PowerShell 5.1 and PowerShell 7.4 on Windows.
- **Dify**: Dify 0.15.5 or later. See the [home page](index.md) for the latest tested version. Some features require newer versions of Dify, as described in [Features by Edition](features.md).

## Installing PSDify

PSDify is available on the [PowerShell Gallery](https://www.powershellgallery.com/packages/PSDify).

```powershell
Install-Module -Name PSDify
```

If you do not have administrator rights, install it for the current user only:

```powershell
Install-Module -Name PSDify -Scope CurrentUser
```

If you are asked whether to install modules from an untrusted repository, answer `Y` to continue.

Then, load the module and check the version:

```powershell
Import-Module PSDify
Get-Module -Name PSDify
```

!!! note

    If you get an error saying that running scripts is disabled on this system, allow running scripts for the current user and try again:

    ```powershell
    Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
    ```

## Upgrading PSDify

PSDify uses undocumented APIs of Dify, so a new version of Dify may require a new version of PSDify.
When you upgrade Dify, upgrade PSDify as well.

```powershell
Update-Module -Name PSDify
```

The new version is used in new PowerShell sessions. To use it in the current session, reload the module:

```powershell
Remove-Module -Name PSDify
Import-Module PSDify
```

`Update-Module` keeps older versions installed. To check the installed versions and remove the older ones:

```powershell
# List installed versions
Get-InstalledModule -Name PSDify -AllVersions

# Remove a specific older version
Uninstall-Module -Name PSDify -RequiredVersion "0.13.0"
```

## Installing Without Internet Access

If the machine that runs PSDify cannot access the PowerShell Gallery, download the module on another machine:

```powershell
Save-Module -Name PSDify -Path ".\Modules"
```

Then, copy the `PSDify` folder in `.\Modules` to one of the folders listed in `$env:PSModulePath` on the target machine, such as `$HOME\Documents\WindowsPowerShell\Modules` for Windows PowerShell or `$HOME\Documents\PowerShell\Modules` for PowerShell 7.

## Uninstalling PSDify

```powershell
Uninstall-Module -Name PSDify -AllVersions
```

## Installing the Browser Extension

To sign in with your browser session, including SSO, also install the [PSDify Helper](extension/helper.md) browser extension.
See [Connecting to Dify](connecting.md) for how to sign in.
