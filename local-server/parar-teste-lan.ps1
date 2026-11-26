$ErrorActionPreference = 'Stop'

foreach ($name in @('hbbs', 'hbbr')) {
    $pidFile = Join-Path $PSScriptRoot "$name.pid"
    if (-not (Test-Path -LiteralPath $pidFile)) {
        continue
    }

    $processId = [int](Get-Content -LiteralPath $pidFile -Raw)
    $process = Get-CimInstance Win32_Process -Filter "ProcessId = $processId" -ErrorAction SilentlyContinue
    if ($process -and $process.ExecutablePath -eq (Join-Path $PSScriptRoot "bin\x86_64\$name.exe")) {
        Stop-Process -Id $processId -Force
    }
    Remove-Item -LiteralPath $pidFile -Force
}

Write-Host 'Serviços SBS Desk encerrados.'
