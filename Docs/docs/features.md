# Features by Edition

The tables below show which features are available on each edition of Dify.
For comparison, the **difyctl** column shows whether [difyctl](difyctl.md), the official command-line tool for Dify, provides a similar command.

| Mark | PSDify on each edition                                           | difyctl                                  |
| ---- | ---------------------------------------------------------------- | ---------------------------------------- |
| ✅   | Tested: covered by the automated tests                           | Provided, according to its documentation |
| ☑️   | Works: confirmed in real use, but not covered by automated tests | -                                        |
| ❔   | Not verified: may or may not work                                | -                                        |
| ➖   | Not available                                                    | Not provided in its documentation        |

The automated tests run against Dify Cloud and the Community Edition with Windows PowerShell 5.1 and PowerShell 7.
The tests against Dify Cloud use the Sandbox plan, so they cover only the features available on that plan, such as listing members but not inviting them.
There is no automated test environment for the Enterprise Edition, but the features marked ☑️ are used in real Enterprise environments.
One module supports Dify versions from 0.15.5 to the latest tested version, although some features require newer versions of Dify, such as plugins that require Dify 1.0.0 or later.
The difyctl column is based on the [difyctl documentation](https://docs.dify.ai/en/cli/get-started) as of Dify 1.21.0. "1.21.0+" means that the command requires difyctl for Dify 1.21.0 or later.

## Authentication

See [Connecting to Dify](connecting.md) for the sign-in methods available on each edition.

## Workspaces

| Feature                      | Cmdlet                     | Cloud | Community | Enterprise |     difyctl     |
| ---------------------------- | -------------------------- | :---: | :-------: | :--------: | :-------------: |
| List workspaces              | `Get-DifyWorkspace`        |  ✅   |   ✅ ¹    |     ☑️     |       ✅        |
| Show the current workspace   | `Get-DifyCurrentWorkspace` |  ✅   |    ✅     |     ☑️     |       ✅        |
| Switch the current workspace | `Set-DifyCurrentWorkspace` |  ❔   |   ✅ ¹    |     ☑️     | ✅ (Cloud only) |

1. The Community Edition normally has only one workspace for each instance.

## Members

| Feature                              | Cmdlet               | Cloud | Community | Enterprise | difyctl |
| ------------------------------------ | -------------------- | :---: | :-------: | :--------: | :-----: |
| List members and pending invitations | `Get-DifyMember`     |  ✅   |    ✅     |     ☑️     |   ✅    |
| Invite members                       | `New-DifyMember`     |  ❔   |    ✅     |     ☑️     |   ✅    |
| Remove members or revoke invitations | `Remove-DifyMember`  |  ❔   |    ✅     |     ☑️     |   ✅    |
| Change member roles                  | `Set-DifyMemberRole` |  ❔   |    ✅     |     ☑️     |   ✅    |

## Apps

| Feature                                              | Cmdlet                                                                          | Cloud | Community | Enterprise |              difyctl               |
| ---------------------------------------------------- | ------------------------------------------------------------------------------- | :---: | :-------: | :--------: | :--------------------------------: |
| List apps, filtered by name, mode, or tags           | `Get-DifyApp`                                                                   |  ✅   |    ✅     |     ☑️     | ✅ (apps with Service API enabled) |
| Export apps to DSL files                             | `Export-DifyApp`                                                                |  ✅   |    ✅     |     ☑️     | ✅ (apps with Service API enabled) |
| Import apps from DSL files                           | `Import-DifyApp`                                                                |  ✅   |    ✅     |     ☑️     |                 ✅                 |
| Delete apps                                          | `Remove-DifyApp`                                                                |  ✅   |    ✅     |     ☑️     |             ✅ 1.21.0+             |
| Update the name, description, and icon               | `Set-DifyApp`                                                                   |  ✅   |    ✅     |     ☑️     |                 ✅                 |
| Enable or disable the WebApp and update its settings | `Set-DifyAppSite`                                                               |  ✅   |    ✅     |     ☑️     |                 ✅                 |
| Enable or disable the Service API                    | `Set-DifyAppAPI`                                                                |  ✅   |    ✅     |     ☑️     |                 ✅                 |
| List, create, and delete API keys                    | `Get-DifyAppAPIKey`, `New-DifyAppAPIKey`, `Remove-DifyAppAPIKey`                |  ✅   |    ✅     |     ☑️     |             ✅ 1.21.0+             |
| Show tracing settings and configurations             | `Get-DifyAppTrace`, `Get-DifyAppTraceConfig`                                    |  ✅   |    ✅     |     ☑️     |                 ➖                 |
| Enable or disable tracing                            | `Set-DifyAppTrace`                                                              | ❔ ¹  |    ✅     |     ☑️     |                 ➖                 |
| Create, update, and delete tracing configurations    | `New-DifyAppTraceConfig`, `Set-DifyAppTraceConfig`, `Remove-DifyAppTraceConfig` | ❔ ¹  |    ✅     |     ☑️     |                 ➖                 |
| List tags for apps and knowledge                     | `Get-DifyTag`, `Get-DifyAppTag`, `Get-DifyKnowledgeTag`                         |  ✅   |    ✅     |     ☑️     |                 ➖                 |
| List logs of apps, including preview runs ²          | `Get-DifyAppLog`                                                                |  ✅   |   ✅ ³    |     ❔     |                 ➖                 |
| Show messages in conversations                       | `Get-DifyAppMessage`                                                            |  ✅   |   ✅ ³    |     ❔     |                 ➖                 |
| Show workflow runs with inputs, outputs, and nodes   | `Get-DifyAppWorkflowRun`                                                        |  ✅   |   ✅ ³    |     ❔     | ✅ (apps with Service API enabled) |

1. Not covered by the tests against Dify Cloud, because the trace provider used in the tests is reachable only from a local instance.
2. Preview runs in the studio are listed with `-IncludePreview` for Workflow and Chatflow apps. Chatbot, Agent, and Text Generator apps list preview conversations together with others, and Dify does not tell them apart.
3. Tested with Dify 1.13.0 or later.

## Knowledge

| Feature                                                       | Cmdlet                           | Cloud | Community | Enterprise |        difyctl         |
| ------------------------------------------------------------- | -------------------------------- | :---: | :-------: | :--------: | :--------------------: |
| List knowledge                                                | `Get-DifyKnowledge`              |  ✅   |    ✅     |     ☑️     |       ✅ 1.21.0+       |
| Create empty knowledge                                        | `New-DifyKnowledge`              |  ✅   |    ✅     |     ☑️     |       ✅ 1.21.0+       |
| Delete knowledge                                              | `Remove-DifyKnowledge`           |  ✅   |    ✅     |     ☑️     |       ✅ 1.21.0+       |
| List documents                                                | `Get-DifyDocument`               |  ✅   |    ✅     |     ☑️     |       ✅ 1.21.0+       |
| Upload files as documents, with chunking and indexing options | `Add-DifyDocument`               |  ✅   |    ✅     |     ☑️     | ✅ 1.21.0+ (text only) |
| Delete documents                                              | `Remove-DifyDocument`            |  ✅   |    ✅     |     ☑️     |       ✅ 1.21.0+       |
| Check indexing status, or wait for indexing to complete       | `Get-DifyDocumentIndexingStatus` |  ✅   |    ✅     |     ☑️     |       ✅ 1.21.0+       |
| List the query history of knowledge, from apps and tests ¹    | `Get-DifyKnowledgeQuery`         |  ❔   |   ✅ ²    |     ❔     |           ➖           |

1. Retrieval tests are recorded as well as retrievals from apps, such as Chatbot apps with knowledge as context and the Knowledge Retrieval node of Workflow and Chatflow apps. Use `-Source` to tell them apart.
2. Tested with Dify 1.13.0 or later.

## Models and Tools

| Feature                                | Cmdlet                                                                                                  | Cloud | Community | Enterprise |  difyctl   |
| -------------------------------------- | ------------------------------------------------------------------------------------------------------- | :---: | :-------: | :--------: | :--------: |
| List models                            | `Get-DifyModel`                                                                                         |  ✅   |    ✅     |     ☑️     |     ✅     |
| Add predefined or customizable models  | `New-DifyModel`                                                                                         |  ✅   |    ✅     |     ☑️     |     ✅     |
| Remove models                          | `Remove-DifyModel`                                                                                      |  ✅   |    ✅     |     ☑️     | ✅ 1.21.0+ |
| List model provider credentials        | `Get-DifyModelProviderCredential`                                                                       |  ✅   |    ✅     |     ☑️     |     ✅     |
| Show or update the system models       | `Get-DifySystemModel`, `Set-DifySystemModel`                                                            |  ✅   |    ✅     |     ☑️     | ✅ 1.21.0+ |
| List, add, and remove tool credentials | `Get-DifyToolProviderCredential`, `New-DifyToolProviderCredential`, `Remove-DifyToolProviderCredential` |  ✅   |    ✅     |     ☑️     |     ✅     |

## Plugins

| Feature                                                       | Cmdlet                                                   | Cloud | Community | Enterprise | difyctl |
| ------------------------------------------------------------- | -------------------------------------------------------- | :---: | :-------: | :--------: | :-----: |
| Search plugins in the Marketplace                             | `Find-DifyPlugin`                                        |  ✅   |    ✅     |     ☑️     |   ✅    |
| Show the version history of a plugin                          | `Find-DifyPluginVersionHistory`                          |  ✅   |    ✅     |     ☑️     |   ➖    |
| List installed plugins                                        | `Get-DifyPlugin`                                         |  ✅   |    ✅     |     ☑️     |   ✅    |
| Install plugins from the Marketplace, and wait for completion | `Install-DifyPlugin`, `Get-DifyPluginInstallationStatus` |  ✅   |    ✅     |     ☑️     |   ✅    |
| Install plugins from local or remote package files            | `Install-DifyPlugin`                                     |  ✅   |    ✅     |     ☑️     |   ➖    |
| Uninstall plugins                                             | `Uninstall-DifyPlugin`                                   |  ✅   |    ✅     |     ☑️     |   ✅    |
| Show or change plugin permissions                             | `Get-DifyPluginPermission`, `Set-DifyPluginPermission`   |  ✅   |    ✅     |     ☑️     |   ➖    |

## Running Apps

| Feature                                         | Cmdlet                 | Cloud | Community | Enterprise | difyctl |
| ----------------------------------------------- | ---------------------- | :---: | :-------: | :--------: | :-----: |
| Send chat messages to Chatbot and Chatflow apps | `Send-DifyChatMessage` |  ✅   |    ✅     |    ❔ ¹    |   ✅    |
| Run Workflow, Text Generator, and Agent apps    | -                      |  ➖   |    ➖     |     ➖     |   ✅    |

1. `Send-DifyChatMessage` uses the Service API with an API key of the app. It has not been verified on Enterprise Edition instances that require authentication to access apps, and whether it works depends on the configuration.

## Instance Management and Others

| Feature                                                 | Cmdlet                               | Cloud | Community | Enterprise | difyctl |
| ------------------------------------------------------- | ------------------------------------ | :---: | :-------: | :--------: | :-----: |
| Initialize a new instance by creating the admin account | `Initialize-Dify`                    |  ➖   |    ✅     |     ➖     |   ➖    |
| Wait for an instance to be ready                        | `Wait-Dify`                          |  ➖   |    ✅     |     ☑️     |   ➖    |
| Show the Dify version and your profile                  | `Get-DifyVersion`, `Get-DifyProfile` |  ✅   |    ✅     |     ☑️     |   ✅    |
| Call any console API with the current session           | `Invoke-DifyRestMethod`              |  ✅   |    ✅     |     ☑️     |   ➖    |

## Features Provided Only by difyctl

To be fair, difyctl also provides many features that PSDify does not, for example:

- Create blank Workflow and Chatflow apps, edit draft environment variables, test-run drafts, and publish or restore app versions.
- Manage custom API tools, workflow tools, and MCP servers used as tools (1.21.0+).
- Let AI agents work with Dify through MCP (1.21.0+).
- Browse the knowledge used by agents on Dify Cloud.

See the [difyctl documentation](https://docs.dify.ai/en/cli/get-started) for the full list.
