---
external help file: PSDify-help.xml
Module Name: PSDify
online version:
schema: 2.0.0
---

# Request-DifyEmailLoginCode

!!! warning

    This help was primarily created by a generative AI. It may contain partially inaccurate expressions.

## SYNOPSIS

Request Dify to send a one-time code for email code login, and return the token required to log in with the code.

## SYNTAX

```powershell
Request-DifyEmailLoginCode [[-Server] <String>] [[-Email] <String>]
 [<CommonParameters>]
```

## DESCRIPTION

The `Request-DifyEmailLoginCode` cmdlet asks Dify to send a one-time code to the specified email address, and returns the token that Dify issued for the request.
Pass the token and the code to `Connect-Dify -AuthMethod Code` to log in.

Use this cmdlet when you want to log in by email code without being prompted, for example in a script that reads the code from the mailbox by itself.
If you just want to log in interactively, use `Connect-Dify -AuthMethod Code` instead, which requests the code and prompts you to enter it.

This cmdlet is available only when email code login is enabled on the instance.
It is not available on Dify Cloud (`cloud.dify.ai`), which requires Cloudflare Turnstile verification when requesting an email code.

## EXAMPLES

### Example 1

```powershell
$Request = Request-DifyEmailLoginCode -Server "https://dify.example.com" -Email "dify@example.com"
$Code = "123456"  # The code sent to the email address
Connect-Dify -Server $Request.Server -AuthMethod "Code" -Email $Request.Email -Token $Request.Token -Code $Code
```

Request a code, and log in with the returned token and the code sent to the email address.

You can use following environment variables to simplify cmdlet arguments: `$env:PSDIFY_URL = "https://dify.example.com"`, `$env:PSDIFY_EMAIL = "dify@example.com"`.

## PARAMETERS

### -Email

Specifies the email address to send the code to.

This also can be set using the environment variable `$env:PSDIFY_EMAIL`. If both are provided, the argument takes priority.

```yaml
Type: String
Parameter Sets: (All)
Aliases:

Required: False
Position: 1
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -Server

Specifies the server URL of Dify. If not specified, the default value is `https://cloud.dify.ai`.

This also can be set using the environment variable `$env:PSDIFY_URL`. If both are provided, the argument takes priority.

```yaml
Type: String
Parameter Sets: (All)
Aliases:

Required: False
Position: 0
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### CommonParameters

This cmdlet supports the common parameters: -Debug, -ErrorAction, -ErrorVariable, -InformationAction, -InformationVariable, -OutBuffer, -OutVariable, -PipelineVariable, -ProgressAction, -Verbose, -WarningAction, and -WarningVariable. For more information, see [about_CommonParameters](http://go.microsoft.com/fwlink/?LinkID=113216).

## INPUTS

### None

## OUTPUTS

### System.Object

## NOTES

The returned object has the following properties:

- `Server`: The server URL of Dify.
- `Email`: The email address the code was sent to.
- `Token`: The token to pass to `Connect-Dify` with the `-Token` parameter.

The code and the token expire in a few minutes, and Dify limits how often a code can be requested for the same email address.

## RELATED LINKS
