---
external help file: PSDify-help.xml
Module Name: PSDify
online version:
schema: 2.0.0
---

# Get-DifyAppLog

!!! warning

    This help was primarily created by a generative AI. It may contain partially inaccurate expressions.

## SYNOPSIS

Retrieve logs of apps, such as conversations and workflow runs, from the newest.

## SYNTAX

```powershell
Get-DifyAppLog [[-App] <PSObject[]>] [[-Limit] <Int32>] [[-Since] <DateTime>] [[-Until] <DateTime>]
 [[-Keyword] <String>] [-IncludePreview] [<CommonParameters>]
```

## DESCRIPTION

The `Get-DifyAppLog` cmdlet retrieves the logs of apps, as shown in the Logs page of each app in Dify. You can provide app objects via a pipeline from `Get-DifyApp`. If no app is specified, the logs of all apps are retrieved.

The logs of all app types are returned as objects of the same shape. Chatbot, Agent, Text Generator, and Chatflow apps return conversations (`Type` is `Conversation`), and Workflow apps return workflow runs (`Type` is `WorkflowRun`). The original response from Dify is kept in the `Raw` property.

By default, the logs of Workflow and Chatflow apps do not include preview runs in the studio. Use `-IncludePreview` to include them; preview runs are returned as `WorkflowRun` with `IsPreview` set to `$true`. Chatbot, Agent, and Text Generator apps always include preview conversations together with others, since Dify does not tell them apart. `IsPreview` of their logs is `$null`.

Pass the logs to `Get-DifyAppMessage` to retrieve messages in conversations, and to `Get-DifyAppWorkflowRun` to retrieve inputs, outputs, and node executions of workflow runs.

## EXAMPLES

### Example 1

```powershell
Get-DifyApp | Get-DifyAppLog -Limit 1 -IncludePreview | Sort-Object -Property UpdatedAt -Descending |
    Format-Table -Property AppName, AppMode, UpdatedAt, User
```

List apps from the most recently used, including preview runs in the studio. Apps without any logs are not listed.

### Example 2

```powershell
Get-DifyApp -Name "My App" | Get-DifyAppLog -Since (Get-Date).AddDays(-1)
```

Retrieve logs of the last 24 hours.

### Example 3

```powershell
Get-DifyApp -Name "My Chatbot" | Get-DifyAppLog -Keyword "refund" | Get-DifyAppMessage
```

Retrieve messages in conversations that contain a keyword.

### Example 4

```powershell
Get-DifyApp -Name "My Workflow" | Get-DifyAppLog | Where-Object -Property Status -EQ "failed" | Get-DifyAppWorkflowRun -IncludeNodes
```

Retrieve inputs, outputs, and node executions of failed workflow runs.

## PARAMETERS

### -App

Specifies the app objects to retrieve logs of. The app objects can be passed via a pipeline from `Get-DifyApp`. If omitted, the logs of all apps are retrieved.

```yaml
Type: PSObject[]
Parameter Sets: (All)
Aliases:

Required: False
Position: 0
Default value: None
Accept pipeline input: True (ByValue)
Accept wildcard characters: False
```

### -IncludePreview

Includes preview runs in the studio for Workflow and Chatflow apps. This has no effect on other apps, whose logs always include preview conversations.

```yaml
Type: SwitchParameter
Parameter Sets: (All)
Aliases:

Required: False
Position: Named
Default value: False
Accept pipeline input: False
Accept wildcard characters: False
```

### -Keyword

Retrieves only the logs that contain the keyword, searched by Dify. The keyword is not applied to preview runs of Workflow and Chatflow apps.

```yaml
Type: String
Parameter Sets: (All)
Aliases:

Required: False
Position: 4
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -Limit

Specifies the maximum number of logs to retrieve for each app. The default is 20.

```yaml
Type: Int32
Parameter Sets: (All)
Aliases:

Required: False
Position: 1
Default value: 20
Accept pipeline input: False
Accept wildcard characters: False
```

### -Since

Retrieves only the logs updated at or after this time.

```yaml
Type: DateTime
Parameter Sets: (All)
Aliases:

Required: False
Position: 2
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -Until

Retrieves only the logs updated at or before this time.

```yaml
Type: DateTime
Parameter Sets: (All)
Aliases:

Required: False
Position: 3
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### CommonParameters

This cmdlet supports the common parameters: -Debug, -ErrorAction, -ErrorVariable, -InformationAction, -InformationVariable, -OutBuffer, -OutVariable, -PipelineVariable, -ProgressAction, -Verbose, -WarningAction, and -WarningVariable. For more information, see [about_CommonParameters](http://go.microsoft.com/fwlink/?LinkID=113216).

## INPUTS

### System.Management.Automation.PSObject[]

## OUTPUTS

### System.Object

## NOTES

`UpdatedAt` is the time of the last message for conversations, and the time the run started for workflow runs. `-Since`, `-Until`, and the order of the logs are based on `UpdatedAt`.

## RELATED LINKS
