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

Retrieve logs of apps, such as conversations and workflow runs.

## SYNTAX

```powershell
Get-DifyAppLog [[-App] <PSObject[]>] [[-Limit] <Int32>] [[-Since] <DateTime>] [[-Until] <DateTime>]
 [[-Keyword] <String>] [[-SortBy] <String>] [[-Order] <String>] [-IncludePreview]
 [<CommonParameters>]
```

## DESCRIPTION

The `Get-DifyAppLog` cmdlet retrieves the logs of apps, as shown in the Logs page of each app in Dify. You can provide app objects via a pipeline from `Get-DifyApp`. If no app is specified, the logs of all apps are retrieved.

The logs of all app types are returned as objects of the same shape. Chatbot, Agent, Text Generator, and Chatflow apps return conversations (`Type` is `Conversation`), and Workflow apps return workflow runs (`Type` is `WorkflowRun`). The original response from Dify is kept in the `Raw` property.

By default, the logs of Workflow and Chatflow apps do not include preview runs in the studio. Use `-IncludePreview` to include them; preview runs are returned as `WorkflowRun` with `IsPreview` set to `$true`. Chatbot, Agent, and Text Generator apps always include preview conversations together with others, since Dify does not tell them apart. `IsPreview` of their logs is `$null`.

The logs are sorted by `-SortBy` and `-Order`, from the most recently updated by default. The logs of all apps are sorted together. `-Limit` applies to each app, so `-Limit 1` returns the latest log of each app. To get the latest logs across all apps, pipe the output to `Select-Object -First`.

Pass the logs to `Get-DifyAppMessage` to retrieve messages in conversations, and to `Get-DifyAppWorkflowRun` to retrieve inputs, outputs, and node executions of workflow runs.

## EXAMPLES

### Example 1

```powershell
Get-DifyApp | Get-DifyAppLog -Limit 1 -IncludePreview | Format-Table -Property AppName, AppMode, UpdatedAt, User
```

List apps from the most recently used, including preview runs in the studio. Apps without any logs are not listed.

### Example 2

```powershell
Get-DifyApp | Get-DifyAppLog -Limit 1 -Since (Get-Date).AddDays(-14) -IncludePreview | Format-Table -Property AppName, AppMode, UpdatedAt, User
```

List apps used in the last two weeks, from the most recently used.

### Example 3

```powershell
Get-DifyApp | Get-DifyAppLog -SortBy CreatedAt -Order Asc -Limit 1 -IncludePreview | Format-Table -Property AppName, AppMode, CreatedAt
```

List apps with the time they were first used, from the earliest.

### Example 4

```powershell
Get-DifyApp -Name "My App" | Get-DifyAppLog -Since (Get-Date).AddDays(-1)
```

Retrieve logs of the last 24 hours.

### Example 5

```powershell
Get-DifyApp -Name "My Chatbot" | Get-DifyAppLog -Keyword "refund" | Get-DifyAppMessage
```

Retrieve messages in conversations that contain a keyword.

### Example 6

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

Retrieves only the logs that contain the keyword. The search is done by Dify, for example, in queries and answers of messages for conversations, and in inputs and outputs for workflow runs. The searched fields depend on the version of Dify. The keyword is not applied to preview runs of Workflow and Chatflow apps.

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

Specifies the maximum number of logs to retrieve for each app, not in total. The default is 20.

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

### -Order

Specifies the order of the logs. `Desc` returns the logs from the newest, and `Asc` returns them from the oldest. The default is `Desc`.

With `Asc`, preview runs of Workflow and Chatflow apps are retrieved all at once before sorting, since Dify returns them only from the newest. This may take time for apps with many preview runs.

```yaml
Type: String
Parameter Sets: (All)
Aliases:
Accepted values: Desc, Asc

Required: False
Position: 6
Default value: Desc
Accept pipeline input: False
Accept wildcard characters: False
```

### -Since

Retrieves only the logs whose time specified by `-SortBy` is at or after this time.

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

### -SortBy

Specifies the time to sort and filter the logs by. `UpdatedAt` is suitable to find recently used apps, and `CreatedAt` is suitable to find when apps started to be used. The default is `UpdatedAt`. See NOTES for the difference.

```yaml
Type: String
Parameter Sets: (All)
Aliases:
Accepted values: UpdatedAt, CreatedAt

Required: False
Position: 5
Default value: UpdatedAt
Accept pipeline input: False
Accept wildcard characters: False
```

### -Until

Retrieves only the logs whose time specified by `-SortBy` is at or before this time.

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

`CreatedAt` and `UpdatedAt` differ only for conversations of Chatbot, Agent, and Chatflow apps, which can continue with more messages. `CreatedAt` is the time the conversation started, and `UpdatedAt` is the time of the last activity, typically the last message. For example, a conversation that started a month ago and continued yesterday is the oldest by `CreatedAt` but the newest by `UpdatedAt`.

For conversations of Text Generator apps, which have only one message, both are the time of the message. For workflow runs, both are the time the run started.

Logs that were deleted in Dify are not included, so the oldest log does not always show when the app was first used.

## RELATED LINKS
