[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$envFile = Join-Path $repoRoot '.env'
if (-not (Test-Path -LiteralPath $envFile -PathType Leaf)) {
    throw 'The ignored repository .env file is required. Its contents will not be printed.'
}

$jwtEntry = Get-Content -LiteralPath $envFile | Where-Object { $_ -match '^\s*JWT_SECRET=' } | Select-Object -First 1
if (-not $jwtEntry) {
    throw 'JWT_SECRET is missing from the ignored local .env file.'
}
$jwtSecret = ($jwtEntry -split '=', 2)[1].Trim()
if ($jwtSecret.Length -ge 2 -and (($jwtSecret.StartsWith('"') -and $jwtSecret.EndsWith('"')) -or ($jwtSecret.StartsWith("'") -and $jwtSecret.EndsWith("'")))) {
    $jwtSecret = $jwtSecret.Substring(1, $jwtSecret.Length - 2)
}
if ([Text.Encoding]::UTF8.GetByteCount($jwtSecret) -lt 32) {
    throw 'JWT_SECRET must be at least 32 bytes; the value was not printed.'
}

$previousSecret = $env:JWT_SECRET
$previousBackendIP = $env:BACKEND_PRIVATE_IP
$previousGatewayPort = $env:LOCAL_API_GATEWAY_PORT
$locationPushed = $false
$exitCode = 0
try {
    $env:JWT_SECRET = $jwtSecret
    $env:BACKEND_PRIVATE_IP = '127.0.0.1'
    if (-not $env:LOCAL_API_GATEWAY_PORT) { $env:LOCAL_API_GATEWAY_PORT = '8000' }
    Push-Location $repoRoot
    $locationPushed = $true
    & node scripts/local-api-gateway.mjs
    $exitCode = $LASTEXITCODE
}
finally {
    if ($locationPushed) { Pop-Location }
    if ($null -eq $previousSecret) { Remove-Item Env:JWT_SECRET -ErrorAction SilentlyContinue } else { $env:JWT_SECRET = $previousSecret }
    if ($null -eq $previousBackendIP) { Remove-Item Env:BACKEND_PRIVATE_IP -ErrorAction SilentlyContinue } else { $env:BACKEND_PRIVATE_IP = $previousBackendIP }
    if ($null -eq $previousGatewayPort) { Remove-Item Env:LOCAL_API_GATEWAY_PORT -ErrorAction SilentlyContinue } else { $env:LOCAL_API_GATEWAY_PORT = $previousGatewayPort }
    $jwtSecret = $null
}
exit $exitCode
