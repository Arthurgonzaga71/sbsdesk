$ErrorActionPreference = 'Stop'

$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = [Security.Principal.WindowsPrincipal]::new($identity)
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'Abra o PowerShell como Administrador e execute este script novamente.'
}

$existing = Get-NetFirewallRule -DisplayName 'SBS Desk LAN Teste*' -ErrorAction SilentlyContinue
if ($existing) {
    $existing | Remove-NetFirewallRule
}

New-NetFirewallRule -DisplayName 'SBS Desk LAN Teste TCP' -Direction Inbound -Action Allow -Profile Any -Protocol TCP -LocalPort 21115-21117 -RemoteAddress LocalSubnet | Out-Null
New-NetFirewallRule -DisplayName 'SBS Desk LAN Teste UDP' -Direction Inbound -Action Allow -Profile Any -Protocol UDP -LocalPort 21116 -RemoteAddress LocalSubnet | Out-Null
Write-Host 'Firewall liberado para a sub-rede local nas portas TCP 21115-21117 e UDP 21116.'
