function Get-DifyTestMailCode {
    param (
        [Parameter(Mandatory = $true)]
        [String] $MailServer,

        [Parameter(Mandatory = $true)]
        [String] $Email,

        [Int] $Interval = 2,
        [Int] $Timeout = 60
    )

    # Dify sends emails asynchronously by the worker, so wait until the email arrives in Mailpit
    $BaseUrl = $MailServer.TrimEnd('/')
    $Query = [System.Uri]::EscapeDataString("to:`"$($Email)`"")
    $WaitUntil = (Get-Date).AddSeconds($Timeout)
    while ((Get-Date) -lt $WaitUntil) {
        $Result = Invoke-RestMethod -Method Get -Uri "$($BaseUrl)/api/v1/search?query=$($Query)&limit=1"
        if ($Result.messages) {
            $Message = Invoke-RestMethod -Method Get -Uri "$($BaseUrl)/api/v1/message/$($Result.messages[0].ID)"

            # The code is the only text node that consists of six digits in the HTML body
            if ($Message.HTML -match ">\s*(\d{6})\s*<") {
                return $Matches[1]
            }
            if ($Message.Text -match "\b(\d{6})\b") {
                return $Matches[1]
            }
            throw "No code found in the email sent to $($Email)"
        }
        Start-Sleep -Seconds $Interval
    }
    throw "Timeout exceeded while waiting for the email sent to $($Email)"
}
