# Installs truvd for Windows, or updates it:
#   irm https://raw.githubusercontent.com/truvd/releases/release/install.ps1 | iex
# $env:TRUVD_VERSION = "0.1.0" chooses a version.
& {
    $ErrorActionPreference = "Stop"
    $ProgressPreference = "SilentlyContinue"
    $from = "https://github.com/truvd/releases/releases/latest/download"
    if ($env:TRUVD_VERSION) { $from = "https://github.com/truvd/releases/releases/download/v" + $env:TRUVD_VERSION.TrimStart("v") }
    $file = "truvd-windows-amd64.zip"
    $to = Join-Path $env:LOCALAPPDATA "Programs\truvd"
    $work = Join-Path ([IO.Path]::GetTempPath()) ([Guid]::NewGuid())
    New-Item -ItemType Directory $work | Out-Null
    try {
        Write-Host "Downloading truvd"
        Invoke-WebRequest -UseBasicParsing "$from/$file" -OutFile "$work\$file"
        Invoke-WebRequest -UseBasicParsing "$from/checksums.txt" -OutFile "$work\checksums.txt"
        $line = Get-Content "$work\checksums.txt" | Where-Object { $_ -like "*  $file" }
        $have = (Get-FileHash "$work\$file" -Algorithm SHA256).Hash
        if (-not $line -or ($line -split " ")[0] -ne $have) { throw "The download is damaged, so nothing was installed. Try again." }
        Expand-Archive "$work\$file" "$work\out"
        New-Item -ItemType Directory -Force $to | Out-Null
        Copy-Item -Force "$work\out\*" $to
        $path = [Environment]::GetEnvironmentVariable("Path", "User")
        if (($path -split ";") -notcontains $to) { [Environment]::SetEnvironmentVariable("Path", "$path;$to", "User") }
        Write-Host "Installed $(& "$to\truvd.exe" --version) in $to. Open a new terminal, then start with: truvd init"
    } finally { Remove-Item -Recurse -Force $work }
}
