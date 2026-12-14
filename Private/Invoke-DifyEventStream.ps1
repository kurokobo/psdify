function Invoke-DifyEventStream {
    [CmdletBinding()]
    param (
        [String] $Uri,
        [String] $Method = "POST",
        [String] $Body = $null,
        [String] $Token = $null
    )

    # Invoke-RestMethod reads the whole response before it returns, so it cannot handle Server-Sent Events as they arrive.
    # This function sends the request with HttpClient and reads the response stream line by line instead,
    # and writes an object to the pipeline as soon as each event is received:
    #   - text/event-stream: one object per event, with Event (the event name) and Data (the parsed JSON, or $null if no data)
    #   - any other content type (e.g. application/json in blocking mode): a single object with Event = $null and Data = the parsed body
    # The caller must consume the output through the pipeline (e.g. ForEach-Object) to handle the events incrementally.

    if ($Uri -notmatch "^https?://") {
        throw "No Uri provided. Ensure you have connected to Dify by running Connect-Dify first."
    }

    if ($PSVersionTable.PSVersion.Major -le 5) {
        Add-Type -AssemblyName "System.Net.Http"
    }

    $Handler = New-Object -TypeName "System.Net.Http.HttpClientHandler"
    $DefaultCertPolicy = $null
    if ($env:PSDIFY_DISABLE_SSL_VERIFICATION -eq "true") {
        if ($PSVersionTable.PSVersion.Major -ge 6) {
            Write-Verbose "Disabling SSL certificate check for PowerShell 6 or higher"
            $Handler.ServerCertificateCustomValidationCallback = [System.Net.Http.HttpClientHandler]::DangerousAcceptAnyServerCertificateValidator
        }
        else {
            # HttpClient on .NET Framework is built on HttpWebRequest, so the same policy as Invoke-DifyRestMethod applies
            Write-Verbose "Disabling SSL certificate check for PowerShell 5 or lower"
            $DefaultCertPolicy = [System.Net.ServicePointManager]::CertificatePolicy
            if (-not ([System.Management.Automation.PSTypeName]'PSDifyTrustAllCertsPolicy').Type) {
                Add-Type -TypeDefinition "using System.Net; using System.Security.Cryptography.X509Certificates; public class PSDifyTrustAllCertsPolicy : ICertificatePolicy { public bool CheckValidationResult(ServicePoint srvPoint, X509Certificate certificate, WebRequest request, int certificateProblem) { return true; } }"
            }
            [System.Net.ServicePointManager]::CertificatePolicy = New-Object -TypeName PSDifyTrustAllCertsPolicy
        }
    }

    $Client = New-Object -TypeName "System.Net.Http.HttpClient" -ArgumentList @(, $Handler)
    # the answer of LLM may take a long time, so do not let HttpClient time out
    $Client.Timeout = [System.Threading.Timeout]::InfiniteTimeSpan

    $Request = New-Object -TypeName "System.Net.Http.HttpRequestMessage" -ArgumentList @((New-Object -TypeName "System.Net.Http.HttpMethod" -ArgumentList $Method), $Uri)
    if ($Token) {
        $Request.Headers.Authorization = New-Object -TypeName "System.Net.Http.Headers.AuthenticationHeaderValue" -ArgumentList @("Bearer", $Token)
    }
    if ($Body) {
        $UTF8NoBOM = New-Object -TypeName "System.Text.UTF8Encoding" -ArgumentList @($false)
        $Request.Content = New-Object -TypeName "System.Net.Http.StringContent" -ArgumentList @($Body, $UTF8NoBOM, "application/json")
    }

    # wait for the task in short intervals instead of blocking until it completes, so that Ctrl+C can stop the cmdlet
    $WaitTask = {
        param ($Task)
        try {
            while (-not $Task.Wait(200)) { }
        }
        catch {
            # unwrap AggregateException and HttpRequestException to show the actual reason
            throw $_.Exception.GetBaseException().Message
        }
        $Task.Result
    }

    $Response = $null
    $Reader = $null
    try {
        Write-Verbose "request: $Method $Uri"
        $Response = & $WaitTask $Client.SendAsync($Request, [System.Net.Http.HttpCompletionOption]::ResponseHeadersRead)
        $Stream = & $WaitTask $Response.Content.ReadAsStreamAsync()
        $Reader = New-Object -TypeName "System.IO.StreamReader" -ArgumentList @($Stream, [System.Text.Encoding]::UTF8)

        if (-not $Response.IsSuccessStatusCode) {
            $ErrorMessage = & $WaitTask $Reader.ReadToEndAsync()
            if (-not $ErrorMessage) {
                $ErrorMessage = "$([Int] $Response.StatusCode) $($Response.ReasonPhrase)"
            }
            throw $ErrorMessage
        }

        $MediaType = $null
        if ($Response.Content.Headers.ContentType) {
            $MediaType = $Response.Content.Headers.ContentType.MediaType
        }
        if ($MediaType -ne "text/event-stream") {
            $Content = & $WaitTask $Reader.ReadToEndAsync()
            [PSCustomObject]@{
                Event = $null
                Data  = $Content | ConvertFrom-Json
            }
            return
        }

        # parse Server-Sent Events, see https://html.spec.whatwg.org/multipage/server-sent-events.html
        # Dify sends JSON payloads as "data: {...}" and keep-alive pings as "event: ping", separated by blank lines
        $EventName = $null
        $DataLines = New-Object -TypeName "System.Collections.Generic.List[String]"
        while ($true) {
            $Line = & $WaitTask $Reader.ReadLineAsync()
            if ($null -eq $Line -or $Line -eq "") {
                if ($DataLines.Count -gt 0 -or $EventName) {
                    $Data = $null
                    if ($DataLines.Count -gt 0) {
                        $Data = ($DataLines -join "`n") | ConvertFrom-Json
                        if (-not $EventName) {
                            $EventName = $Data.event
                        }
                    }
                    [PSCustomObject]@{
                        Event = $EventName
                        Data  = $Data
                    }
                }
                $EventName = $null
                $DataLines.Clear()
                if ($null -eq $Line) {
                    break
                }
                continue
            }
            if ($Line.StartsWith(":")) {
                continue
            }
            $Field, $Value = $Line -split ":", 2
            if ($Value -and $Value.StartsWith(" ")) {
                $Value = $Value.Substring(1)
            }
            switch ($Field) {
                "event" { $EventName = $Value }
                "data" { $DataLines.Add($Value) }
            }
        }
    }
    finally {
        if ($Reader) { $Reader.Dispose() }
        if ($Response) { $Response.Dispose() }
        $Request.Dispose()
        $Client.Dispose()
        if ($env:PSDIFY_DISABLE_SSL_VERIFICATION -eq "true" -and $PSVersionTable.PSVersion.Major -le 5) {
            Write-Verbose "Enabling SSL certificate check for PowerShell 5 or lower"
            [System.Net.ServicePointManager]::CertificatePolicy = $DefaultCertPolicy
        }
    }
}
