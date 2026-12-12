function Reset-DifyEmailCodeLoginRateLimit {
    param (
        [Parameter(Mandatory = $true)]
        [String] $Email,

        [String] $Container = "$($env:PSDIFY_TEST_COMPOSE_PROJECT)-redis-1",
        [String] $Password = "difyai123456"
    )

    # Dify allows only a few code requests for the same email address in a few minutes.
    # Reset the counter in Redis so that the tests can be run repeatedly, e.g. on PowerShell 5 and 7 in a row.
    docker exec $Container redis-cli -a $Password --no-auth-warning DEL "email_code_login_rate_limit:$($Email)" | Out-Null
}
