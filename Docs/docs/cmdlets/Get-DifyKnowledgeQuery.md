---
external help file: PSDify-help.xml
Module Name: PSDify
online version:
schema: 2.0.0
---

# Get-DifyKnowledgeQuery

!!! warning

    This help was primarily created by a generative AI. It may contain partially inaccurate expressions.

## SYNOPSIS

Retrieve the query history of knowledge, such as retrieval tests and retrievals from apps.

## SYNTAX

```powershell
Get-DifyKnowledgeQuery [[-Knowledge] <PSObject[]>] [[-Limit] <Int32>] [[-Since] <DateTime>]
 [[-Until] <DateTime>] [[-Source] <String>] [<CommonParameters>]
```

## DESCRIPTION

The `Get-DifyKnowledgeQuery` cmdlet retrieves the query history of knowledge, as shown in the Records of the Retrieval Test page of each knowledge in Dify. You can provide knowledge objects via a pipeline from `Get-DifyKnowledge`. If no knowledge is specified, the query history of all knowledge is retrieved.

Dify records a query each time the knowledge is searched. `Source` of the query is `hit_testing` for retrieval tests, and `app` for retrievals from apps, such as Chatbot apps with the knowledge as context and the Knowledge Retrieval node of Workflow and Chatflow apps. For queries from apps, `AppId` and `AppName` show the app.

`Content` is the text of the query. Dify 1.11.0 or later can search knowledge with images, so a query may consist of texts and images. In that case, `Content` joins them with images written as `[image: <file name>]`, and `Queries` keeps each part with `ContentType`, `Content`, and `FileInfo`. The original response from Dify is kept in the `Raw` property.

`User` is the email address of the member for queries by members (`UserRole` is `account`), such as retrieval tests and preview in the studio. For queries by end users of apps (`UserRole` is `end_user`), `User` is the ID of the end user in Dify, not the user identifier passed to the app.

The queries are sorted from the newest. The queries of all knowledge are sorted together. `-Limit` applies to each knowledge, so `-Limit 1` returns the latest query of each knowledge. To get the latest queries across all knowledge, pipe the output to `Select-Object -First`.

## EXAMPLES

### Example 1

```powershell
Get-DifyKnowledge | Get-DifyKnowledgeQuery -Limit 1 | Format-Table -Property KnowledgeName, CreatedAt, Source, AppName, Content
```

List knowledge from the most recently searched. Knowledge without any queries is not listed.

### Example 2

```powershell
Get-DifyKnowledge | Get-DifyKnowledgeQuery -Limit 1 -Source app -Since (Get-Date).AddDays(-14) | Format-Table -Property KnowledgeName, CreatedAt, AppName
```

List knowledge used by apps in the last two weeks, from the most recently used. Retrieval tests are not counted.

### Example 3

```powershell
Get-DifyKnowledge -Name "My Knowledge" | Get-DifyKnowledgeQuery -Since (Get-Date).AddDays(-1) | Format-Table -Property CreatedAt, Source, AppName, User, Content
```

Retrieve queries of the last 24 hours.

### Example 4

```powershell
Get-DifyKnowledge -Name "My Knowledge" | Get-DifyKnowledgeQuery -Source app -Limit 1000 | Group-Object -Property AppName -NoElement | Sort-Object -Property Count -Descending
```

Count the queries from each app, to find which apps use the knowledge most.

## PARAMETERS

### -Knowledge

Specifies the knowledge objects to retrieve the query history of. The knowledge objects can be passed via a pipeline from `Get-DifyKnowledge`. If omitted, the query history of all knowledge is retrieved.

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

### -Limit

Specifies the maximum number of queries to retrieve for each knowledge, not in total. The default is 20.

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

Retrieves only the queries recorded at or after this time.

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

### -Source

Retrieves only the queries from the specified source. `app` is for retrievals from apps, and `hit_testing` is for retrieval tests. If omitted, the queries from all sources are retrieved.

Dify does not filter the queries by the source, so all queries are read until enough queries from the source are found. This may take time for knowledge with many queries from the other source.

```yaml
Type: String
Parameter Sets: (All)
Aliases:
Accepted values: app, hit_testing

Required: False
Position: 4
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -Until

Retrieves only the queries recorded at or before this time.

Dify returns the queries only from the newest, so the queries newer than this time are read and skipped. This may take time for knowledge with many queries after this time.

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

Queries that were deleted in Dify are not included, so the oldest query does not always show when the knowledge was first used. The query history is deleted together with the knowledge.

## RELATED LINKS
