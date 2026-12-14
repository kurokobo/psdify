---
external help file: PSDify-help.xml
Module Name: PSDify
online version:
schema: 2.0.0
---

# Get-DifyAppWorkflowRun

!!! warning

    This help was primarily created by a generative AI. It may contain partially inaccurate expressions.

## SYNOPSIS

Retrieve the details of a workflow run, such as inputs, outputs, and node executions.

## SYNTAX

```powershell
Get-DifyAppWorkflowRun [[-App] <PSObject>] [-WorkflowRunId] <String> [[-AppId] <String>] [-IncludeNodes]
 [<CommonParameters>]
```

## DESCRIPTION

The `Get-DifyAppWorkflowRun` cmdlet retrieves the details of a workflow run of Workflow or Chatflow apps, including the inputs, the outputs, the error, and the time taken. With `-IncludeNodes`, the execution of each node is also retrieved in the `Nodes` property.

You can pass the logs from `Get-DifyAppLog` or the messages from `Get-DifyAppMessage` via a pipeline, or specify the app and the workflow run ID directly. Inputs without a workflow run, such as the logs of Chatbot apps, are skipped. The original response from Dify is kept in the `Raw` property.

## EXAMPLES

### Example 1

```powershell
Get-DifyApp -Name "My Workflow" | Get-DifyAppLog | Where-Object -Property Status -EQ "failed" | Get-DifyAppWorkflowRun -IncludeNodes
```

Retrieve inputs, outputs, and node executions of failed workflow runs.

### Example 2

```powershell
$Run = Get-DifyApp -Name "My Workflow" | Get-DifyAppLog -Limit 1 -IncludePreview | Get-DifyAppWorkflowRun -IncludeNodes
$Run.Outputs
$Run.Nodes | Format-Table -Property Index, NodeType, Title, Status, ElapsedTime
```

Check the outputs and each node of the latest run, including preview runs in the studio.

### Example 3

```powershell
Get-DifyApp -Name "My Chatflow" | Get-DifyAppLog | Get-DifyAppMessage | Get-DifyAppWorkflowRun
```

Retrieve the workflow runs behind messages of a Chatflow app.

## PARAMETERS

### -App

Specifies the app object of the workflow run. Either this or `-AppId` is required.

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

Specifies the ID of the app of the workflow run. This is bound from the outputs of `Get-DifyAppLog` and `Get-DifyAppMessage` via a pipeline.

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

### -IncludeNodes

Retrieves the execution of each node in the `Nodes` property, ordered by execution.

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

### -WorkflowRunId

Specifies the ID of the workflow run. This is bound from the outputs of `Get-DifyAppLog` and `Get-DifyAppMessage` via a pipeline.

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
