$Directories = @("Private", "Public")

foreach ($Directory in $Directories) {
    $ScriptPath = Join-Path -Path $PSScriptRoot -ChildPath $Directory
    foreach ($File in (Get-ChildItem -Path $ScriptPath -Filter "*.ps1" -File)) {
        . $File.FullName
        if ($Directory -eq "Public") {
            Export-ModuleMember -Function $File.BaseName -Alias *
        }
    }
}
