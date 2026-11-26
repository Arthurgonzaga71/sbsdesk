$ErrorActionPreference = 'Stop'

$serverDir = $PSScriptRoot
$binDir = Join-Path $serverDir 'bin\x86_64'
$key = (Get-Content -LiteralPath (Join-Path $binDir 'id_ed25519.pub') -Raw).Trim()
$serverIp = Get-NetIPAddress -AddressFamily IPv4 -AddressState Preferred |
    Where-Object { $_.IPAddress -like '192.168.*' -and $_.InterfaceAlias -notmatch 'Loopback|Wi-Fi Direct' } |
    Select-Object -First 1 -ExpandProperty IPAddress

if (-not $serverIp) {
    throw 'Não encontrei um endereço IPv4 192.168.x.x conectado. Conecte este PC à rede local e tente novamente.'
}

foreach ($port in @(21115, 21116, 21117)) {
    if (Get-NetTCPConnection -State Listen -LocalPort $port -ErrorAction SilentlyContinue) {
        throw "A porta $port já está em uso. Encerre os serviços existentes antes de iniciar outro servidor."
    }
}

$relay = Start-Process -FilePath (Join-Path $binDir 'hbbr.exe') -ArgumentList @('--key', $key) -WorkingDirectory $binDir -WindowStyle Hidden -PassThru -RedirectStandardOutput (Join-Path $binDir 'hbbr.stdout.log') -RedirectStandardError (Join-Path $binDir 'hbbr.stderr.log')
Start-Sleep -Seconds 2
$id = Start-Process -FilePath (Join-Path $binDir 'hbbs.exe') -ArgumentList @('--relay-servers', "${serverIp}:21117", '--key', $key) -WorkingDirectory $binDir -WindowStyle Hidden -PassThru -RedirectStandardOutput (Join-Path $binDir 'hbbs.stdout.log') -RedirectStandardError (Join-Path $binDir 'hbbs.stderr.log')

Set-Content -LiteralPath (Join-Path $serverDir 'hbbr.pid') -Value $relay.Id
Set-Content -LiteralPath (Join-Path $serverDir 'hbbs.pid') -Value $id.Id
Write-Host "Servidor SBS Desk ativo em ${serverIp}. Chave: $key"
Write-Host 'Confirme que o firewall local permite TCP 21115-21117 e UDP 21116.'
