# Connecting to Dify

Before using other cmdlets, connect to Dify with `Connect-Dify`.
PSDify supports three sign-in methods, which you choose with the `-AuthMethod` parameter.

| Sign-in method                                                         | `-AuthMethod` | Cloud | Community | Enterprise |
| ---------------------------------------------------------------------- | ------------- | :---: | :-------: | :--------: |
| Browser session copied by PSDify Helper (works with SSO, Google, etc.) | `AccessToken` |  ✅   |    ✅     |     ☑️     |
| Email and password                                                     | `Password`    | ➖ ³  |    ✅     |    ☑️ ¹    |
| Email and one-time code                                                | `Code`        | ➖ ²  |   ✅ ¹    |    ☑️ ¹    |

1. Only when the sign-in method is enabled on the instance.
2. Blocked by Cloudflare Turnstile on Dify Cloud.
3. Dify Cloud does not provide password sign-in. It provides only email code and OAuth sign-in, such as Google and GitHub.

✅ Tested by the automated tests, ☑️ Works in real use but not covered by the automated tests, ❔ Not verified, ➖ Not available.

## Which Method Should I Use?

- **Dify Cloud**: Use the browser session copied by [PSDify Helper](extension/helper.md).
- **Community Edition**: Use a password, or the browser session copied by PSDify Helper if you prefer not to type your password in the terminal.
- **Enterprise Edition**: Use the browser session copied by PSDify Helper. This is the only way if your instance uses SSO. If password or email code login is enabled on your instance, you can also use it.

## Browser Session (Access Token)

With the `AccessToken` method, PSDify uses the session of your browser: the `access_token` and `csrf_token` cookies that Dify stores when you sign in to the console.
This means that you can use any sign-in method that your browser uses, such as SSO, Google, or GitHub, without entering a password in your terminal.

This method requires **Dify 1.9.2 or later**.

### With PSDify Helper (Recommended)

The [PSDify Helper](extension/helper.md) browser extension copies a ready-to-paste command for you.

1. Sign in to the Dify console in Chrome or Edge as usual.
2. Right-click anywhere on the page, and select **PSDify Helper** and then **Copy Login Command**.
3. Paste the copied command into your PowerShell session.

The copied command looks like this:

```powershell
Import-Module PSDify
$env:PSDIFY_URL="https://cloud.dify.ai"
$env:PSDIFY_AUTH_METHOD="AccessToken"
$env:PSDIFY_ACCESS_TOKEN="eyJhbGci..."
$env:PSDIFY_CSRF_TOKEN="eyJhbGci..."
Connect-Dify
```

PSDify Helper works with `cloud.dify.ai` out of the box. For self-hosted instances, add the URL of your instance on the options page of the extension first. See [PSDify Helper](extension/helper.md#using-with-self-hosted-dify-instances) for details.

### Without PSDify Helper

If you cannot install the extension, copy the values of the `access_token` and `csrf_token` cookies from the developer tools of your browser, and pass them to `Connect-Dify`:

```powershell
$AccessToken = ConvertTo-SecureString -String "eyJhbGci..." -AsPlainText -Force
$CSRFToken = ConvertTo-SecureString -String "eyJhbGci..." -AsPlainText -Force
Connect-Dify -AuthMethod "AccessToken" -Server "https://cloud.dify.ai" -AccessToken $AccessToken -CSRFToken $CSRFToken
```

The cookie names may have the `__Host-` prefix, such as `__Host-access_token`, depending on the configuration of your instance.

### Session Lifetime

The tokens are tied to your browser session.
When the session expires, sign in to Dify in your browser again and copy a new login command.

!!! note

    `Disconnect-Dify` signs out the current session.
    When you use a session copied from your browser, this may also end the session in your browser.
    To keep using the browser, just close the PowerShell session instead of running `Disconnect-Dify`.

## Password

```powershell
Connect-Dify -AuthMethod "Password" -Server "https://dify.example.com" -Email "dify@example.com"
```

If you omit `-Password`, you will be prompted to enter it.
To run scripts without a prompt, pass a `SecureString`:

```powershell
$Password = Read-Host -Prompt "Password" -AsSecureString
Connect-Dify -AuthMethod "Password" -Server "https://dify.example.com" -Email "dify@example.com" -Password $Password
```

## Email Code

```powershell
Connect-Dify -AuthMethod "Code" -Server "https://dify.example.com" -Email "dify@example.com"
```

Dify sends a one-time code to your email address, and you will be prompted to enter it.
This method is available only when email code login is enabled on the instance, and it is not available on Dify Cloud due to Cloudflare Turnstile.

To log in without being prompted, for example in a script that reads the code from the mailbox by itself, request the code with `Request-DifyEmailLoginCode` first.
It returns the token for the request, which you pass to `Connect-Dify` together with the code:

```powershell
$Request = Request-DifyEmailLoginCode -Server "https://dify.example.com" -Email "dify@example.com"
$Code = "123456"  # The code sent to the email address
Connect-Dify -AuthMethod "Code" -Server "https://dify.example.com" -Email "dify@example.com" -Token $Request.Token -Code $Code
```

## Using Environment Variables

All parameters of `Connect-Dify` can be given as environment variables instead.
Parameters take priority over environment variables.

| Environment variable  | Parameter      | Description                                                  |
| --------------------- | -------------- | ------------------------------------------------------------ |
| `PSDIFY_URL`          | `-Server`      | URL of the Dify console. Defaults to `https://cloud.dify.ai` |
| `PSDIFY_AUTH_METHOD`  | `-AuthMethod`  | `Password`, `Code`, or `AccessToken`. Defaults to `Password` |
| `PSDIFY_EMAIL`        | `-Email`       | Email address for `Password` and `Code`                      |
| `PSDIFY_PASSWORD`     | `-Password`    | Password for `Password`                                      |
| `PSDIFY_ACCESS_TOKEN` | `-AccessToken` | Access token for `AccessToken`                               |
| `PSDIFY_CSRF_TOKEN`   | `-CSRFToken`   | CSRF token for `AccessToken`                                 |

```powershell
$env:PSDIFY_URL = "https://dify.example.com"
$env:PSDIFY_AUTH_METHOD = "Password"
$env:PSDIFY_EMAIL = "dify@example.com"
Connect-Dify
```

## Self-Signed Certificates

If your instance uses a self-signed certificate, disable certificate verification before connecting:

```powershell
Set-PSDifyConfiguration -IgnoreSSLVerification $true
```

## Checking the Connection

`Connect-Dify` returns the server, the Dify version, and your account.
You can check them again at any time:

```powershell
Get-DifyProfile
Get-DifyVersion
```
