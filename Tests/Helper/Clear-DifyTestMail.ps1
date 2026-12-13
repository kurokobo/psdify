function Clear-DifyTestMail {
    param (
        [Parameter(Mandatory = $true)]
        [String] $MailServer
    )

    # Delete all messages in Mailpit to avoid reading stale codes
    Invoke-RestMethod -Method Delete -Uri "$($MailServer.TrimEnd('/'))/api/v1/messages" | Out-Null
}
