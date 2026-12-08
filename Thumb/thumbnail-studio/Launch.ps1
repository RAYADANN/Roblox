$ErrorActionPreference = 'Stop'
$appUrl = 'http://127.0.0.1:4317'
$running = $false
try { $health = Invoke-RestMethod "$appUrl/api/health" -TimeoutSec 2; $running = $health.app -eq 'thumbnail-studio' } catch {}
if (-not $running) {
    $nodePath = (Get-Command node -ErrorAction SilentlyContinue).Source
    if (-not $nodePath) { $nodePath = 'C:\Users\PCZONE.GE\.cache\codex-runtimes\codex-primary-runtime\dependencies\node\bin\node.exe' }
    if (-not (Test-Path -LiteralPath $nodePath)) { throw 'Node.js was not found. Ask Codex to repair the launcher.' }
    Start-Process -FilePath $nodePath -ArgumentList 'server.mjs' -WorkingDirectory $PSScriptRoot -WindowStyle Hidden -RedirectStandardOutput (Join-Path $PSScriptRoot 'data/server.log') -RedirectStandardError (Join-Path $PSScriptRoot 'data/server-error.log')
    for ($attempt = 0; $attempt -lt 30; $attempt++) {
        Start-Sleep -Milliseconds 200
        try { $health = Invoke-RestMethod "$appUrl/api/health" -TimeoutSec 1; if ($health.app -eq 'thumbnail-studio') { $running = $true; break } } catch {}
    }
    if (-not $running) { throw 'Thumbnail Studio could not start. Check data/server-error.log.' }
}
Start-Process $appUrl
