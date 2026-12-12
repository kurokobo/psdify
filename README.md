# PSDify: A PowerShell Module for Workspace Management for Dify

[![Documentation](https://img.shields.io/badge/docs-kurokobo.github.io%2Fpsdify-blue)](https://kurokobo.github.io/psdify/)
[![PowerShell Gallery](https://img.shields.io/powershellgallery/v/PSDify)](https://www.powershellgallery.com/packages/PSDify)
[![Chrome Web Store](https://img.shields.io/chrome-web-store/v/ilhdadmkkcheoojjemdbklgelnaikhfp)](https://chromewebstore.google.com/detail/psdify-helper/ilhdadmkkcheoojjemdbklgelnaikhfp)

![image](https://github.com/user-attachments/assets/fd7a22ea-4ed6-46c3-a2dc-4027c2650f5e)

**PSDify** is a PowerShell module designed to enable workspace management for [Dify](https://github.com/langgenius/dify) from the command line.
It works with **Dify Cloud**, the self-hosted **Community Edition**, and the self-hosted **Enterprise Edition**, and a single module supports a wide range of Dify versions.

Here are some examples of what you can do with PSDify:

- ✨ **Export and import apps** as DSL files, and update their WebApp and API settings
- ✨ **Create knowledge and upload files**, and wait for indexing to complete
- ✨ **Manage members**: list, invite, remove, and change roles
- ✨ **Add models and update system models**
- ✨ **Search, install, and uninstall plugins**, and change plugin permissions
- ✨ **Configure tracing** for apps
- ✨ **Switch workspaces** to run the same tasks across multiple workspaces
- ✨ **Initialize a new instance** of the Community Edition
- ✨ **Sign in with your browser session**, including SSO, by using the companion [PSDify Helper](https://kurokobo.github.io/psdify/extension/helper/) browser extension

See [Features by Edition](https://kurokobo.github.io/psdify/features/) for the full list.

> [!WARNING]
>
> - 🚨 This is an **unofficial** project. LangGenius does not provide any support for this module.
> - 🚨 It uses **undocumented APIs** of Dify, which means it **may break with future updates** to Dify.
> - 🚨 Currently, the focus is on "**making it work**." This means **error handling and documentation are incomplete**, and it does not strictly follow PowerShell best practices.

## Supported Editions

| Edition            | Status                                                                          |
| ------------------ | ------------------------------------------------------------------------------- |
| Dify Cloud         | Tested with the automated tests, for the features available on the Sandbox plan |
| Community Edition  | Tested with the automated tests                                                 |
| Enterprise Edition | Used in real environments, but not covered by the automated tests               |

PSDify is especially useful for Enterprise environments with many workspaces, and you can connect to instances that use SSO with [PSDify Helper](https://kurokobo.github.io/psdify/extension/helper/).
See [Features by Edition](https://kurokobo.github.io/psdify/features/) for which features are available on each edition.

The latest tested Dify version is **1.21.0**.
The automated tests run with Windows PowerShell (PowerShell 5.1) and PowerShell 7.4.

## Quick Start

### Installation

```powershell
Install-Module -Name PSDify
```

See [Installation](https://kurokobo.github.io/psdify/installation/) for requirements, upgrading, and installing without Internet access.

### Connecting to Dify

The easiest way to sign in on any edition is to use the [PSDify Helper](https://kurokobo.github.io/psdify/extension/helper/) browser extension.
Sign in to the Dify console in your browser as usual, right-click the page, and select **PSDify Helper** and then **Copy Login Command**.
Paste the copied command into your PowerShell session:

```powershell
# Copied by PSDify Helper (requires Dify 1.9.2 or later)
Import-Module PSDify
$env:PSDIFY_URL="https://cloud.dify.ai"
$env:PSDIFY_AUTH_METHOD="AccessToken"
$env:PSDIFY_ACCESS_TOKEN="eyJhbGci..."
$env:PSDIFY_CSRF_TOKEN="eyJhbGci..."
Connect-Dify
```

You can also sign in with a password, if it is enabled on your instance:

```powershell
Connect-Dify -AuthMethod "Password" -Server "https://dify.example.com" -Email "dify@example.com"
```

See [Connecting to Dify](https://kurokobo.github.io/psdify/connecting/) for other sign-in methods.

### Examples

```powershell
# Export all apps to DSL files (as .\DSLs\*.yml)
Get-DifyApp | Export-DifyApp

# Import the apps into another workspace
Set-DifyCurrentWorkspace -Name "Staging"
Get-Item -Path "DSLs/*.yml" | Import-DifyApp

# Upload files to knowledge and wait for indexing to complete
$Knowledge = Get-DifyKnowledge -Name "My Knowledge"
Get-Item -Path "Docs/*.md" | Add-DifyDocument -Knowledge $Knowledge -Wait

# Invite a new member
New-DifyMember -Email "user@example.com" -Role "normal"

# Install a plugin from the Marketplace
Find-DifyPlugin -Id "langgenius/openai" | Install-DifyPlugin -Wait
```

See [Usage Examples](https://kurokobo.github.io/psdify/examples/) for more examples.

## PSDify or difyctl?

Dify now provides an official command-line tool, [**difyctl**](https://docs.dify.ai/en/cli/get-started), for Dify 1.18.0 and later.
**If difyctl covers what you need, consider using it first**, as it is officially maintained by LangGenius.
PSDify remains useful in some cases, such as when you use Windows PowerShell, manage older versions of Dify, or need features that difyctl does not provide.
See [PSDify or difyctl?](https://kurokobo.github.io/psdify/difyctl/) for a detailed comparison.

## Documentation

- Getting Started: [Installation](https://kurokobo.github.io/psdify/installation/), [Connecting to Dify](https://kurokobo.github.io/psdify/connecting/), [Usage Examples](https://kurokobo.github.io/psdify/examples/)
- Features: [Features by Edition](https://kurokobo.github.io/psdify/features/), [PSDify or difyctl?](https://kurokobo.github.io/psdify/difyctl/)
- [Cmdlet References](https://kurokobo.github.io/psdify/cmdlets/Connect-Dify/)
- [PSDify Helper Browser Extension](https://kurokobo.github.io/psdify/extension/helper/)
