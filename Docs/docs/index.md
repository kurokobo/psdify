# PSDify: A PowerShell Module for Workspace Management for Dify

![image](https://github.com/user-attachments/assets/fd7a22ea-4ed6-46c3-a2dc-4027c2650f5e)

**PSDify** is a PowerShell module designed to enable workspace management for [Dify](https://github.com/langgenius/dify) from the command line.

Here are some examples of what you can do with PSDify:

- ✨ **Export and import apps**
- ✨ **Create knowledge and upload files**
- ✨ **Manage members: retrieve, invite, remove, and change roles**
- ✨ **Add models and update system models**
- ✨ **Search and install plugins**
- ✨ **Initialize instances for the Community Edition**
- ✨ **Copy login commands from your browser** with the companion Chrome/Edge extension

For a full list of available cmdlets, refer to the [📚Documentation](https://kurokobo.github.io/psdify/).

!!! warning

    - 🚨 This is an **unofficial** project. LangGenius does not provide any support for this module.
    - 🚨 It uses **undocumented APIs** of Dify, which means it **may break with future updates** to Dify.
    - 🚨 The **Enterprise Edition** of Dify (multi-workspace environments) is **not supported**.
    - 🚨 Currently, the focus is on "**making it work**." This means **error handling and documentation are incomplete**, and it does not strictly follow PowerShell best practices.

## PSDify or difyctl?

Dify now provides an official command-line tool, [**difyctl**](https://docs.dify.ai/en/cli/get-started), for Dify 1.18.0 and later.
When PSDify was started, no official tool could manage workspaces from the command line. difyctl now covers many of the same tasks, such as managing members, plugins, models, knowledge, and apps.

**If difyctl covers what you need, consider using it first**, as it is officially maintained by LangGenius.
PSDify remains useful in the following cases.

|                         | PSDify                                                                 | difyctl                                                                                     |
| ----------------------- | ---------------------------------------------------------------------- | ------------------------------------------------------------------------------------------- |
| Maintainer              | Unofficial, personal project                                           | Official (LangGenius)                                                                       |
| APIs used               | Undocumented console APIs (may break with Dify updates)                | Documented APIs supported by Dify                                                           |
| Distribution            | PowerShell module (scripts only) from PowerShell Gallery              | Standalone binary for each platform                                                         |
| Runtime                 | Windows PowerShell 5.1 or PowerShell 7                                 | No runtime required                                                                         |
| Supported Dify versions | One module supports a wide range of versions (0.15.5 to 1.21.0)        | Dify 1.18.0 or later; use the difyctl version that matches your Dify version               |
| Server configuration    | No extra settings required                                             | Self-hosted servers need `OPENAPI_ENABLED=true` and `ENABLE_OAUTH_BEARER=true`              |
| Authentication          | Password, email code, or access token copied from the browser          | Browser device flow or personal access token                                                |
| Typical use             | PowerShell scripts that work with objects in pipelines                 | Shells, scripts, CI pipelines, and AI agents                                                |
| Running apps            | Chat messages only (`Send-DifyChatMessage`)                            | Runs apps and workflows; also works with AI agents through MCP                              |

PSDify may be a better fit when:

- You manage Dify from **Windows PowerShell** and prefer working with objects in pipelines, such as `Get-DifyMember | Where-Object { $_.Status -eq "pending" } | Remove-DifyMember`.
- Your environment **does not allow running new binaries**, but allows PowerShell modules.
- You manage **Dify versions earlier than 1.18.0**, or several instances running different versions.
- You need features that difyctl does not provide at the time of writing, such as **initializing a Community Edition instance** (`Initialize-Dify`), **configuring tracing**, **changing plugin permissions**, or **uploading files to knowledge**.

!!! note

    The comparison above is based on the difyctl documentation as of Dify 1.21.0. difyctl is evolving quickly, so check the [official documentation](https://docs.dify.ai/en/cli/get-started) for its latest features.

## Tested Environments

The latest tested Dify version is **1.21.0**.

!!! note

    - This module has been tested mainly against Dify Community Edition and Dify Cloud Edition, with Windows PowerShell (PowerShell 5.1) and PowerShell 7.4.
    - The Enterprise Edition of Dify (multi-workspace environments) can also be operated by this module, but it is not fully tested.

## Quick Start

For a full list of available cmdlets, refer to the [📚Documentation](https://kurokobo.github.io/psdify/).

### Installation

```powershell
Install-Module -Name PSDify
```

### Connecting to Dify

    [!TIP]

    **For Dify Cloud Edition**, email code login is no longer available due to Cloudflare Turnstile.
    Instead, use the **PSDify Helper** browser extension to copy a ready-to-paste `Connect-Dify` command with `-AuthMethod "AccessToken"` from your browser with a single right-click, without needing to extract tokens manually.
    See the [Browser Extension](#browser-extension) section below.

```powershell
# Authenticate with a password (for Community Edition)
Connect-Dify -AuthMethod "Password" -Server "https://dify.example.com" -Email "dify@example.com"

# Authenticate with tokens (for Dify Cloud or Enterprise Edition)
# The PSDify Helper browser extension can extract the tokens and construct the command for you with a single right-click.
# See the "Browser Extension" section below for details.
$AccessToken = ConvertTo-SecureString -String "eyJhbGci..." -AsPlainText -Force
$CSRFToken = ConvertTo-SecureString -String "eyJhbGci..." -AsPlainText -Force
Connect-Dify -AuthMethod "AccessToken" -Server "https://cloud.dify.ai" -AccessToken $AccessToken -CSRFToken $CSRFToken

# Authenticate with a one-time code (for Enterprise Edition with Email Code Login enabled)
Connect-Dify -AuthMethod "Code" -Server "https://dify.example.com" -Email "dify@example.com"
```

### Managing Apps

```powershell
# Retrieve apps
Get-DifyApp

# Export apps (as .\DSLs\*.yml)
Get-DifyApp | Export-DifyApp

# Import apps
Get-Item -Path "DSLs/*.yml" | Import-DifyApp
```

### Managing Knowledge

```powershell
# Retrieve knowledge
Get-DifyKnowledge

# Create knowledge
New-DifyKnowledge -Name "My New Knowledge"

# Upload files to knowledge and wait for indexing to complete
$Knowledge = Get-DifyKnowledge -Name "My New Knowledge"
Get-Item -Path "Docs/*.md" | Add-DifyDocument -Knowledge $Knowledge -Wait
```

### Managing Members

```powershell
# Retrieve members
Get-DifyMember

# Invite a new member
New-DifyMember -Email "user@example.com" -Role "normal"

# Change a member's role
Get-DifyMember -Email "user@example.com" | Set-DifyMemberRole -Role "editor"
```

### Managing Models

```powershell
# Retrieve models
Get-DifyModel

# Add a predefined model
New-DifyModel -Provider "openai" -From "predefined" `
  -Credential @{
    "openai_api_key" = "sk-proj-****************"
  }

# Add a customizable model
New-DifyModel -Provider "openai" -From "customizable" `
  -Type "llm" -Name "gpt-4o-mini" `
  -Credential @{
    "openai_api_key" = "sk-proj-****************"
  }

# Update the system model
Set-DifySystemModel -Type "llm" -Provider "openai" -Name "gpt-4o-mini"
```

### Managing Plugins

```powershell
# Search plugins
Find-DifyPlugin -Id "langgenius/openai"

# Install a plugin and wait for it to be installed
Find-DifyPlugin -Id "langgenius/openai" | Install-DifyPlugin -Wait

# Get installed plugins
Get-DifyPlugin
```

### Initializing a Community Edition Instance

```powershell
# Start a Dify instance with Docker Compose
docker compose up -d

# Wait for the instance to be ready
Wait-Dify -Server "https://dify.example.com"

# Initialize the instance
Initialize-Dify -Server "https://dify.example.com" -Email "dify@example.com" -Name "Dify"
```

## Browser Extension

**PSDify Helper** is a companion Chrome/Edge extension that copies a ready-to-paste `Connect-Dify` command from the Dify console, without needing to extract tokens manually.

!!! note

    PSDify Helper is available on the [Chrome Web Store](https://chromewebstore.google.com/detail/psdify-helper/ilhdadmkkcheoojjemdbklgelnaikhfp).
    It is also compatible with Microsoft Edge.
    See the [📚Documentation](https://kurokobo.github.io/psdify/extension/helper/) for installation and usage instructions.

Right-click any Dify console page to open the **PSDify** submenu:

- **Copy Login Command**: Places the following on your clipboard:

  ```powershell
  Import-Module PSDify
  $env:PSDIFY_URL="https://cloud.dify.ai"
  $env:PSDIFY_AUTH_METHOD="AccessToken"
  $env:PSDIFY_ACCESS_TOKEN="eyJhbGci..."
  $env:PSDIFY_CSRF_TOKEN="eyJhbGci..."
  Connect-Dify
  ```

- **Copy Access Token**: Copies the raw access token.
- **Copy CSRF Token**: Copies the raw CSRF token.

The extension works with `cloud.dify.ai` out of the box. Self-hosted instances can be added from the extension's options page.

The extension reads session cookies solely to copy them to the clipboard upon your request. No data is transmitted to any server or stored locally.
