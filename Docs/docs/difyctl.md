# PSDify or difyctl?

Dify now provides an official command-line tool, [**difyctl**](https://docs.dify.ai/en/cli/get-started), for Dify 1.18.0 and later.
When PSDify was started, no official tool could manage workspaces from the command line. difyctl now covers many of the same tasks, such as managing members, plugins, models, knowledge, and apps.

**If difyctl covers what you need, consider using it first**, as it is officially maintained by LangGenius.
PSDify remains useful in the following cases.

|                         | PSDify                                                           | difyctl                                                                        |
| ----------------------- | ---------------------------------------------------------------- | ------------------------------------------------------------------------------ |
| Maintainer              | Unofficial, personal project                                     | Official (LangGenius)                                                          |
| APIs used               | Undocumented console APIs (may break with Dify updates)          | Documented APIs supported by Dify                                              |
| Distribution            | PowerShell module (scripts only) from PowerShell Gallery         | Standalone binary for each platform                                            |
| Runtime                 | Windows PowerShell 5.1 or PowerShell 7                           | No runtime required                                                            |
| Supported Dify versions | One module supports a wide range of versions (0.15.5 to 1.21.0)  | Dify 1.18.0 or later; use the difyctl version that matches your Dify version   |
| Server configuration    | No extra settings required                                       | Self-hosted servers need `OPENAPI_ENABLED=true` and `ENABLE_OAUTH_BEARER=true` |
| Authentication          | Password, email code, or browser session copied by PSDify Helper | Browser device flow or personal access token                                   |
| Typical use             | PowerShell scripts that work with objects in pipelines           | Shells, scripts, CI pipelines, and AI agents                                   |
| Running apps            | Chat messages only (`Send-DifyChatMessage`)                      | Runs apps and workflows; also works with AI agents through MCP                 |

PSDify may be a better fit when:

- You manage Dify from **Windows PowerShell** and prefer working with objects in pipelines, such as `Get-DifyMember | Where-Object { $_.Status -eq "pending" } | Remove-DifyMember`.
- Your environment **does not allow running new binaries**, but allows PowerShell modules.
- You manage **Dify versions earlier than 1.18.0**, or several instances running different versions.
- You cannot change the server settings that difyctl requires on your self-hosted instance.
- You need features that difyctl does not provide at the time of writing, such as **initializing a Community Edition instance** (`Initialize-Dify`), **configuring tracing**, **changing plugin permissions**, or **uploading files to knowledge**. See [Features by Edition](features.md) for details.

!!! note

    The comparison above is based on the difyctl documentation as of Dify 1.21.0. difyctl is evolving quickly, so check the [official documentation](https://docs.dify.ai/en/cli/get-started) for its latest features.
