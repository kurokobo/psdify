---
external help file: PSDify-help.xml
Module Name: PSDify
online version:
schema: 2.0.0
---

# Get-DifyAppMessage

!!! warning

    This help was primarily created by a generative AI. It may contain partially inaccurate expressions.

## SYNOPSIS

Retrieve messages in a conversation of an app, from the oldest.

## SYNTAX

```powershell
Get-DifyAppMessage [[-App] <PSObject>] [-ConversationId] <String> [[-AppId] <String>] [[-AppMode] <String>]
 [<CommonParameters>]
```

## DESCRIPTION

The `Get-DifyAppMessage` cmdlet retrieves the messages in a conversation of Chatbot, Agent, Text Generator, or Chatflow apps, including the query, the answer, the token usage, and the workflow run of each message. You can pass the logs from `Get-DifyAppLog` via a pipeline, or specify the app and the conversation ID directly.

Inputs without a conversation, such as the logs of Workflow apps, are skipped. The original response from Dify is kept in the `Raw` property.

Pass the messages of Chatflow apps to `Get-DifyAppWorkflowRun` to retrieve the details of their workflow runs.

## EXAMPLES

### Example 1

```powershell
Get-DifyApp -Name "My Chatbot" | Get-DifyAppLog | Get-DifyAppMessage
```

Retrieve messages in recent conversations of an app.

### Example 2

```powershell
$App = Get-DifyApp -Name "My Chatbot"
$env:PSDIFY_APP_TOKEN = ($App | New-DifyAppAPIKey).Token
Send-DifyChatMessage -NewSession -Message "Hello"
Get-DifyAppMessage -App $App -ConversationId $env:PSDIFY_CONVERSATION_ID
```

Retrieve the details of a message sent by `Send-DifyChatMessage`, such as the token usage.

### Example 3

```powershell
Get-DifyApp -Name "My Chatflow" | Get-DifyAppLog -IncludePreview | Get-DifyAppMessage | Get-DifyAppWorkflowRun -IncludeNodes
```

Retrieve the workflow runs behind messages of a Chatflow app, including preview runs in the studio.

## PARAMETERS

### -App

Specifies the app object of the conversation. Either this or `-AppId` is required.

```yaml
Type: PSObject
Parameter Sets: (All)
Aliases:

Required: False
Position: 0
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -AppId

Specifies the ID of the app of the conversation. This is bound from the logs of `Get-DifyAppLog` via a pipeline.

```yaml
Type: String
Parameter Sets: (All)
Aliases:

Required: False
Position: 2
Default value: None
Accept pipeline input: True (ByPropertyName)
Accept wildcard characters: False
```

### -AppMode

Specifies the mode of the app of the conversation. This is bound from the logs of `Get-DifyAppLog` via a pipeline. If omitted, the mode is retrieved from Dify.

```yaml
Type: String
Parameter Sets: (All)
Aliases:

Required: False
Position: 3
Default value: None
Accept pipeline input: True (ByPropertyName)
Accept wildcard characters: False
```

### -ConversationId

Specifies the ID of the conversation. This is bound from the logs of `Get-DifyAppLog` via a pipeline.

```yaml
Type: String
Parameter Sets: (All)
Aliases:

Required: True
Position: 1
Default value: None
Accept pipeline input: True (ByPropertyName)
Accept wildcard characters: False
```

### CommonParameters

This cmdlet supports the common parameters: -Debug, -ErrorAction, -ErrorVariable, -InformationAction, -InformationVariable, -OutBuffer, -OutVariable, -PipelineVariable, -ProgressAction, -Verbose, -WarningAction, and -WarningVariable. For more information, see [about_CommonParameters](http://go.microsoft.com/fwlink/?LinkID=113216).

## INPUTS

### System.String

## OUTPUTS

### System.Object

## NOTES

## RELATED LINKS
