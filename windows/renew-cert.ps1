param([switch]$Force)

$ErrorActionPreference = 'Stop'
$OpenSsl = 'C:\Program Files\Git\usr\bin\openssl.exe'
$ProjectDir = 'C:\уні\ос\ргр\windows-wordpress-rudyi'
$CertFile = Join-Path $ProjectDir 'nginx-conf\rudyi.crt'
$KeyFile = Join-Path $ProjectDir 'nginx-conf\rudyi.key'
$DaysLeftSec = 30 * 86400

$env:MSYS_NO_PATHCONV = '1'
if (-not $Force) {
    & $OpenSsl x509 -checkend $DaysLeftSec -noout -in $CertFile *> $null
    if ($LASTEXITCODE -eq 0) {
        Write-Output "[$(Get-Date -Format o)] Certificate $CertFile is still valid for >30 days. Renewal skipped."
        exit 0
    }
}

Write-Output "[$(Get-Date -Format o)] Renewing self-signed SSL certificate for rudyi.local..."
& $OpenSsl req -new -x509 -key $KeyFile -out $CertFile -days 365 `
    -subj "/C=UA/ST=Lviv/L=Lviv/O=LPNU/OU=CAD/CN=rudyi.local" `
    -addext "subjectAltName=DNS:rudyi.local,DNS:www.rudyi.local,IP:127.0.0.1"

Push-Location -LiteralPath $ProjectDir
docker compose exec -T webserver-rudyi nginx -s reload
Pop-Location
Write-Output "[$(Get-Date -Format o)] Certificate renewed and Nginx reloaded."
