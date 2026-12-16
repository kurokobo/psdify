# Usage Examples

This page shows typical tasks with PSDify. Connect to Dify with `Connect-Dify` first; see [Connecting to Dify](connecting.md) for details.
See the cmdlet references for all parameters of each cmdlet.

## Managing Apps

```powershell
# Retrieve apps
Get-DifyApp

# Export apps (as .\DSLs\*.yml)
Get-DifyApp | Export-DifyApp

# Import apps
Get-Item -Path "DSLs/*.yml" | Import-DifyApp
```

## Reviewing App Logs

```powershell
# List apps from the most recently used, including preview runs in the studio
Get-DifyApp | Get-DifyAppLog -Limit 1 -IncludePreview | Format-Table -Property AppName, AppMode, UpdatedAt, User

# List apps used in the last two weeks
Get-DifyApp | Get-DifyAppLog -Limit 1 -Since (Get-Date).AddDays(-14) -IncludePreview |
    Format-Table -Property AppName, AppMode, UpdatedAt, User

# List all apps with the time they were last used, including apps that have never been used
$Apps = Get-DifyApp
$LastLogs = $Apps | Get-DifyAppLog -Limit 1 -IncludePreview
$Apps | ForEach-Object {
    $App = $_
    [PSCustomObject]@{
        Name       = $App.Name
        Mode       = $App.Mode
        LastUsedAt = ($LastLogs | Where-Object -Property AppId -EQ $App.Id).UpdatedAt
    }
} | Sort-Object -Property LastUsedAt -Descending

# List apps with the time they were first used
Get-DifyApp | Get-DifyAppLog -SortBy CreatedAt -Order Asc -Limit 1 -IncludePreview |
    Format-Table -Property AppName, AppMode, CreatedAt

# Retrieve logs of the last 24 hours
Get-DifyApp -Name "My App" | Get-DifyAppLog -Since (Get-Date).AddDays(-1)

# Retrieve messages in conversations
Get-DifyApp -Name "My Chatbot" | Get-DifyAppLog | Get-DifyAppMessage

# Retrieve inputs, outputs, and node executions of failed workflow runs
Get-DifyApp -Name "My Workflow" | Get-DifyAppLog | Where-Object -Property Status -EQ "failed" |
    Get-DifyAppWorkflowRun -IncludeNodes
```

## Managing Knowledge

```powershell
# Retrieve knowledge
Get-DifyKnowledge

# Create knowledge
New-DifyKnowledge -Name "My New Knowledge"

# Upload files to knowledge and wait for indexing to complete
$Knowledge = Get-DifyKnowledge -Name "My New Knowledge"
Get-Item -Path "Docs/*.md" | Add-DifyDocument -Knowledge $Knowledge -Wait
```

## Reviewing Knowledge Queries

```powershell
# List knowledge from the most recently searched, by apps or in retrieval tests
Get-DifyKnowledge | Get-DifyKnowledgeQuery -Limit 1 | Format-Table -Property KnowledgeName, CreatedAt, Source, AppName, Content

# List knowledge used by apps in the last two weeks
Get-DifyKnowledge | Get-DifyKnowledgeQuery -Limit 1 -Source app -Since (Get-Date).AddDays(-14) |
    Format-Table -Property KnowledgeName, CreatedAt, AppName

# List all knowledge with the time it was last used by apps, including knowledge that has never been used
$Knowledges = Get-DifyKnowledge
$LastQueries = $Knowledges | Get-DifyKnowledgeQuery -Limit 1 -Source app
$Knowledges | ForEach-Object {
    $Knowledge = $_
    [PSCustomObject]@{
        Name       = $Knowledge.Name
        AppCount   = $Knowledge.AppCount
        LastUsedAt = ($LastQueries | Where-Object -Property KnowledgeId -EQ $Knowledge.Id).CreatedAt
    }
} | Sort-Object -Property LastUsedAt -Descending

# Retrieve queries of the last 24 hours
Get-DifyKnowledge -Name "My Knowledge" | Get-DifyKnowledgeQuery -Since (Get-Date).AddDays(-1) |
    Format-Table -Property CreatedAt, Source, AppName, User, Content

# Count the queries from each app
Get-DifyKnowledge -Name "My Knowledge" | Get-DifyKnowledgeQuery -Source app -Limit 1000 |
    Group-Object -Property AppName -NoElement | Sort-Object -Property Count -Descending
```

## Managing Members

```powershell
# Retrieve members
Get-DifyMember

# Invite a new member
New-DifyMember -Email "user@example.com" -Role "normal"

# Change a member's role
Get-DifyMember -Email "user@example.com" | Set-DifyMemberRole -Role "editor"
```

## Managing Models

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

## Managing Plugins

```powershell
# Search plugins
Find-DifyPlugin -Id "langgenius/openai"

# Install a plugin and wait for it to be installed
Find-DifyPlugin -Id "langgenius/openai" | Install-DifyPlugin -Wait

# Get installed plugins
Get-DifyPlugin
```

## Working Across Workspaces

```powershell
# Retrieve the workspaces that you belong to
Get-DifyWorkspace

# Switch the current workspace
Set-DifyCurrentWorkspace -Name "Marketing"

# Export apps from every workspace into a separate folder for each workspace
Get-DifyWorkspace | ForEach-Object {
  $null = $_ | Set-DifyCurrentWorkspace
  Get-DifyApp | Export-DifyApp -Path "DSLs/$($_.Name)"
}
```

## Initializing a Community Edition Instance

```powershell
# Start a Dify instance with Docker Compose
docker compose up -d

# Wait for the instance to be ready
Wait-Dify -Server "https://dify.example.com"

# Initialize the instance
Initialize-Dify -Server "https://dify.example.com" -Email "dify@example.com" -Name "Dify"
```
